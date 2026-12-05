// A polite way to download web pages:
//  - respects each website's robots.txt (if a site says "don't crawl this", we don't)
//  - waits between two requests to the same website
//  - says who we are with a User-Agent
const robotsParser = require('robots-parser');
const config = require('../../config');

const robotsCache = new Map(); // origin -> parser (or null when robots.txt is missing)
const lastRequestAt = new Map(); // host -> timestamp

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function waitTurn(host) {
  const last = lastRequestAt.get(host) || 0;
  const wait = last + config.scraper.delayMs - Date.now();
  if (wait > 0) await sleep(wait);
  lastRequestAt.set(host, Date.now());
}

async function rawFetch(url, { method = 'GET', body, headers = {}, timeoutMs = 30000 } = {}) {
  return fetch(url, {
    method,
    body,
    headers: { 'User-Agent': config.scraper.userAgent, Accept: 'text/html,application/json,*/*', ...headers },
    signal: AbortSignal.timeout(timeoutMs),
    redirect: 'follow',
  });
}

async function isAllowed(url) {
  const { origin } = new URL(url);
  if (!robotsCache.has(origin)) {
    let parser = null;
    try {
      const res = await rawFetch(`${origin}/robots.txt`, { timeoutMs: 10000 });
      if (res.ok) parser = robotsParser(`${origin}/robots.txt`, await res.text());
    } catch {
      parser = null; // no robots.txt reachable: allowed
    }
    robotsCache.set(origin, parser);
  }
  const parser = robotsCache.get(origin);
  return parser ? parser.isAllowed(url, config.scraper.userAgent) !== false : true;
}

/**
 * Downloads a page and tells what happened:
 *   { content, status, error }  (content is null when it failed)
 * Use this when you want to decide yourself what to log.
 */
async function tryFetch(url, options = {}) {
  if (!(await isAllowed(url))) return { content: null, status: 0, error: 'robots.txt does not allow it' };
  await waitTurn(new URL(url).host);
  try {
    const res = await rawFetch(url, options);
    if (!res.ok) return { content: null, status: res.status, error: `answered ${res.status}` };
    const content = options.binary ? Buffer.from(await res.arrayBuffer()) : await res.text();
    return { content, status: res.status, error: null };
  } catch (err) {
    // "fetch failed" = the site is down, blocked, or has a bad HTTPS certificate
    const reason = err.cause?.code || err.cause?.message || err.message;
    return { content: null, status: 0, error: `failed: ${reason}` };
  }
}

/** Downloads a page as text. Returns null (and logs why) if it fails. */
async function fetchPage(url, options = {}) {
  const { content, error } = await tryFetch(url, options);
  if (error) console.log(`[scraper] ${url} ${error}`);
  return content;
}

module.exports = { fetchPage, tryFetch, rawFetch, isAllowed, sleep };
