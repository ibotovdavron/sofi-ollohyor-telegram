// Vaxshivor ilovasi: internet bo‘lmaganda ham sahifa ochilishi uchun.
const CACHE = "vaxshivor-v33";
const SHELL = ["./", "./index.html", "./manifest.webmanifest", "./privacy.html", "./terms.html", "./styles/app.css", "./styles/design-system.css", "./fonts/onest-latin-wght-normal.woff2", "./icons/icon-192.webp", "./icons/icon-512.webp", "./icons/sufi-ollohyor.png", "./icons/author.jpg", "./vendor/supabase-2.45.4.js", "./vendor/leaflet/leaflet.js", "./vendor/leaflet/leaflet.css"];

self.addEventListener("install", event => {
  event.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", event => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", event => {
  const req = event.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);

  // Baza va kirish so‘rovlari hech qachon keshlanmaydi.
  if (url.hostname.endsWith("supabase.co") || url.hostname.endsWith("google.com")) return;

  // Avval internetdan olamiz (yangi versiya darhol ko‘rinadi), bo‘lmasa keshdan.
  event.respondWith(
    fetch(req)
      .then(res => {
        if (res.status === 200 && url.origin === location.origin) {
          const copy = res.clone();
          caches.open(CACHE).then(c => c.put(req, copy));
        }
        return res;
      })
      .catch(() => caches.match(req, { ignoreSearch: req.mode === "navigate" })
        .then(hit => hit || (req.mode === "navigate" ? caches.match("./index.html") : Response.error())))
  );
});
