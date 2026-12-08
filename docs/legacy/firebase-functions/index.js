const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

// Public image proxy with a strict host allowlist, public-IP validation,
// pinned DNS lookup, image-only responses and a hard response-size limit.
const https = require("https");
const dns = require("dns").promises;
const net = require("net");
const cors = require("cors")({ origin: true });
const imageProxyRuntimeOptions = { minInstances: 0, maxInstances: 10, timeoutSeconds: 15, memory: "256MB" };
const ALLOWED_IMAGE_HOSTS = new Set([
  "res.cloudinary.com",
  "static.vecteezy.com",
  "png.pngtree.com",
  "mir-s3-cdn-cf.behance.net",
  "encrypted-tbn0.gstatic.com",
  "storage.googleapis.com",
  "static.thenounproject.com",
  "cdn-icons-png.flaticon.com",
  "pngimg.com",
  "img.freepik.com",
  "www.pngplay.com",
  "thumbs.dreamstime.com",
  "img.vitkac.com",
  "www.pngall.com",
  "www.nixon.com",
  "freepngimg.com",
  "rosepng.com",
  "i.ibb.co",
  "ibb.co",
  "picsum.photos",
  "media.istockphoto.com",
  "images.rawpixel.com",
  "i.ebayimg.com",
]);
const MAX_IMAGE_BYTES = 5 * 1024 * 1024;

function isPrivateAddress(address) {
  const family = net.isIP(address);
  if (family === 4) {
    const [a, b] = address.split(".").map(Number);
    return a === 0 || a === 10 || a === 127 || a >= 224 ||
      (a === 169 && b === 254) ||
      (a === 172 && b >= 16 && b <= 31) ||
      (a === 192 && b === 168) ||
      (a === 100 && b >= 64 && b <= 127);
  }
  if (family === 6) {
    const normalized = address.toLowerCase().split("%")[0];
    return normalized === "::" || normalized === "::1" ||
      normalized.startsWith("fc") || normalized.startsWith("fd") ||
      normalized.startsWith("fe80") || normalized.startsWith("::ffff:");
  }
  return true;
}

exports.corsProxy = functions
  .runWith(imageProxyRuntimeOptions)
  .https.onRequest((req, res) => {
    cors(req, res, () => {
      if (req.method !== "GET") return res.status(405).send("Method not allowed.");
      const rawUrl = req.query.url;
      if (typeof rawUrl !== "string" || !rawUrl) {
        return res.status(400).send("Image URL is required.");
      }

      let target;
      try {
        target = new URL(rawUrl);
      } catch (_) {
        return res.status(400).send("Invalid image URL.");
      }
      if (target.protocol !== "https:" || target.username || target.password ||
          target.port || !ALLOWED_IMAGE_HOSTS.has(target.hostname.toLowerCase())) {
        return res.status(403).send("Image host is not allowed.");
      }

      dns.lookup(target.hostname, { all: true, verbatim: true })
        .then((addresses) => {
          if (!addresses.length || addresses.some((entry) => isPrivateAddress(entry.address))) {
            return res.status(403).send("Image host resolved to a restricted address.");
          }
          const selected = addresses[0];
          const upstream = https.get(target, {
            timeout: 10000,
            lookup: (_hostname, _options, callback) =>
              callback(null, selected.address, selected.family),
          }, (response) => {
            const contentType = String(response.headers["content-type"] || "").toLowerCase();
            const contentLength = Number(response.headers["content-length"] || 0);
            if (response.statusCode !== 200 || !contentType.startsWith("image/")) {
              response.resume();
              return res.status(415).send("Upstream did not return an image.");
            }
            if (contentLength > MAX_IMAGE_BYTES) {
              response.destroy();
              return res.status(413).send("Image is too large.");
            }
            res.setHeader("Content-Type", contentType);
            res.setHeader("Cache-Control", "public, max-age=3600");
            let totalBytes = 0;
            response.on("data", (chunk) => {
              totalBytes += chunk.length;
              if (totalBytes > MAX_IMAGE_BYTES) {
                response.destroy(new Error("image size limit exceeded"));
              }
            });
            response.on("error", () => {
              if (!res.headersSent) res.status(413).end("Image is too large.");
              else res.destroy();
            });
            response.pipe(res);
          });
          upstream.on("timeout", () => upstream.destroy(new Error("upstream timeout")));
          upstream.on("error", () => {
            if (!res.headersSent) res.status(502).send("Image source unavailable.");
            else res.destroy();
          });
        })
        .catch(() => res.status(502).send("Image source unavailable."));
    });
  });

const stripeModule = require("stripe");

// Credentials are supplied through Firebase Functions environment variables.
// Never commit Stripe secret keys to source control.
const secretKey = (isProd) =>
  isProd
    ? (process.env.STRIPE_SECRET_KEY || "")
    : (process.env.STRIPE_TEST_SECRET_KEY || "");

/**
 *
 */
exports.initStripePayment = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    return "Unauthenticated calls are not allowed.";
  }
  return await initPayment(data, true);
});

/**
 *
 */
exports.initStripeTestPayment = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      return "Unauthenticated calls are not allowed.";
    }
    return await initPayment(data, false);
  },
);

async function initPayment(data, isProd) {
  try {
    const configuredSecret = secretKey(isProd);
    if (!configuredSecret) {
      return { success: false, error: "Stripe is not configured on the server." };
    }
    const stripe = new stripeModule.Stripe(configuredSecret, {
      apiVersion: "2020-08-27",
    });

    const customers = await stripe.customers.list({
      email: data.email,
      limit: 1,
    });
    var customer = customers.data[0];
    if (!customer) {
      customer = await stripe.customers.create({
        email: data.email,
        ...(data.name && { name: data.name }),
      });
    }

    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customer.id },
      { apiVersion: "2020-08-27" },
    );
    const paymentIntent = await stripe.paymentIntents.create({
      amount: data.amount,
      currency: data.currency,
      customer: customer.id,
      ...(data.description && { description: data.description }),
    });

    return {
      paymentId: paymentIntent.id,
      paymentIntent: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customer.id,
      success: true,
    };
  } catch (error) {
    console.log(`Error: ${error}`);
    return { success: false, error: userFacingMessage(error) };
  }
}

/**
 * Sanitize the error message for the user.
 */
function userFacingMessage(error) {
  return error.type
    ? error.message
    : "An error occurred, developers have been alerted";
}
exports.onUserDeleted = functions.auth.user().onDelete(async (user) => {
  let firestore = admin.firestore();
  let userRef = firestore.doc("users/" + user.uid);
});
