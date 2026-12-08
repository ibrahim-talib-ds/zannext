const functions = require('firebase-functions');
const https = require('https');
const dns = require('dns').promises;
const net = require('net');

// The only active Firebase Function is a public image proxy for Flutter Web.
// It is intentionally restricted to known image CDNs and public IP addresses.
const imageProxyRuntimeOptions = {
  minInstances: 0,
  maxInstances: 10,
  timeoutSeconds: 15,
  memory: '256MB',
};

const ALLOWED_IMAGE_HOSTS = new Set([
  'res.cloudinary.com',
  'static.vecteezy.com',
  'png.pngtree.com',
  'mir-s3-cdn-cf.behance.net',
  'encrypted-tbn0.gstatic.com',
  'storage.googleapis.com',
  'static.thenounproject.com',
  'cdn-icons-png.flaticon.com',
  'pngimg.com',
  'img.freepik.com',
  'www.pngplay.com',
  'thumbs.dreamstime.com',
  'img.vitkac.com',
  'www.pngall.com',
  'www.nixon.com',
  'freepngimg.com',
  'rosepng.com',
  'i.ibb.co',
  'ibb.co',
  'picsum.photos',
  'media.istockphoto.com',
  'images.rawpixel.com',
  'i.ebayimg.com',
]);

const ALLOWED_ORIGINS = new Set([
  'https://zannext-f6ff1.web.app',
  'https://zannext-f6ff1.firebaseapp.com',
  'http://localhost:8080',
  'http://localhost:8000',
  'http://127.0.0.1:8000',
  ...(process.env.CORS_PROXY_ALLOWED_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
]);

const MAX_IMAGE_BYTES = 5 * 1024 * 1024;

function isPrivateAddress(address) {
  const family = net.isIP(address);
  if (family === 4) {
    const [a, b, c] = address.split('.').map(Number);
    return a === 0 || a === 10 || a === 127 || a >= 224 ||
      (a === 169 && b === 254) ||
      (a === 172 && b >= 16 && b <= 31) ||
      (a === 192 && (b === 168 || b === 0 || (b === 0 && c === 2))) ||
      (a === 100 && b >= 64 && b <= 127) ||
      (a === 198 && (b === 18 || b === 19 || b === 51)) ||
      (a === 203 && b === 0 && c === 113);
  }
  if (family === 6) {
    const normalized = address.toLowerCase().split('%')[0];
    return normalized === '::' || normalized === '::1' ||
      normalized.startsWith('fc') || normalized.startsWith('fd') ||
      normalized.startsWith('fe80') || normalized.startsWith('::ffff:') ||
      normalized.startsWith('2001:db8') || normalized.startsWith('ff');
  }
  return true;
}

function applyCors(req, res) {
  const origin = req.get('Origin');
  const isLocalOrigin = origin && /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
  if (origin && !ALLOWED_ORIGINS.has(origin) && !isLocalOrigin) return false;
  res.setHeader('Access-Control-Allow-Origin', origin || '*');
  res.setHeader('Vary', 'Origin');
  res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  return true;
}

exports.corsProxy = functions
  .runWith(imageProxyRuntimeOptions)
  .https.onRequest(async (req, res) => {
    if (!applyCors(req, res)) return res.status(403).send('Origin not allowed.');
    if (req.method === 'OPTIONS') return res.status(204).end();
    if (req.method !== 'GET') return res.status(405).send('Method not allowed.');

    const rawUrl = req.query.url;
    if (typeof rawUrl !== 'string' || !rawUrl) {
      return res.status(400).send('Image URL is required.');
    }

    let target;
    try {
      target = new URL(rawUrl);
    } catch (_) {
      return res.status(400).send('Invalid image URL.');
    }
    if (target.protocol !== 'https:' || target.username || target.password ||
        target.port || !ALLOWED_IMAGE_HOSTS.has(target.hostname.toLowerCase())) {
      return res.status(403).send('Image host is not allowed.');
    }

    try {
      const addresses = await dns.lookup(target.hostname, { all: true, verbatim: true });
      if (!addresses.length || addresses.some((entry) => isPrivateAddress(entry.address))) {
        return res.status(403).send('Image host resolved to a restricted address.');
      }
      const selected = addresses[0];
      const upstream = https.get(target, {
        timeout: 10000,
        lookup: (_hostname, _options, callback) =>
          callback(null, selected.address, selected.family),
      }, (response) => {
        const contentType = String(response.headers['content-type'] || '').toLowerCase();
        const contentLength = Number(response.headers['content-length'] || 0);
        if (response.statusCode !== 200 || !contentType.startsWith('image/')) {
          response.resume();
          return res.status(415).send('Upstream did not return an image.');
        }
        if (contentLength > MAX_IMAGE_BYTES) {
          response.destroy();
          return res.status(413).send('Image is too large.');
        }
        res.setHeader('Content-Type', contentType);
        res.setHeader('Cache-Control', 'public, max-age=3600');
        let totalBytes = 0;
        response.on('data', (chunk) => {
          totalBytes += chunk.length;
          if (totalBytes > MAX_IMAGE_BYTES) response.destroy(new Error('image size limit exceeded'));
        });
        response.on('error', () => {
          if (!res.headersSent) res.status(413).end('Image is too large.');
          else res.destroy();
        });
        response.pipe(res);
      });
      upstream.on('timeout', () => upstream.destroy(new Error('upstream timeout')));
      upstream.on('error', () => {
        if (!res.headersSent) res.status(502).send('Image source unavailable.');
        else res.destroy();
      });
    } catch (_) {
      return res.status(502).send('Image source unavailable.');
    }
  });
