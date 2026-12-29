// Registers the service worker, and keeps the status bar in the colour of the theme.
const root = document.documentElement;
const meta = document.querySelector('meta[name="theme-color"]');

function paint() {
  const name = root.dataset.theme === "space" ? "--cream" : "--sky"; // --cream is dark in Space
  const color = getComputedStyle(root).getPropertyValue(name).trim();
  if (color) meta.content = color;
}

new MutationObserver(paint).observe(root, { attributeFilter: ["data-theme"] });
paint();

// Browsers allow service workers only over HTTPS and on localhost.
if ("serviceWorker" in navigator) {
  navigator.serviceWorker.register("/service-worker.js").catch((error) => console.warn(error));
}
