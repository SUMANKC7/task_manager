const scope = new URL(self.registration.scope);
const cachePrefix = `taskroom:${encodeURIComponent(scope.href)}:`;
const cacheName = `${cachePrefix}{{VERSION}}`;
const appShell = new URL("index.html", scope).href;
const assets = {{ASSETS}}.map((path) => new URL(path, scope).href);

self.addEventListener("install", (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    await cache.addAll(assets.map((url) => new Request(url, { cache: "reload" })));
  })());
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names
      .filter((name) => name.startsWith(cachePrefix) && name !== cacheName)
      .map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== "GET" || !url.href.startsWith(scope.href)) return;

  const shellNavigation = request.mode === "navigate" &&
    (url.pathname === scope.pathname || url.pathname === new URL(appShell).pathname);
  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    return await cache.match(shellNavigation ? appShell : request) ?? fetch(request);
  })());
});
