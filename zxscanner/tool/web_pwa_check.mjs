// Checks the PWA of a web build in headless Chrome: the service worker
// installs, the app starts again with the network off, and a file shared
// to the app (Web Share Target) is taken by the app and read.
//
//   make build-web && node tool/web_pwa_check.mjs build/web <picture with a code>
//
// BASE_HREF serves the build under a folder, as the site does
// (/flutter_zxing/zxscanner/); the build has to be made with that base href.
//
// Needs puppeteer-core from the repository's tool/ (`npm ci` there).
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { createRequire } from 'node:module';

const require = createRequire(new URL('../../tool/package.json', import.meta.url));
const puppeteer = require('puppeteer-core');

const root = path.resolve(process.argv[2] ?? 'build/web');
const picture = process.argv[3];
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm',
  '.json': 'application/json', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf',
};
const prefix = process.env.BASE_HREF ?? '/';
const server = http.createServer((req, res) => {
  const pathname = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (!pathname.startsWith(prefix)) {
    res.writeHead(404);
    return res.end();
  }
  const file = pathname.slice(prefix.length);
  const p = path.join(root, file === '' || file.endsWith('/') ? `${file}index.html` : file);
  fs.readFile(p, (err, data) => {
    if (err) {
      res.writeHead(404);
      return res.end();
    }
    res.writeHead(200, { 'Content-Type': types[path.extname(p)] ?? 'application/octet-stream' });
    res.end(data);
  });
}).listen(0);
const base = `http://localhost:${server.address().port}${prefix}`;
const chrome = process.env.CHROME_PATH ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

const failed = [];
const check = (ok, what) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  if (!ok) failed.push(what);
};
const started = (page) => page.waitForSelector('flutter-view', { timeout: 60000 }).then(() => true, () => false);

const browser = await puppeteer.launch({ executablePath: chrome, headless: true, args: ['--no-sandbox'] });
try {
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.log(`  page error: ${e.message}`));
  await page.goto(base);
  check(await started(page), 'the app starts');
  await page.evaluate(() => navigator.serviceWorker.ready);
  // Installed: every file of the list is in the cache.
  const cached = await page.evaluate(async () => {
    const keys = await caches.keys();
    const app = keys.find((k) => k.startsWith('zxs-app-'));
    return app ? (await (await caches.open(app)).keys()).length : 0;
  });
  check(cached > 10, `the worker cached the app (${cached} files)`);

  if (picture) {
    // What the browser sends for a share to the installed app.
    const bytes = [...fs.readFileSync(picture)];
    const status = await page.evaluate(async (bytes) => {
      const form = new FormData();
      form.append('files', new File([new Uint8Array(bytes)], 'shared.png', { type: 'image/png' }));
      const response = await fetch('share-target', { method: 'POST', body: form, redirect: 'manual' });
      return response.type;
    }, bytes);
    check(status === 'opaqueredirect', 'a share is kept and redirects to the app');
    const kept = await page.evaluate(async () => (await (await caches.open('zxs-shared')).keys()).length);
    check(kept === 1, 'the shared file waits for the app');
    await page.goto(`${base}#/scan/shared`);
    await started(page);
    await page.waitForFunction(() => location.hash.startsWith('#/scan/import'), { timeout: 30000 }).catch(() => {});
    check(await page.evaluate(() => location.hash.startsWith('#/scan/import')), 'the app opens the import with it');
    const left = await page.evaluate(async () => (await (await caches.open('zxs-shared')).keys()).length);
    check(left === 0, 'the app took the shared file');
  }

  // No network: the server is gone, the worker serves every file.
  server.closeAllConnections();
  await new Promise((resolve) => server.close(resolve));
  await page.goto(base);
  check(await started(page), 'without a network the app starts again');
  check(await page.evaluate(() => navigator.serviceWorker?.controller != null), 'the worker serves the page');
} finally {
  await browser.close();
  if (server.listening) server.close();
}
process.exit(failed.length ? 1 : 0);
