// Source 2: workin.space, a public directory of coworking spaces in Tunisia.
// We read the list pages, then each space's page (name, address, hours, prices,
// amenities, photos). Its pages show no phone or email, so the contact finder and
// OpenStreetMap complete those when they can.
const cheerio = require('cheerio');
const { fetchPage } = require('./http');

const BASE = 'https://workin.space';
const START = `${BASE}/fr/tunisie`;
const DETAIL_RE = /^\/fr\/tunisie\/([a-z0-9-]+)\/([a-z0-9-]+)\/?$/;
const CITY_RE = /^\/fr\/tunisie\/([a-z0-9-]+)\/?$/;
const MAX_DETAIL_PAGES = 300;

const AMENITIES = [
  [/wi-?fi/i, 'Wi-Fi'],
  [/climatisation/i, 'Air conditioning'],
  [/imprimante/i, 'Printer'],
  [/salles? de r[ée]union/i, 'Meeting rooms'],
  [/acc[èe]s 24\s*\/\s*7/i, '24/7 access'],
  [/cuisine/i, 'Kitchen'],
  [/boissons chaudes|caf[ée] offert/i, 'Hot drinks'],
  [/caf[ée]t[ée]ria/i, 'Cafeteria'],
  [/lumi[èe]re naturelle/i, 'Natural light'],
  [/parking/i, 'Parking'],
  [/casiers|rangements individuels/i, 'Lockers'],
];

const OFFERS = ['Bureau privatif', 'Poste en open space', 'Salle de réunion', 'Domiciliation'];
const OFFER_NAMES = { 'Bureau privatif': 'Private office', 'Poste en open space': 'Open space desk', 'Salle de réunion': 'Meeting room', Domiciliation: 'Business address' };

function cityName(slug) {
  return slug.split('-').map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
}

/** Finds detail links and city links on a list page. */
function parseListPage(html) {
  const $ = cheerio.load(html);
  const details = new Set();
  const cities = new Set();
  $('a[href]').each((_, a) => {
    let path;
    try {
      path = new URL($(a).attr('href'), BASE).pathname;
    } catch {
      return;
    }
    if (DETAIL_RE.test(path)) details.add(BASE + path.replace(/\/$/, ''));
    else if (CITY_RE.test(path)) cities.add(BASE + path.replace(/\/$/, ''));
  });
  return { details: [...details], cities: [...cities] };
}

/** Reads one coworking page. */
function parseDetailPage(html, url) {
  const $ = cheerio.load(html);
  const [, citySlug, slug] = new URL(url).pathname.match(DETAIL_RE) || [];
  const name = ($('h1').first().text() || '').replace(/\s+/g, ' ').trim();
  if (!name) return null;
  const bodyText = $('body').text().replace(/ /g, ' ');
  const lines = bodyText.split(/\n+/).map((l) => l.replace(/\s+/g, ' ').trim()).filter(Boolean);

  // Address: structured data first, then the first line with a 4-digit Tunisian postal code
  let address = '';
  let location;
  $('script[type="application/ld+json"]').each((_, s) => {
    try {
      const data = JSON.parse($(s).contents().text());
      for (const item of [].concat(data['@graph'] || data)) {
        const a = item.address;
        if (a && !address) address = typeof a === 'string' ? a : [a.streetAddress, a.postalCode, a.addressLocality].filter(Boolean).join(', ');
        const g = item.geo;
        if (g && g.latitude && g.longitude && !location) location = { type: 'Point', coordinates: [Number(g.longitude), Number(g.latitude)] };
      }
    } catch {
      /* ignore broken JSON-LD */
    }
  });
  if (!address) address = lines.find((l) => /\b\d{4}\b/.test(l) && /(av\.|avenue|rue|immeuble|route|centre|résidence|lac|bloc)/i.test(l) && l.length < 200) || '';

  // Opening hours such as "Lun–Ven : 9h–18h"
  const hours = [];
  const hoursRe = /(Lun|Mar|Mer|Jeu|Ven|Sam|Dim)[a-zé]*\.?(\s*[–-]\s*(Lun|Mar|Mer|Jeu|Ven|Sam|Dim)[a-zé]*\.?)?\s*:\s*(\d{1,2}h\d{0,2}\s*[–-]\s*\d{1,2}h\d{0,2}|ferm[ée])/gi;
  let m;
  const seen = new Set();
  while ((m = hoursRe.exec(bodyText)) && hours.length < 7) {
    const h = m[0].replace(/\s+/g, ' ').trim();
    if (!seen.has(h)) {
      seen.add(h);
      hours.push(h);
    }
  }

  // Prices such as "Poste en open space 15 TND /jour /pers."
  const prices = [];
  for (const offer of OFFERS) {
    const idx = lines.findIndex((l) => l.toLowerCase().startsWith(offer.toLowerCase()));
    if (idx === -1) continue;
    const near = lines.slice(idx, idx + 4).join(' ');
    const p = near.match(/(?:dès\s*)?\d[\d\s]*(?:[.,]\d+)?\s*TND[^A-Z]{0,30}|Prix sur demande/i);
    if (p) prices.push({ label: OFFER_NAMES[offer], price: p[0].replace(/\s+/g, ' ').trim() });
  }

  const amenities = AMENITIES.filter(([re]) => re.test(bodyText)).map(([, label]) => label);

  const photos = [];
  $('img').each((_, img) => {
    const src = $(img).attr('data-src') || $(img).attr('src') || '';
    if (!src || src.startsWith('data:') || /logo|icon|avatar|flag/i.test(src)) return;
    const abs = new URL(src, BASE).href;
    if (/\.(jpe?g|png|webp)(\?|$)/i.test(abs) && !photos.includes(abs) && photos.length < 8) photos.push(abs);
  });

  // Contact links that point to the space itself (not to workin.space)
  let email = '';
  let phone = '';
  let website = '';
  $('a[href^="mailto:"]').each((_, a) => {
    const e = $(a).attr('href').slice(7).split('?')[0].trim().toLowerCase();
    if (!email && !e.endsWith('workin.space')) email = e;
  });
  $('a[href^="tel:"]').each((_, a) => {
    if (!phone) phone = $(a).attr('href').slice(4).trim();
  });

  const description = ($('meta[name="description"]').attr('content') || '').trim();

  return {
    source: 'WORKIN',
    sourceId: `${citySlug}/${slug}`,
    sourceUrl: url,
    name,
    type: 'COWORKING',
    description,
    address,
    city: cityName(citySlug || ''),
    location,
    phone,
    email,
    website,
    openingHours: hours.join(', '),
    prices,
    amenities,
    photos,
  };
}

async function scrapeWorkin({ fetch = fetchPage } = {}) {
  const startHtml = await fetch(START);
  if (!startHtml) return [];
  const first = parseListPage(startHtml);
  const details = new Set(first.details);
  // City pages list more spaces
  for (const cityUrl of first.cities) {
    const html = await fetch(cityUrl);
    if (html) parseListPage(html).details.forEach((d) => details.add(d));
  }
  const spots = [];
  for (const url of [...details].slice(0, MAX_DETAIL_PAGES)) {
    const html = await fetch(url);
    const spot = html && parseDetailPage(html, url);
    if (spot) spots.push(spot);
  }
  return spots;
}

module.exports = { scrapeWorkin, parseListPage, parseDetailPage };
