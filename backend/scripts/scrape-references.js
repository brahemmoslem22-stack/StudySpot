// Collect official programmes and past papers for the free document checker:  npm run scrape:references
const mongoose = require('mongoose');
const config = require('../src/config');
const { scrapeReferences } = require('../src/services/scraper/referenceScraper');

(async () => {
  await mongoose.connect(config.mongoUri);
  const n = await scrapeReferences();
  console.log(`${n} reference texts saved`);
  await mongoose.disconnect();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
