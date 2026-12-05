// Collects coworking spaces, cafés and libraries from the web and saves them.
// Runs automatically every 3 months (and once when the database is empty).
//
// Rules:
//  - a spot found again is updated, never duplicated
//  - fields the owner edited are never overwritten ("the owner wins")
//  - empty scraped values never erase existing values
const cron = require('node-cron');
const config = require('../../config');
const Spot = require('../../models/Spot');
const Setting = require('../../models/Setting');
const { scrapeOsm } = require('./osm');
const { scrapeWorkin } = require('./workin');
const { completeContacts } = require('./contactFinder');
const { geocode } = require('./geocode');
const { scrapeReferences } = require('./referenceScraper');
const ReferenceText = require('../../models/ReferenceText');

const FIELDS = ['name', 'type', 'description', 'address', 'city', 'location', 'phone', 'email', 'website', 'openingHours', 'prices', 'amenities', 'photos'];

const simple = (s) => String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^a-z0-9]/g, '');

function isEmpty(v) {
  return v === undefined || v === null || v === '' || (Array.isArray(v) && v.length === 0) || (typeof v === 'object' && !Array.isArray(v) && !v.coordinates);
}

/** Saves one scraped spot. Returns 'inserted', 'updated' or 'skipped'. */
async function saveScrapedSpot(data) {
  let spot = await Spot.findOne({ source: data.source, sourceId: data.sourceId });
  if (!spot && data.name) {
    // The same place may come from another website: match on name + city
    const sameName = await Spot.find({ city: new RegExp(`^${(data.city || '').replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`, 'i') }).select('name');
    const match = sameName.find((s) => simple(s.name) === simple(data.name));
    if (match) spot = await Spot.findById(match._id);
  }

  if (!spot) {
    const doc = Object.fromEntries(Object.entries(data).filter(([, v]) => !isEmpty(v)));
    await Spot.create({ ...doc, lastScrapedAt: new Date() });
    return 'inserted';
  }

  for (const field of FIELDS) {
    if (spot.ownerEditedFields.includes(field)) continue; // the owner wins
    if (isEmpty(data[field])) continue; // don't erase with nothing
    if (spot.source !== data.source && !isEmpty(spot[field]) && field !== 'photos') continue; // keep the first source's values, only fill gaps
    spot[field] = data[field];
  }
  spot.lastScrapedAt = new Date();
  await spot.save();
  return 'updated';
}

let running = false;

async function runScrape({ sources = { osm: scrapeOsm, workin: scrapeWorkin } } = {}) {
  if (running) return { skipped: true };
  running = true;
  const stats = { inserted: 0, updated: 0, failedSources: [] };
  try {
    for (const [name, scrape] of Object.entries(sources)) {
      let items = [];
      try {
        console.log(`[scraper] reading ${name}...`);
        items = await scrape();
        console.log(`[scraper] ${name}: ${items.length} places found`);
      } catch (err) {
        console.warn(`[scraper] ${name} failed: ${err.message}`);
        stats.failedSources.push(name);
        continue;
      }
      for (let item of items) {
        try {
          // Coworking spaces need a contact so their owner can claim them
          if (item.type === 'COWORKING' && (!item.email || !item.phone)) item = await completeContacts(item);
          if (!item.location && item.address) item.location = (await geocode(item.address, item.city)) || undefined;
          const r = await saveScrapedSpot(item);
          stats[r] += 1;
        } catch (err) {
          console.warn(`[scraper] could not save "${item.name}": ${err.message}`);
        }
      }
    }
    await Setting.set('lastScrapeAt', new Date().toISOString());
    console.log(`[scraper] done: ${stats.inserted} new, ${stats.updated} updated`);
    return stats;
  } finally {
    running = false;
  }
}

/** Starts the 3-month schedule, and a first run if the database has no spots. */
async function startScheduler() {
  if (!config.scraper.enabled) return;
  // 03:00 on the 1st day of January, April, July and October = every 3 months
  cron.schedule('0 3 1 1,4,7,10 *', async () => {
    await runScrape().catch((e) => console.error(e));
    await scrapeReferences().catch((e) => console.error(e));
  }, { timezone: 'Africa/Tunis' });

  const last = await Setting.get('lastScrapeAt');
  const tooOld = last && Date.now() - new Date(last).getTime() > 92 * 24 * 3600 * 1000;
  const empty = (await Spot.estimatedDocumentCount()) === 0;
  if ((empty && config.scraper.scrapeOnEmptyDb) || tooOld) {
    runScrape().catch((e) => console.error(e)); // in the background, the API keeps working
  }
  if ((await ReferenceText.estimatedDocumentCount()) === 0) {
    scrapeReferences().catch((e) => console.error(e));
  }
}

module.exports = { runScrape, saveScrapedSpot, startScheduler };
