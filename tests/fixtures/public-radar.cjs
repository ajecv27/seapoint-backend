'use strict';
// Explicit synthetic weather for unit tests only; never published as forecasts.
const {createHash} = require('node:crypto');
const NOW = 1796169600, HOUR = 3600;
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAADIklEQVR4nO3UMQHAIADAsLEbhShBCXqRwdFEQa+Ouc7+gKT/dQDwjgFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFAmAFA2AUENwN0op6LXwAAAABJRU5ErkJggg==', 'base64');
const SHA = createHash('sha256').update(PNG).digest('hex');
function publication() {
  const manifest = {status: 'ready', static_manifest_version: 1,
    published_at: NOW - HOUR, available_until: NOW + 72 * HOUR,
    global_coverage: true, rolling_horizon_hours: 48,
    frames: Array.from({length: 74}, (_, i) => ({time: NOW - HOUR + i * HOUR,
      url: `data/generations/20261202T000000Z/frame-${i}.png`, sha256: SHA,
      model_run: NOW - 6 * HOUR, global_tiles: {model_run: NOW - 6 * HOUR,
        url_template: `data/world/2026120118-${String(i + 5).padStart(3, '0')}-g1/{z}/{x}/{y}.png`}}))};
  return [{status: 'ready', static_manifest_version: 1,
    published_at: manifest.published_at, available_until: manifest.available_until}, manifest];
}
function fetchPublication(health, manifest, overrides = new Map()) {
  const calls = [];
  const fetcher = async url => {
    const path = new URL(url).pathname.replace('/seapoint-backend/', '');
    calls.push(path);
    if (overrides.has(path)) {
      const value = overrides.get(path);
      if (value instanceof Error) throw value;
      return value instanceof Response ? value.clone() : new Response(value);
    }
    if (path === 'health.json') return Response.json(health);
    if (path === 'data/latest.json') return Response.json(manifest);
    if (path.endsWith('/ready.json')) {
      const frame = manifest.frames.find(f => f.global_tiles.url_template.split('{z}')[0] === path.slice(0, -10));
      if (!frame) return new Response('', {status: 404});
      return Response.json({time: frame.time, model_run: frame.global_tiles.model_run,
        max_zoom: 4, tiles: {'0/0/0.png': SHA}});
    }
    return new Response(PNG, {headers: {'Content-Type': 'image/png'}});
  };
  return {fetcher, calls};
}
module.exports = {NOW, HOUR, PNG, SHA, publication, fetchPublication};
