// All settings come from the .env file. Default values are used when a setting is missing.
require('dotenv').config({ quiet: true });

const config = {
  port: Number(process.env.PORT || 4000),
  mongoUri: process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/studyspot',
  jwtSecret: process.env.JWT_SECRET || 'dev-secret-change-me-dev-secret-change-me',
  uploadDir: process.env.UPLOAD_DIR || './uploads',
  // Optional: folder of the Flutter web build. When set, the server also shows the app in the browser.
  webDir: process.env.WEB_DIR || '',
  maxDocumentMb: Number(process.env.MAX_DOCUMENT_MB || 25),
  maxChatFileMb: Number(process.env.MAX_CHAT_FILE_MB || 10),

  smtp: {
    host: process.env.SMTP_HOST || 'smtp.gmail.com',
    port: Number(process.env.SMTP_PORT || 465),
    user: process.env.SMTP_USER || 'studyspot29@gmail.com',
    pass: process.env.SMTP_PASS || '',
    from: process.env.MAIL_FROM || 'Study Spot <studyspot29@gmail.com>',
  },
  // Free SMS through your own Android phone with the "SMS Gateway for Android" app (cloud mode)
  androidSms: {
    url: process.env.ANDROID_SMS_URL || 'https://api.sms-gate.app/3rdparty/v1/message',
    user: process.env.ANDROID_SMS_USER || '',
    pass: process.env.ANDROID_SMS_PASS || '',
  },
  twilio: {
    sid: process.env.TWILIO_ACCOUNT_SID || '',
    token: process.env.TWILIO_AUTH_TOKEN || '',
    from: process.env.TWILIO_FROM_NUMBER || '',
  },

  scraper: {
    enabled: process.env.SCRAPER_ENABLED !== 'false',
    scrapeOnEmptyDb: process.env.SCRAPE_ON_EMPTY_DB !== 'false',
    userAgent: process.env.SCRAPER_USER_AGENT || 'StudySpotBot/1.0 (student project)',
    delayMs: Number(process.env.SCRAPER_DELAY_MS || 1500),
  },

  ai: {
    apiKey: process.env.ANTHROPIC_API_KEY || '',
    model: process.env.AI_MODEL || 'claude-opus-5-5',
    minConfidence: Number(process.env.AI_MIN_CONFIDENCE || 0.7),
  },
};

if (process.env.NODE_ENV === 'production' && config.jwtSecret.startsWith('dev-secret')) {
  throw new Error('Set a real JWT_SECRET in .env before running in production');
}

module.exports = config;
