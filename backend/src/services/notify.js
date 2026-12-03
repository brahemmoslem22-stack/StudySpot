const nodemailer = require('nodemailer');
const config = require('../config');

// Sends the owner claim code by email (any SMTP account, e.g. Gmail with an app password)
// or by SMS (Twilio, optional and paid). Without settings, the code is printed in the
// server console so you can still test the app on your computer.

async function sendEmail(to, subject, text) {
  if (!config.smtp.host || !config.smtp.user) {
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

async function sendSms(to, text) {
  if (!config.twilio.sid || !config.twilio.token || !config.twilio.from) {
    console.log(`[dev mode] SMS to ${to}: ${text}`);
    return { devMode: true };
  }
  const url = `https://api.twilio.com/2010-04-01/Accounts/${config.twilio.sid}/Messages.json`;
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: 'Basic ' + Buffer.from(`${config.twilio.sid}:${config.twilio.token}`).toString('base64'),
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: new URLSearchParams({ To: to, From: config.twilio.from, Body: text }),
  });
  if (!res.ok) throw new Error(`SMS failed (${res.status})`);
  return { devMode: false };
}

function smsAvailable() {
  return Boolean(config.twilio.sid && config.twilio.token && config.twilio.from);
}

module.exports = { sendEmail, sendSms, smsAvailable };
