// Lets the site be installed and open without a connection.
// Network first, so edits show up right away; the saved copy is used only when offline.
const CACHE = "luna-v1"; // change the number to throw away the saved files

const FILES = [
  "/",
  "/login.html",
  "/bookings.html",
  "/privacy.html",
  "/manifest.json",
  ...[
    "theme", "style", "game", "lang", "account", "pages", "booking", "service-icons", "date-field",
    "email", "weather", "chat", "calculator", "breathing", "tour", "pet", "space-theme",
    "touch-controls", "frogger", "game-picker", "responsive", "footer", "game-fullscreen",
  ].map((name) => `/css/${name}.css`),
  ...[
    "theme-init", "theme", "pwa", "i18n", "api", "account", "main", "weather", "chat", "facts",
    "tour", "pet", "calculator", "game", "leaderboard", "sprites", "treats", "space-invaders",
    "touch-controls", "frogger", "game-picker", "login", "bookings", "service-icons", "date-field", "dates",
    "email-confirmation", "footer", "privacy",
  ].map((name) => `/js/${name}.js`),
  ...[
    "theme", "account", "home", "weather", "chat", "facts", "tour", "pet", "calculator", "game",
    "space-invaders", "touch-controls", "frogger", "game-picker", "booking", "email", "privacy",
  ].map((name) => `/js/strings/${name}.js`),
  "/assets/fonts/PressStart2P-Regular.ttf",
  "/assets/images/favicon.png",
  "/assets/images/dog-closed.webp",
  "/assets/images/dog-open.webp",
  "/assets/images/space-dog-closed.png",
  "/assets/images/space-dog-open.png",
];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(FILES)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((key) => key !== CACHE).map((key) => caches.delete(key))))
      .then(() => self.clients.claim()),
  );
});

async function networkFirst(request) {
  const cache = await caches.open(CACHE);
  const isPage = request.mode === "navigate";
  try {
    const response = await fetch(request);
    // The admin page is private to one user, so it is never saved.
    if (response.ok && !new URL(request.url).pathname.startsWith("/admin")) {
      await cache.put(request, response.clone()).catch(() => {});
    }
    return response;
  } catch (error) {
    // Pages ignore "?next=..."; an unknown page falls back to the home page.
    const saved =
      (await cache.match(request, { ignoreSearch: isPage })) || (isPage && (await cache.match("/")));
    if (saved) return saved;
    throw error;
  }
}

self.addEventListener("fetch", (event) => {
  const { request } = event;
  const url = new URL(request.url);
  // The API is never touched: accounts, bookings and scores must always be live.
  if (request.method !== "GET" || url.origin !== location.origin || url.pathname.startsWith("/api/")) return;
  event.respondWith(networkFirst(request));
});
