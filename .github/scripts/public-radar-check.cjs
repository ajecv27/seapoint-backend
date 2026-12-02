'use strict';

const {createHash} = require('node:crypto');
const BASE = 'https://ajecv27.github.io/seapoint-backend/';
const HOUR = 3600;
// GitHub Pages responses can remain cached for ten minutes after deployment.
// Allow one cache lifetime plus propagation time, without relaxing source checks.
const PROPAGATION_SECONDS = 15 * 60;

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
      frames[0]?.time > now + 60 || frames.at(-1)?.time !== manifest.available_until ||
      frames.some((frame, i) => !Number.isFinite(frame?.time) ||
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

function publicUrl(path, now) {
  // Manifests are public input. Keep image/checksum requests on our own site.
  if (typeof path !== 'string' || /[?#%\\:]/.test(path) || path.includes('..') ||
      !(path === 'health.json' || path === 'data/latest.json' || path.startsWith('data/'))) {
    throw new Error('invalid_public_asset_path');
  }
  const url = new URL(path, BASE);
  if (url.origin !== new URL(BASE).origin || !url.pathname.startsWith('/seapoint-backend/')) {
    throw new Error('invalid_public_asset_path');
  }
  url.searchParams.set('refresh-check', Math.floor(now / 60));
  return url.href;
}

async function readBytes(path, fetcher, now, limit) {
  const response = await fetcher(publicUrl(path, now), {
    cache: 'no-store', signal: AbortSignal.timeout(15000),
    headers: {'Cache-Control': 'no-cache'}, redirect: 'error',
  });
  if (!response.ok) throw new Error('public_asset_unavailable');
  const size = Number(response.headers?.get('content-length'));
  if (Number.isFinite(size) && size > limit) throw new Error('public_asset_too_large');
  const body = Buffer.from(await response.arrayBuffer());
  if (body.length > limit) throw new Error('public_asset_too_large');
  return body;
}

async function readJson(path, fetcher, now) {
  return JSON.parse((await readBytes(path, fetcher, now, 1024 * 1024)).toString('utf8'));
}

async function readPublication({fetcher = fetch, now = Date.now() / 1000} = {}) {
  const [health, manifest] = await Promise.all([
    readJson('health.json', fetcher, now), readJson('data/latest.json', fetcher, now),
  ]);
  return {health, manifest};
}

function verifyPng(body, sha256, size) {
  if (!/^[a-f0-9]{64}$/.test(sha256 || '') ||
      createHash('sha256').update(body).digest('hex') !== sha256 || body.length < 33 ||
      body.subarray(0, 8).toString('hex') !== '89504e470d0a1a0a' ||
      body.subarray(12, 16).toString() !== 'IHDR') throw new Error('public_image_integrity_failed');
  const width = body.readUInt32BE(16), height = body.readUInt32BE(20);
  if (width < 1 || height < 1 || width > 4096 || height > 4096 ||
      (size && (width !== size || height !== size))) throw new Error('public_image_dimensions_invalid');
}

async function verifyImages(manifest, {fetcher = fetch, now = Date.now() / 1000} = {}) {
  const visible = manifest.frames.filter(frame => frame.time >= Math.floor(now / HOUR) * HOUR);
  const end = visible.findIndex(frame => frame.time >= now + 48 * HOUR);
  if (end < 1) throw new Error('public_image_horizon_incomplete');
  const samples = [visible[0], visible[Math.floor(end / 2)], visible[end]];
  await Promise.all(samples.map(async frame => {
    const template = frame.global_tiles?.url_template;
    if (!/^data\/world\/\d{10}-\d{3}-g[12]\/\{z\}\/\{x\}\/\{y\}\.png$/.test(template || '')) {
      throw new Error('public_world_template_invalid');
    }
    const prefix = template.split('{z}')[0];
    const [regional, world, record] = await Promise.all([
      readBytes(frame.url, fetcher, now, 4 * 1024 * 1024),
      readBytes(prefix + '0/0/0.png', fetcher, now, 1024 * 1024),
      readJson(prefix + 'ready.json', fetcher, now),
    ]);
    verifyPng(regional, frame.sha256);
    if (record.time !== frame.time || record.model_run !== frame.global_tiles.model_run ||
        record.max_zoom !== 4) throw new Error('public_world_record_mismatch');
    verifyPng(world, record.tiles?.['0/0/0.png'], 256);
  }));
  return {sampled_hours: samples.map(frame => frame.time), regional_images: 3, world_images: 3};
}

async function verifyPublished({expectedPublishedAt, fetcher = fetch, clock = () => Date.now() / 1000,
  timeoutSeconds = PROPAGATION_SECONDS,
  pause = ms => new Promise(resolve => setTimeout(resolve, ms)), log = console.log}) {
  if (!Number.isFinite(expectedPublishedAt) || expectedPublishedAt <= 0 ||
      !Number.isFinite(timeoutSeconds) || timeoutSeconds < 1 ||
      timeoutSeconds > PROPAGATION_SECONDS) throw new Error('invalid_verification_inputs');
  const started = clock(), deadline = started + timeoutSeconds;
  let reason = 'publication_not_visible', loggedReason = null, loggedAt = -Infinity;
  do {
    const now = clock();
    let observedPublishedAt = null;
    try {
      const {health, manifest} = await readPublication({fetcher, now});
      observedPublishedAt = manifest?.published_at ?? null;
      const decision = evaluatePublication(health, manifest, now);
      reason = decision.reason;
      if (!decision.refresh && manifest.published_at >= expectedPublishedAt) {
        const images = await verifyImages(manifest, {fetcher, now});
        const result = {status: 'verified', published_at: manifest.published_at,
          available_until: manifest.available_until, visible_hours: 48, global_coverage: true, ...images};
        log(JSON.stringify(result)); return result;
      }
      if (!decision.refresh) reason = 'new_publication_not_visible';
    } catch (_) { reason = 'public_data_or_images_unavailable'; }
    if (reason !== loggedReason || clock() - loggedAt >= 60) {
      log(JSON.stringify({status: 'waiting_for_publication', reason,
        elapsed_seconds: Math.max(0, Math.floor(clock() - started)),
        expected_published_at: expectedPublishedAt, observed_published_at: observedPublishedAt}));
      loggedAt = clock(); loggedReason = reason;
    }
    if (clock() >= deadline) break;
    await pause(Math.min(10000, (deadline - clock()) * 1000));
  } while (true);
  throw new Error('Public radar verification did not complete: ' + reason);
}

module.exports = {evaluatePublication, readPublication, verifyImages, verifyPublished, publicUrl};
if (require.main === module) {
  const fs = require('node:fs');
  const expectedPublishedAt = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).published_at;
  verifyPublished({expectedPublishedAt}).catch(error => {
    console.error(error.message); process.exitCode = 1;
  });
}
