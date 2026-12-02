'use strict';

const BASE = 'https://ajecv27.github.io/seapoint-backend/';
const HOUR = 3600;
const WORKFLOW = 'publish-radar.yml';

function evaluatePublication(health, manifest, now) {
  const needs = reason => ({refresh: true, reason});
  if (!health || !manifest || health.status !== 'ready' || manifest.status !== 'ready' ||
      health.static_manifest_version !== 1 || manifest.static_manifest_version !== 1 ||
      health.published_at !== manifest.published_at || health.available_until !== manifest.available_until) {
    return needs('publication_missing_or_inconsistent');
  }
  if (!Number.isFinite(manifest.published_at) || manifest.published_at > now + 60 ||
      now - manifest.published_at >= 3 * HOUR) return needs('publication_update_overdue');
  if (manifest.global_coverage !== true || manifest.rolling_horizon_hours !== 48 ||
      !Number.isFinite(manifest.available_until) || manifest.available_until < now + 48 * HOUR) {
    return needs('rolling_48_hour_coverage_missing');
  }
  const frames = manifest.frames;
  if (!Array.isArray(frames) || frames.length < 49 ||
      frames[0].time > now + 60 || frames.at(-1).time !== manifest.available_until ||
      frames.some((frame, i) => !Number.isFinite(frame.time) ||
        (i && frame.time - frames[i - 1].time !== HOUR))) {
    return needs('forecast_timeline_incomplete');
  }
  for (const frame of frames) {
    for (const run of [frame.model_run, frame.global_tiles?.model_run]) {
      if (!Number.isFinite(run) || run > now + 60 || now - run >= 18 * HOUR) {
        return needs('model_nearing_freshness_limit');
      }
    }
  }
  return {refresh: false, reason: 'current_complete_forecast'};
}

function trustedEvent(context) {
  if (context.eventName !== 'workflow_run') return true;
  const run = context.payload?.workflow_run;
  return run?.conclusion === 'success' && run.event === 'push' &&
    run.head_branch === 'main' &&
    run.head_repository?.full_name === `${context.repo.owner}/${context.repo.repo}`;
}

async function readJson(path, fetcher, now) {
  const response = await fetcher(`${BASE}${path}?refresh-check=${Math.floor(now / 300)}`, {
    cache: 'no-store', signal: AbortSignal.timeout(15000),
    headers: {'Cache-Control': 'no-cache'},
  });
  if (!response.ok) throw new Error(`Public forecast HTTP ${response.status}`);
  const body = await response.text();
  if (body.length > 1024 * 1024) throw new Error('Public forecast is unexpectedly large');
  return JSON.parse(body);
}

async function run({github, context, fetcher = fetch, now = Date.now() / 1000,
                    log = console.log}) {
  if (!trustedEvent(context)) {
    const result = {action: 'skip', reason: 'not_a_successful_main_push'};
    log(JSON.stringify(result));
    return result;
  }
  let decision;
  try {
    const [health, manifest] = await Promise.all([
      readJson('health.json', fetcher, now), readJson('data/latest.json', fetcher, now),
    ]);
    decision = evaluatePublication(health, manifest, now);
  } catch (_) {
    decision = {refresh: true, reason: 'public_forecast_unavailable'};
  }
  if (!decision.refresh) {
    const result = {action: 'skip', reason: decision.reason};
    log(JSON.stringify(result));
    return result;
  }
  const {owner, repo} = context.repo;
  const response = await github.rest.actions.listWorkflowRuns({owner, repo,
    workflow_id: WORKFLOW, per_page: 20});
  const active = response.data.workflow_runs.find(workflow => workflow.status !== 'completed');
  if (active) {
    const result = {action: 'skip', reason: 'publisher_already_active', run_id: active.id};
    log(JSON.stringify(result));
    return result;
  }
  await github.rest.actions.createWorkflowDispatch({owner, repo,
    workflow_id: WORKFLOW, ref: 'main'});
  const result = {action: 'dispatched', reason: decision.reason, ref: 'main'};
  log(JSON.stringify(result));
  return result;
}

module.exports = {evaluatePublication, trustedEvent, run};
