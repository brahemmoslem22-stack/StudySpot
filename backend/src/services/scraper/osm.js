// Source 1: OpenStreetMap (free, open data). We ask the Overpass service for every
// coworking space, café and library in Tunisia.
const { rawFetch } = require('./http');

const OVERPASS_URL = 'https://overpass-api.de/api/interpreter';

const QUERY = `[out:json][timeout:120];
area["ISO3166-1"="TN"]["admin_level"="2"]->.tn;
(
  nwr["amenity"="coworking_space"](area.tn);
  nwr["office"="coworking"](area.tn);
  nwr["amenity"="cafe"](area.tn);
  nwr["amenity"="library"](area.tn);
);
out center tags;`;

function typeFromTags(tags) {
  if (tags.amenity === 'library') return 'LIBRARY';
  if (tags.amenity === 'cafe') return 'CAFE';
  return 'COWORKING';
}

/** Turns one OpenStreetMap element into our spot fields (or null if unusable). */
function toSpotData(el) {
  const tags = el.tags || {};
  const name = tags.name || tags['name:fr'] || tags['name:en'] || tags['name:ar'];
  const lat = el.lat ?? el.center?.lat;
  const lng = el.lon ?? el.center?.lon;
  if (!name || lat === undefined || lng === undefined) return null;
  const street = [tags['addr:housenumber'], tags['addr:street']].filter(Boolean).join(' ');
  const amenities = [];
  if (tags.internet_access && tags.internet_access !== 'no') amenities.push('Wi-Fi');
  if (tags['air_conditioning'] === 'yes') amenities.push('Air conditioning');
  if (tags.wheelchair === 'yes') amenities.push('Wheelchair access');
  return {
    source: 'OSM',
    sourceId: `${el.type}/${el.id}`,
    sourceUrl: `https://www.openstreetmap.org/${el.type}/${el.id}`,
    name: name.trim(),
    type: typeFromTags(tags),
    address: street,
    city: tags['addr:city'] || tags['addr:town'] || tags['addr:village'] || '',
    location: { type: 'Point', coordinates: [lng, lat] },
    phone: (tags['contact:phone'] || tags.phone || '').split(';')[0].trim(),
    email: (tags['contact:email'] || tags.email || '').split(';')[0].trim().toLowerCase(),
    website: tags['contact:website'] || tags.website || '',
    openingHours: tags.opening_hours || '',
    amenities,
  };
}

async function scrapeOsm() {
  const res = await rawFetch(OVERPASS_URL, {
    method: 'POST',
    body: new URLSearchParams({ data: QUERY }),
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    timeoutMs: 180000,
  });
  if (!res.ok) throw new Error(`Overpass answered ${res.status}`);
  const json = await res.json();
  return (json.elements || []).map(toSpotData).filter(Boolean);
}

module.exports = { scrapeOsm, toSpotData };
