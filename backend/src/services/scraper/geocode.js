// Finds GPS coordinates for an address with OpenStreetMap's Nominatim service.
// Their rules: at most 1 request per second, and a clear User-Agent. We follow both.
const { rawFetch, sleep } = require('./http');

let last = 0;
const cache = new Map();

async function geocode(address, city) {
  const q = [address, city, 'Tunisia'].filter(Boolean).join(', ');
  if (cache.has(q)) return cache.get(q);
  const wait = last + 1100 - Date.now();
  if (wait > 0) await sleep(wait);
  last = Date.now();
  let result = null;
  try {
    const url = `https://nominatim.openstreetmap.org/search?format=json&limit=1&countrycodes=tn&q=${encodeURIComponent(q)}`;
    const res = await rawFetch(url, { timeoutMs: 15000 });
    if (res.ok) {
      const [hit] = await res.json();
      if (hit) result = { type: 'Point', coordinates: [Number(hit.lon), Number(hit.lat)] };
    }
  } catch {
    result = null;
  }
  cache.set(q, result);
  return result;
}

module.exports = { geocode };
