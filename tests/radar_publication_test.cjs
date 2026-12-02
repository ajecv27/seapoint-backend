'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {readPublication, verifyImages, verifyPublished, publicUrl} = require('../.github/scripts/public-radar-check.cjs');
const {NOW, HOUR, publication, fetchPublication, PNG} = require('./fixtures/public-radar.cjs');

test('public checks fetch actual regional and worldwide image bytes through 48 hours', async () => {
  const [health, manifest] = publication(), f = fetchPublication(health, manifest);
  assert.deepEqual(await readPublication({...f, now: NOW}), {health, manifest});
  const result = await verifyImages(manifest, {...f, now: NOW});
  assert.equal(result.regional_images, 3); assert.equal(result.world_images, 3);
  assert.ok(result.sampled_hours[0] <= NOW);
  assert.ok(result.sampled_hours.at(-1) >= NOW + 48 * HOUR);
  assert.equal(f.calls.filter(p => p.endsWith('.png')).length, 6);
  assert.equal(f.calls.filter(p => p.endsWith('ready.json')).length, 3);
});
test('new rain-style generations verify without accepting arbitrary asset paths', async () => {
  const [health,manifest]=publication();
  for(const frame of manifest.frames)frame.global_tiles.url_template=frame.global_tiles.url_template.replace('-g1/','-g2/');
  const f=fetchPublication(health,manifest);
  assert.equal((await verifyImages(manifest,{...f,now:NOW})).world_images,3);
  manifest.frames[1].global_tiles.url_template=manifest.frames[1].global_tiles.url_template.replace('-g2/','-g9/');
  await assert.rejects(verifyImages(manifest,{...fetchPublication(health,manifest),now:NOW}),/template/);
});
test('healthy metadata cannot conceal a missing or altered regional image', async () => {
  for (const body of [new Response('', {status: 404}), Buffer.from('not the published PNG')]) {
    const [health, manifest] = publication();
    const frame = manifest.frames[1];
    const f = fetchPublication(health, manifest, new Map([[frame.url, body]]));
    await assert.rejects(verifyImages(manifest, {...f, now: NOW}));
  }
});
test('worldwide images must match their published checksum and frame identity', async () => {
  for (const mutation of ['image', 'record']) {
    const [health, manifest] = publication(), frame = manifest.frames[1];
    const prefix = frame.global_tiles.url_template.split('{z}')[0];
    const overrides = new Map(mutation === 'image' ? [[prefix + '0/0/0.png', Buffer.from('changed')]] :
      [[prefix + 'ready.json', JSON.stringify({time: frame.time - HOUR, model_run: frame.global_tiles.model_run,
        max_zoom: 4, tiles: {'0/0/0.png': frame.sha256}})]]);
    await assert.rejects(verifyImages(manifest, {...fetchPublication(health, manifest, overrides), now: NOW}));
  }
});
test('oversized metadata and foreign or escaping asset paths are rejected', async () => {
  for (const path of ['https://elsewhere.invalid/data/image.png', '//elsewhere.invalid/data/a.png',
    'data/../private', 'data/%2e%2e/a', '/data/a', 'data/a?next=elsewhere']) {
    assert.throws(() => publicUrl(path, NOW));
  }
  await assert.rejects(readPublication({now: NOW, fetcher: async () => new Response('{}',
    {headers: {'Content-Length': '1048577'}})}), /too_large/);
});
test('post-deployment verification waits for the new publication to reach the public site', async () => {
  const [health, manifest] = publication();
  let clock = NOW, pauses = 0;
  const f = fetchPublication(health, manifest);
  const result = await verifyPublished({expectedPublishedAt: NOW - 60, ...f, clock: () => clock,
    pause: async ms => {clock += ms / 1000; pauses++; health.published_at = manifest.published_at = NOW;},
    timeoutSeconds: 30, log: () => {}});
  assert.equal(pauses, 1); assert.equal(result.published_at, NOW); assert.equal(result.visible_hours, 48);
});
test('an old public deployment cannot pass by exhausting the propagation wait', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  await assert.rejects(verifyPublished({expectedPublishedAt: NOW, ...fetchPublication(health, manifest),
    clock: () => clock, pause: async ms => {clock += ms / 1000;}, timeoutSeconds: 20,
    log: () => {}}), /new_publication_not_visible/);
});
test('the default propagation window tolerates a ten-minute cached old deployment', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  health.published_at = manifest.published_at = NOW - 4 * HOUR;
  const originalRuns = manifest.frames.map(f => [f.model_run, f.global_tiles.model_run]);
  const logs = [];
  const result = await verifyPublished({expectedPublishedAt: NOW,
    ...fetchPublication(health, manifest), clock: () => clock,
    pause: async ms => {
      clock += ms / 1000;
      if (clock >= NOW + 610) health.published_at = manifest.published_at = NOW;
    }, log: line => logs.push(JSON.parse(line))});
  assert.equal(clock, NOW + 610);
  assert.equal(result.status, 'verified');
  assert.equal(result.regional_images, 3); assert.equal(result.world_images, 3);
  assert.ok(logs.some(row => row.status === 'waiting_for_publication' &&
    row.reason === 'publication_update_overdue' && row.elapsed_seconds >= 120));
  assert.equal(logs.at(-1).status, 'verified');
  assert.deepEqual(manifest.frames.map(f => [f.model_run, f.global_tiles.model_run]), originalRuns);
});
test('the full propagation window still fails when the new generation never appears', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  await assert.rejects(verifyPublished({expectedPublishedAt: NOW,
    ...fetchPublication(health, manifest), clock: () => clock,
    pause: async ms => {clock += ms / 1000;}, log: () => {}}), /new_publication_not_visible/);
  assert.equal(clock, NOW + 900);
  assert.equal(manifest.published_at, NOW - HOUR);
});
test('the last deadline check can verify a publication that has just propagated', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  const result = await verifyPublished({expectedPublishedAt: NOW,
    ...fetchPublication(health, manifest), clock: () => clock, timeoutSeconds: 20,
    pause: async ms => {
      clock += ms / 1000;
      if (clock === NOW + 20) health.published_at = manifest.published_at = NOW;
    }, log: () => {}});
  assert.equal(result.status, 'verified'); assert.equal(clock, NOW + 20);
});
test('propagated metadata with corrupt images cannot pass the longer default window', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  const broken = new Map(manifest.frames.map(frame => [frame.url, Buffer.from('wrong PNG')]));
  health.published_at = manifest.published_at = NOW;
  await assert.rejects(verifyPublished({expectedPublishedAt: NOW,
    ...fetchPublication(health, manifest, broken), clock: () => clock,
    pause: async ms => {clock += ms / 1000;}, log: () => {}}), /public_data_or_images_unavailable/);
  assert.equal(clock, NOW + 900);
});
test('post-deployment verification refuses expired sources even with a long stored buffer', async () => {
  const [health, manifest] = publication(); let clock = NOW;
  manifest.frames.forEach(f => f.global_tiles.model_run = NOW - 24 * HOUR);
  await assert.rejects(verifyPublished({expectedPublishedAt: NOW - HOUR, ...fetchPublication(health, manifest),
    clock: () => clock, pause: async ms => {clock += ms / 1000;}, timeoutSeconds: 10,
    log: () => {}}), /model_nearing_freshness_limit/);
});
test('a reachable PNG with the wrong global dimensions is rejected despite a matching hash', async () => {
  const {createHash} = require('node:crypto');
  const [health, manifest] = publication(), frame = manifest.frames[1];
  const prefix = frame.global_tiles.url_template.split('{z}')[0];
  const wrong = Buffer.from(PNG); wrong.writeUInt32BE(128, 16);
  const overrides = new Map([[prefix + '0/0/0.png', wrong], [prefix + 'ready.json',
    JSON.stringify({time: frame.time, model_run: frame.global_tiles.model_run, max_zoom: 4,
      tiles: {'0/0/0.png': createHash('sha256').update(wrong).digest('hex')}})]]);
  await assert.rejects(verifyImages(manifest, {...fetchPublication(health, manifest, overrides), now: NOW}), /dimensions/);
});
