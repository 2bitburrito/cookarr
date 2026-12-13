// Minimal service worker: required by Chrome/Android for PWA installability.
// No offline caching yet; just a pass-through fetch handler.
self.addEventListener('install', () => self.skipWaiting())
self.addEventListener('activate', () => self.clients.claim())
self.addEventListener('fetch', (event) => {
  event.respondWith(fetch(event.request))
})
