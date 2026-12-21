'use strict';
// Cache the public catalogue shell only. No configuration, tokens, customer data,
// Supabase calls, order documents, API responses, or form submissions are cached.
const CACHE_PREFIX = 'velvet-pwa-public-';
const CACHE = CACHE_PREFIX + 'v17.0.0';
const SHELL = '/index.html';
const MARKER = '<!-- VELVET_PWA_SHELL_V17_0_0 -->';
const STATIC = new Set(['/manifest.webmanifest', '/velvet-icon-192.png', '/velvet-icon-512.png', '/velvet-icon-180.png', '/velvet-icon-maskable.png']);
async function publicShell(response) {
  return response && response.ok
    && (response.headers.get('content-type') || '').includes('text/html')
    && (await response.clone().text()).includes(MARKER);
}
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    const response = await fetch(new Request(SHELL, {cache:'reload',credentials:'omit'}));
    if (!await publicShell(response)) throw new Error('Public Velvet shell is not available');
    await cache.put(SHELL, response);
    for (const path of STATIC) {
      const asset = await fetch(new Request(path,{cache:'reload',credentials:'omit'}));
      if (!asset.ok) throw new Error('Missing PWA asset: ' + path);
      await cache.put(path,asset);
    }
    // Do not force an immediate update while customers may have an order open.
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(CACHE_PREFIX) && key !== CACHE) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', event => {
  const req = event.request;
  const url = new URL(req.url);
  // Only same-origin GETs for explicitly listed public static assets.
  if (req.method !== 'GET' || url.origin !== self.location.origin || url.search ||
      req.headers.has('authorization')) return;
  if (STATIC.has(url.pathname)) {
    event.respondWith((async () => {
      const cached = await (await caches.open(CACHE)).match(url.pathname);
      return cached || fetch(req);
    })());
    return;
  }
  if (req.mode !== 'navigate' || !['/', SHELL].includes(url.pathname)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    let response;
    try {
      // Network-first without saving arbitrary navigation/API content.
      // The cached shell is a public snapshot acquired explicitly at installation.
      // A warm server wins. If Render is waking up, show the local catalogue
      // rather than blocking the app screen; deferred API/config calls may reconnect.
      let timer;
      try {
        response = await Promise.race([
          fetch(req).catch(() => null),
          new Promise(resolve => { timer=setTimeout(() => resolve(null), 3500); })
        ]);
      } finally { clearTimeout(timer); }
      if (response && response.ok) {
        const html = (response.headers.get('content-type') || '').includes('text/html');
        if (!html || (await response.clone().text()).includes('Velvet USA Trading | Wholesale Foodservice Supplies & Packaging')) return response;
        // Render's wake-up page can also reply 200. Prefer the verified cached shell.
      }
    } catch (_) {}
    return (await cache.match(SHELL)) || response ||
      new Response('Velvet is temporarily offline. Connect and reopen the app.', {
        status:503,headers:{'Content-Type':'text/plain; charset=utf-8','Cache-Control':'no-store'}
      });
  })());
});

// Activate only when a customer explicitly accepts the update outside an active order or admin form.
self.addEventListener('message', event => {
  if(event.data==='VELVET_ACTIVATE_UPDATE') event.waitUntil(self.skipWaiting());
});
