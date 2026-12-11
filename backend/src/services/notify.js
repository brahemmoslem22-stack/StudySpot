const nodemailer = require('nodemailer');
const config = require('../config');

// Sends the owner claim code by email (the studyspot29@gmail.com account, with an app password).
// Without SMTP_PASS, the code is printed in the server console so you can still test the app.

async function sendEmail(to, subject, text) {
  if (!config.smtp.host || !config.smtp.user || !config.smtp.pass) {
    console.log(`[dev mode] Email to ${to}: ${subject}\n${text}`);
    return { devMode: true };
  }
  const transporter = nodemailer.createTransport({
    host: config.smtp.host,
    port: config.smtp.port,
    secure: config.smtp.port === 465,
    auth: { user: config.smtp.user, pass: config.smtp.pass },
  });
  await transporter.sendMail({ from: config.smtp.from, to, subject, text });
  return { devMode: false };
}

module.exports = { sendEmail };
