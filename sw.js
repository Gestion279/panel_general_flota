/* Service worker del Panel General.
   Solo se ocupa de la portada (index, íconos, manifest): la sirve desde
   la red y, si no hay conexión, muestra la última copia guardada.
   No toca nada de las aplicaciones: cada una tiene su propia carpeta y
   su propio service worker. Al publicar cambios en la portada, subí VERSION. */
const VERSION = "panel-general-v4";
const APPS = ["/gps-consumos/", "/viajes-paradas/", "/neumaticos/", "/polizas/", "/auditoria-km/", "/indicadores-gv/", "/simulador-costo-km/"];
const SHELL = [
  "/", "/index.html", "/manifest.webmanifest", "/icons/emblema.svg",
  "/icons/icon-192.png", "/icons/icon-512.png", "/icons/favicon.ico",
  "/icons/apps/auditoria-km.png", "/icons/apps/polizas.png", "/icons/apps/viajes-paradas.png",
  "/icons/apps/gps-consumos.png", "/icons/apps/neumaticos.png", "/icons/apps/indicadores-gv.png",
  "/icons/apps/simulador-costo-km.png"
];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(VERSION).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith("panel-general-") && k !== VERSION).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.origin !== location.origin) return;
  if (APPS.some((p) => url.pathname.startsWith(p) || url.pathname === p.slice(0, -1))) return;
  e.respondWith(
    fetch(e.request)
      .then((r) => {
        if (r.ok) { const copia = r.clone(); caches.open(VERSION).then((c) => c.put(e.request, copia)); }
        return r;
      })
      // Sin conexión: la copia guardada; la portada solo como respaldo de una página,
      // nunca en lugar de una imagen o del manifest.
      .catch(() => caches.match(e.request).then((r) => r || (e.request.mode === "navigate" ? caches.match("/") : Response.error())))
  );
});
