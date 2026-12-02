'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {evaluatePublication, trustedEvent, recoveryBudget, run} = require('../.github/scripts/radar-watchdog.cjs');
const {NOW, HOUR, publication, fetchPublication} = require('./fixtures/public-radar.cjs');
function context(eventName = 'schedule', overrides = {}) {
  return {eventName, repo: {owner: 'ajecv27', repo: 'seapoint-backend'},
    payload: {workflow_run: {name: 'Check hosted routing', conclusion: 'success', event: 'push', head_branch: 'main',
      head_repository: {full_name: 'ajecv27/seapoint-backend'}, ...overrides}}};
}
function fixture({stale = true, jobs = [], unavailable = false} = {}) {
  const [health, manifest] = publication();
  if (stale) health.published_at = manifest.published_at = NOW - 4 * HOUR;
  const dispatches = [], lists = [];
  const github = {rest: {actions: {
    listWorkflowRuns: async args => {lists.push(args); return {data: {workflow_runs: jobs}};},
    createWorkflowDispatch: async args => {dispatches.push(args);},
  }}};
  const {fetcher: publicFetch} = fetchPublication(health, manifest);
  const fetcher = async url => {
    if (unavailable) throw new Error('network failure');
    return publicFetch(url);
  };
  return {github, fetcher, now: NOW, context: context(), log: () => {}, dispatches, lists};
}

