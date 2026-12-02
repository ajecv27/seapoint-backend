'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {evaluatePublication, trustedEvent, run} = require('../.github/scripts/radar-watchdog.cjs');
const NOW = 1796172000;
const HOUR = 3600;

function publication() {
  const manifest = {status: 'ready', static_manifest_version: 1,
    published_at: NOW - HOUR, available_until: NOW + 72 * HOUR,
    global_coverage: true, rolling_horizon_hours: 48,
    frames: Array.from({length: 74}, (_, i) => ({time: NOW - HOUR + i * HOUR,
      model_run: NOW - 6 * HOUR, global_tiles: {model_run: NOW - 6 * HOUR}}))};
  return [{status: 'ready', static_manifest_version: 1,
    published_at: manifest.published_at, available_until: manifest.available_until}, manifest];
}
function context(eventName = 'schedule', overrides = {}) {
  return {eventName, repo: {owner: 'ajecv27', repo: 'seapoint-backend'},
    payload: {workflow_run: {conclusion: 'success', event: 'push', head_branch: 'main',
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
  const fetcher = async url => {
    if (unavailable) throw new Error('network failure');
    return {ok: true, text: async () => JSON.stringify(url.includes('health.json') ? health : manifest)};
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
    assert.equal((await run(f)).reason, 'not_a_successful_main_push');
    assert.equal(f.lists.length, 0); assert.equal(f.dispatches.length, 0);
  }
  assert.equal(trustedEvent(context('workflow_run')), true);
});
test('manual and scheduled checks use the same recovery logic', () => {
  assert.equal(trustedEvent(context('schedule')), true);
  assert.equal(trustedEvent(context('workflow_dispatch')), true);
});
