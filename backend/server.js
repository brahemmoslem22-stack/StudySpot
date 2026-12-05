const mongoose = require('mongoose');
const config = require('./src/config');
const app = require('./src/app');
const { startScheduler } = require('./src/services/scraper');

async function startServer() {
  await mongoose.connect(config.mongoUri);
  console.log('Connected to MongoDB');
  app.listen(config.port, () => console.log(`Study Spot API on http://localhost:${config.port}`));
  await startScheduler();
}

startServer().catch((err) => {
  console.error('Could not start the server:', err.message);
  process.exit(1);
});
