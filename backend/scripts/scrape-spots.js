// Run the coworking/café/library scraper now:  npm run scrape:spots
const mongoose = require('mongoose');
const config = require('../src/config');
const { runScrape } = require('../src/services/scraper');

(async () => {
  await mongoose.connect(config.mongoUri);
  const stats = await runScrape();
  console.log(stats);
  await mongoose.disconnect();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
