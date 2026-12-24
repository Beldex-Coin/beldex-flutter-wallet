// Forwards the wallet's SwapSpace calls, adding the API key and the user's IP.
// No dependencies; needs Node 18 or newer. See README.md.
const http = require('http');
const net = require('net');

const API_KEY = process.env.SWAPSPACE_API_KEY;
const PORT = Number(process.env.PORT || 8787);
const UPSTREAM = process.env.UPSTREAM || 'https://api.swapspace.co';
// Set to 1 only when a reverse proxy you control appends X-Forwarded-For.
const TRUST_PROXY = process.env.TRUST_PROXY === '1';
// For local testing, where the caller's address is private.
const DEV_USER_IP = process.env.DEV_USER_IP || '';
const LIMIT_PER_MINUTE = Number(process.env.LIMIT_PER_MINUTE || 120);
const MAX_BODY = 16 * 1024;

if (!API_KEY) {
  console.error('Set SWAPSPACE_API_KEY.');
  process.exit(1);
}

const GET_PATHS = [
  /^\/api\/v2\/currencies$/,
  /^\/api\/v2\/partners$/,
  /^\/api\/v2\/amounts(\/best)?$/,
  /^\/api\/v2\/exchange\/[A-Za-z0-9_-]+$/,
];

const hits = new Map();
setInterval(() => hits.clear(), 60000).unref();

function clientIp(req) {
  if (DEV_USER_IP) return DEV_USER_IP;
  let ip = req.socket.remoteAddress || '';
  if (TRUST_PROXY) {
    const chain = String(req.headers['x-forwarded-for'] || '').split(',');
    const last = chain[chain.length - 1].trim();
    if (net.isIP(last)) ip = last;
  }
  return ip.replace(/^::ffff:/, '');
}

function reply(res, status, body, type = 'application/json') {
  res.writeHead(status, { 'Content-Type': type, 'Cache-Control': 'no-store' });
  res.end(typeof body === 'string' ? body : JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY) {
        reject(new Error('too large'));
        req.destroy();
      } else {
        chunks.push(chunk);
      }
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

async function handle(req, res) {
  const url = new URL(req.url, 'http://localhost');
  const ip = clientIp(req);
  const count = (hits.get(ip) || 0) + 1;
  hits.set(ip, count);
  if (count > LIMIT_PER_MINUTE) return reply(res, 429, { message: 'Too many requests' });

  const isGet = req.method === 'GET' && GET_PATHS.some((p) => p.test(url.pathname));
  const isCreate = req.method === 'POST' && url.pathname === '/api/v2/exchange';
  if (!isGet && !isCreate) return reply(res, 404, { message: 'Not found' });

  let body;
  if (isCreate) {
    let data;
    try {
      data = JSON.parse(await readBody(req));
    } catch (_) {
      return reply(res, 400, { message: 'Invalid request body' });
    }
    if (!data || typeof data !== 'object' || Array.isArray(data)) {
      return reply(res, 400, { message: 'Invalid request body' });
    }
    data.userIp = ip; // never taken from the app
    body = JSON.stringify(data);
  }

  const upstream = await fetch(UPSTREAM + url.pathname + url.search, {
    method: req.method,
    headers: {
      Authorization: API_KEY,
      Accept: 'application/json',
      'Content-Type': 'application/json',
    },
    body,
    signal: AbortSignal.timeout(15000),
  });
  reply(res, upstream.status, await upstream.text(),
    upstream.headers.get('content-type') || 'application/json');
}

http
  .createServer((req, res) => {
    handle(req, res).catch((error) => {
      console.error('proxy error:', error.message);
      if (!res.headersSent) reply(res, 502, { message: 'SwapSpace is unreachable' });
    });
  })
  .listen(PORT, () => console.log(`SwapSpace proxy on port ${PORT}`));