test('current complete world forecast does not request a redundant build', async () => {
  const [health, manifest] = publication();
  assert.deepEqual(evaluatePublication(health, manifest, NOW), {refresh: false, reason: 'current_complete_forecast'});
  const f = fixture({stale: false});
  assert.equal((await run(f)).action, 'skip');
  assert.equal(f.lists.length, 0);
  assert.equal(f.dispatches.length, 0);
});
test('overdue publication is repaired before the page loses its forecast', async () => {
  const f = fixture();
  assert.equal((await run(f)).action, 'dispatched');
  assert.deepEqual(f.dispatches, [{owner: 'ajecv27', repo: 'seapoint-backend',
    workflow_id: 'publish-radar.yml', ref: 'main'}]);
});
test('old model is detected even while its 72-hour image buffer still exists', () => {
  const [health, manifest] = publication();
  manifest.frames.forEach(frame => frame.model_run = NOW - 18 * HOUR);
  assert.equal(evaluatePublication(health, manifest, NOW).reason, 'model_nearing_freshness_limit');
});
test('world model age is checked separately from the regional source', () => {
  const [health, manifest] = publication();
  manifest.frames[0].global_tiles.model_run = NOW - 19 * HOUR;
  assert.equal(evaluatePublication(health, manifest, NOW).refresh, true);
});
test('truncated and missing-hour timelines cannot look healthy', () => {
  for (const mutate of [m => m.frames.splice(8, 1), m => m.frames.length = 1,
    m => m.frames[5].time += 600]) {
    const [health, manifest] = publication(); mutate(manifest);
    assert.equal(evaluatePublication(health, manifest, NOW).reason, 'forecast_timeline_incomplete');
  }
});
test('missing world coverage and shortened future horizon trigger recovery', () => {
  for (const mutate of [m => m.global_coverage = false,
    m => m.available_until = NOW + 47 * HOUR]) {
    const [health, manifest] = publication(); mutate(manifest); health.available_until = manifest.available_until;
    assert.equal(evaluatePublication(health, manifest, NOW).refresh, true);
  }
});
test('invalid, inconsistent and future publications trigger recovery', () => {
  const [health, manifest] = publication();
  assert.equal(evaluatePublication(null, manifest, NOW).refresh, true);
  assert.equal(evaluatePublication({...health, published_at: 1}, manifest, NOW).refresh, true);
  health.published_at = manifest.published_at = NOW + 120;
  assert.equal(evaluatePublication(health, manifest, NOW).refresh, true);
});
test('an existing queued, waiting or running publisher is not duplicated', async () => {
  for (const status of ['queued', 'in_progress', 'waiting', 'pending']) {
    const f = fixture({jobs: [{id: 42, status}]});
    assert.equal((await run(f)).reason, 'publisher_already_active');
    assert.equal(f.dispatches.length, 0);
  }
});
test('a failed or cancelled old build permits recovery', async () => {
  for (const conclusion of ['failure', 'cancelled', 'success']) {
    const f = fixture({jobs: [{id: 42, status: 'completed', conclusion}]});
    assert.equal((await run(f)).action, 'dispatched');
  }
});
test('unavailable public data also requests a rebuild', async () => {
  const f = fixture({unavailable: true});
  assert.equal((await run(f)).reason, 'public_forecast_unavailable');
  assert.equal(f.dispatches.length, 1);
});
test('only successful main-repository pushes can invoke the privileged CI trigger', async () => {
  for (const overrides of [{event: 'pull_request'}, {conclusion: 'failure'},
    {head_branch: 'feature'}, {head_repository: {full_name: 'fork/seapoint-backend'}}]) {
    const f = fixture(); f.context = context('workflow_run', overrides);
    assert.equal(trustedEvent(f.context), false);
    assert.equal((await run(f)).reason, 'untrusted_workflow_event');
    assert.equal(f.lists.length, 0); assert.equal(f.dispatches.length, 0);
  }
  assert.equal(trustedEvent(context('workflow_run')), true);
});
test('manual and scheduled checks use the same recovery logic', () => {
  assert.equal(trustedEvent(context('schedule')), true);
  assert.equal(trustedEvent(context('workflow_dispatch')), true);
});
test('trusted main-branch publisher outcomes trigger a recovery check', () => {
  for (const event of ['push', 'schedule', 'workflow_dispatch']) {
    for (const conclusion of ['success', 'failure', 'cancelled', 'timed_out']) {
      assert.equal(trustedEvent(context('workflow_run', {name: 'Publish radar', event, conclusion})), true);
    }
  }
  for (const overrides of [{event: 'pull_request'}, {head_branch: 'untrusted'},
    {head_repository: {full_name: 'fork/seapoint-backend'}}, {name: 'Unrelated workflow'}]) {
    assert.equal(trustedEvent(context('workflow_run', {name: 'Publish radar', ...overrides})), false);
  }
});
test('bounded recovery allows a first retry, applies cooldown and stops repeated failures', async () => {
  const dispatch = seconds => ({event: 'workflow_dispatch', run_attempt: 1,
    created_at: new Date((NOW - seconds) * 1000).toISOString(), status: 'completed', conclusion: 'failure'});
  assert.equal(recoveryBudget([], NOW), null);
  assert.equal(recoveryBudget([dispatch(1800)], NOW), null);
  const cooling = fixture({jobs: [dispatch(60)]});
  assert.equal((await run(cooling)).reason, 'recovery_cooldown');
  assert.equal(cooling.dispatches.length, 0);
  const exhausted = fixture({jobs: [dispatch(1800), dispatch(3600), dispatch(5400)]});
  await assert.rejects(run(exhausted), /three attempts/);
  assert.equal(exhausted.dispatches.length, 0);
  assert.equal(recoveryBudget([dispatch(4 * HOUR)], NOW), null);
});
test('manual reruns consume the same recovery budget and a stuck publisher is reported', async () => {
  assert.equal(recoveryBudget([{event: 'push', run_attempt: 4,
    run_started_at: new Date((NOW - 1800) * 1000).toISOString()}], NOW), 'recovery_attempt_limit');
  const f = fixture({jobs: [{status: 'queued', created_at: new Date((NOW - HOUR) * 1000).toISOString()}]});
  await assert.rejects(run(f), /45 minutes/); assert.equal(f.dispatches.length, 0);
});
test('missing public images trigger recovery even when metadata looks healthy', async () => {
  const f = fixture({stale: false}), realFetch = f.fetcher;
  f.fetcher = async url => url.includes('.png') ? new Response('', {status: 503}) : realFetch(url);
  assert.equal((await run(f)).reason, 'public_forecast_images_unavailable');
  assert.equal(f.dispatches.length, 1);
});
