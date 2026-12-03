// Many scraped spots have a website but no email/phone. This reads the website's
// home page and contact page to find them (we need one to send the owner claim code).
const cheerio = require('cheerio');
const { fetchPage } = require('./http');

const EMAIL_RE = /[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}/gi;
// Tunisian numbers: +216 / 00216 followed by 8 digits, or 8 digits starting with 2,3,4,5,7,9
const PHONE_RE = /(?:\+216|00216)?[\s.-]?\(?[234579]\d\)?[\s.-]?\d{3}[\s.-]?\d{3}/g;
const IGNORED_EMAIL = /(example|sentry|wixpress|domain|email)\.|\.(png|jpg|gif|webp)$/i;

function findContacts(html) {
  const $ = cheerio.load(html);
  let email = '';
  let phone = '';
  $('a[href^="mailto:"]').each((_, a) => {
    if (!email) email = $(a).attr('href').slice(7).split('?')[0].trim().toLowerCase();
  });
  $('a[href^="tel:"]').each((_, a) => {
    if (!phone) phone = $(a).attr('href').slice(4).replace(/\s/g, '');
  });
  const text = $('body').text();
  if (!email) email = (text.match(EMAIL_RE) || []).map((e) => e.toLowerCase()).find((e) => !IGNORED_EMAIL.test(e)) || '';
  if (!phone) phone = ((text.match(PHONE_RE) || [])[0] || '').replace(/[\s.()-]/g, '');
  const contactLink = $('a[href]').toArray().map((a) => $(a).attr('href')).find((h) => /contact/i.test(h || ''));
  return { email, phone, contactLink };
}

/** Fills spot.email / spot.phone from its website when they are missing. */
async function completeContacts(spot, { fetch = fetchPage } = {}) {
  if ((spot.email && spot.phone) || !spot.website) return spot;
  let site;
  try {
    site = new URL(spot.website.startsWith('http') ? spot.website : `https://${spot.website}`);
  } catch {
    return spot;
  }
  if (/facebook\.com|instagram\.com/i.test(site.host)) return spot; // their terms forbid scraping
  const home = await fetch(site.href);
  if (!home) return spot;
  let found = findContacts(home);
  if ((!found.email || !found.phone) && found.contactLink) {
    try {
      const contactHtml = await fetch(new URL(found.contactLink, site).href);
      if (contactHtml) {
        const more = findContacts(contactHtml);
        found = { email: found.email || more.email, phone: found.phone || more.phone };
      }
    } catch {
      /* bad link */
    }
  }
  return { ...spot, email: spot.email || found.email, phone: spot.phone || found.phone };
}

module.exports = { completeContacts, findContacts };
