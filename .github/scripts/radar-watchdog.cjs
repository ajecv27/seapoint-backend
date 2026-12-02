'use strict';

const {evaluatePublication, readPublication, verifyImages} = require('./public-radar-check.cjs');
const HOUR = 3600;
const WORKFLOW = 'publish-radar.yml';

function trustedEvent(context) {
  if (context.eventName !== 'workflow_run') return true;
  const run = context.payload?.workflow_run;
  if (run?.head_branch !== 'main' ||
      run.head_repository?.full_name !== `${context.repo.owner}/${context.repo.repo}`) return false;
  if (run.name === 'Check hosted routing') return run.conclusion === 'success' && run.event === 'push';
  return run.name === 'Publish radar' && ['push', 'schedule', 'workflow_dispatch'].includes(run.event) &&
    ['success', 'failure', 'cancelled', 'timed_out'].includes(run.conclusion);
}

function recoveryBudget(runs, now) {
  let attempts = 0, latest = 0;
  for (const run of runs) {
    const reruns = Math.max(0, (run.run_attempt || 1) - 1);
    if (run.event !== 'workflow_dispatch' && !reruns) continue;
    const stamp = Date.parse(reruns ? run.run_started_at : run.created_at) / 1000;
    if (!Number.isFinite(stamp) || now - stamp >= 3 * HOUR) continue;
    attempts += (run.event === 'workflow_dispatch' ? 1 : 0) + reruns;
    latest = Math.max(latest, stamp);
  }
  if (attempts >= 3) return 'recovery_attempt_limit';
  if (latest && now - latest < 15 * 60) return 'recovery_cooldown';
  return null;
}

async function run({github, context, fetcher = fetch, now = Date.now() / 1000,
                    log = console.log}) {
  if (!trustedEvent(context)) {
    const result = {action: 'skip', reason: 'untrusted_workflow_event'};
    log(JSON.stringify(result));
    return result;
  }
  let decision;
  try {
    const {health, manifest} = await readPublication({fetcher, now});
    decision = evaluatePublication(health, manifest, now);
    if (!decision.refresh) {
      try { await verifyImages(manifest, {fetcher, now}); }
      catch (_) { decision = {refresh: true, reason: 'public_forecast_images_unavailable'}; }
    }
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
    workflow_id: WORKFLOW, per_page: 50});
  const active = response.data.workflow_runs.find(workflow => workflow.status !== 'completed');
  if (active) {
    const started = Date.parse(active.run_started_at || active.created_at) / 1000;
    if (Number.isFinite(started) && now - started > 45 * 60) {
      throw new Error('Radar publisher has not finished within 45 minutes. Check GitHub Actions availability.');
    }
    const result = {action: 'skip', reason: 'publisher_already_active', run_id: active.id};
    log(JSON.stringify(result));
    return result;
  }
  const budget = recoveryBudget(response.data.workflow_runs, now);
  if (budget === 'recovery_attempt_limit') {
    throw new Error('Radar recovery has exhausted three attempts in three hours. Previous publication retained.');
  }
  if (budget) {
    const result = {action: 'skip', reason: budget};
    log(JSON.stringify(result)); return result;
  }
  await github.rest.actions.createWorkflowDispatch({owner, repo,
    workflow_id: WORKFLOW, ref: 'main'});
  const result = {action: 'dispatched', reason: decision.reason, ref: 'main'};
  log(JSON.stringify(result));
  return result;
}

module.exports = {evaluatePublication, trustedEvent, recoveryBudget, run};
