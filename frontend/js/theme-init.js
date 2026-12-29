// Runs before the page is drawn, so the Retro colours never flash in the Space theme.
try {
  if (localStorage.getItem("theme") === "space") document.documentElement.dataset.theme = "space";
} catch {
  // Storage can be blocked by the browser; the site then starts as Retro.
}
