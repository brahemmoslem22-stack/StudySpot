const nodemailer = require('nodemailer');
const config = require('../config');

// Sends the owner claim code by email (the studyspot29@gmail.com account, with an app password)
// or by SMS: through your own Android phone with the free "SMS Gateway for Android" app,
// or with Twilio (paid). Without settings, the code is printed in the
// server console so you can still test the app on your computer.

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

/**
 * Twilio needs numbers like +21653090039. Spots store them for people to read
 * ("+216 53 090 039", "53 090 039", "00216 53..."), so spaces and dashes are removed
 * and an 8-digit Tunisian number gets +216 in front.
 */
function toInternationalPhone(phone) {
  let digits = String(phone).replace(/[^\d+]/g, '');
  if (digits.startsWith('00')) digits = `+${digits.slice(2)}`;
  if (/^\d{8}$/.test(digits)) digits = `+216${digits}`;
  if (/^216\d{8}$/.test(digits)) digits = `+${digits}`;
  return digits;
}

function androidSmsAvailable() {
  return Boolean(config.androidSms.user && config.androidSms.pass);
}

/** Asks the Android phone (SMS Gateway for Android app) to send the SMS with its own SIM. */
async function sendSmsWithAndroid(to, text) {
  const res = await fetch(config.androidSms.url, {
    method: 'POST',
    headers: {
      Authorization: 'Basic ' + Buffer.from(`${config.androidSms.user}:${config.androidSms.pass}`).toString('base64'),
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ textMessage: { text }, phoneNumbers: [to] }),
  });
  if (!res.ok) throw new Error(`SMS failed: the Android phone gateway answered ${res.status}`);
  return { devMode: false };
}

async function sendSms(to, text) {
  to = toInternationalPhone(to);
  if (androidSmsAvailable()) return sendSmsWithAndroid(to, text);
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
  return androidSmsAvailable() || Boolean(config.twilio.sid && config.twilio.token && config.twilio.from);
}

module.exports = { sendEmail, sendSms, smsAvailable, toInternationalPhone };
