// ZXScanner's service worker, written into build/web/sw.js by
// tool/web_sw.py after `flutter build web`: the app works without a
// network after its first visit, and files and text shared to the
// installed app (Web Share Target, manifest.json) reach it.
//
// Every file of the build is cached when the worker installs; a new build
// has a new version, whose worker replaces the old cache. Fonts that
// Flutter fetches for other scripts are cached as they are used.
const VERSION = '__VERSION__';
const FILES = __FILES__;
const APP = `zxs-app-${VERSION}`;
const FONTS = 'zxs-fonts';
// Read and emptied by the app (lib/platform/shared/shared_files_web.dart).
const SHARED = 'zxs-shared';

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(APP)
      .then((cache) => cache.addAll(FILES.map((f) => new Request(f, { cache: 'reload' }))))
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('zxs-app-') && k !== APP).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method === 'POST' && url.pathname.endsWith('/share-target')) {
    event.respondWith(share(request));
    return;
  }
  if (request.method !== 'GET') return;
  if (url.origin === self.location.origin) {
    event.respondWith(fromApp(request));
  } else if (url.hostname === 'fonts.gstatic.com' || url.hostname === 'fonts.googleapis.com') {
    event.respondWith(fromFonts(request));
  }
});

// The build's files from the cache; pages are the app's one page.
async function fromApp(request) {
  const cache = await caches.open(APP);
  const key = request.mode === 'navigate' ? 'index.html' : request;
  const hit = await cache.match(key, { ignoreSearch: true });
  if (hit) return hit;
  try {
    // Kept for next time: a file the list left out.
    const response = await fetch(request);
    if (response.ok) await cache.put(request, response.clone());
    return response;
  } catch (e) {
    return (await cache.match('index.html')) ?? Response.error();
  }
}

// Fonts: from the cache, else from the network and kept.
async function fromFonts(request) {
  const cache = await caches.open(FONTS);
  const hit = await cache.match(request);
  if (hit) return hit;
  const response = await fetch(request);
  if (response.ok || response.type === 'opaque') await cache.put(request, response.clone());
  return response;
}

// A share to the installed app: keeps the files (or the text) for the app
// and opens its page that reads them.
async function share(request) {
  const data = await request.formData();
  const cache = await caches.open(SHARED);
  for (const key of await cache.keys()) await cache.delete(key);
  let n = 0;
  const keep = (body, type, name) =>
    cache.put(new URL(`shared/${n++}`, self.registration.scope).href, new Response(body, {
      headers: { 'Content-Type': type, 'X-Name': encodeURIComponent(name) },
    }));
  for (const file of data.getAll('files')) {
    if (typeof file === 'string') continue;
    await keep(file, file.type || 'application/octet-stream', file.name || 'Shared');
  }
  if (n === 0) {
    const text = [data.get('url'), data.get('text')].find((v) => typeof v === 'string' && v.trim());
    if (text) await keep(text, 'text/plain', data.get('title') || 'Shared text');
  }
  return Response.redirect(new URL('./#/scan/shared', self.registration.scope).href, 303);
}
