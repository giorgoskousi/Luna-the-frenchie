// The Retro / Space switch next to GR/EN, and Luna's space helmet.
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/theme.js";

const STORAGE_KEY = "theme";
const root = document.documentElement;
const isSpace = () => root.dataset.theme === "space";

const button = document.createElement("button");
button.type = "button";
button.className = "theme-switch";
document.querySelector(".topbar .lang-switch").before(button);

// Only on the home page. The same two <img> stay in place, so the talking animation goes on.
const frames = [
  [document.querySelector(".mascot-closed"), "/assets/images/space-dog-closed.png"],
  [document.querySelector(".mascot-open"), "/assets/images/space-dog-open.png"],
]
  .filter(([image]) => image)
  .map(([image, space]) => ({ image, space, retro: image.getAttribute("src") }));

function render() {
  const next = isSpace() ? "retro" : "space";
  button.textContent = t(`theme.${next}`);
  button.setAttribute("aria-label", t(`theme.to.${next}`));
  for (const { image, space, retro } of frames) {
    const source = isSpace() ? space : retro;
    if (image.getAttribute("src") !== source) image.src = source;
  }
}

function setTheme(theme) {
  if (theme === "space") root.dataset.theme = "space";
  else delete root.dataset.theme;
  render();
}

button.addEventListener("click", () => {
  const theme = isSpace() ? "retro" : "space";
  try {
    localStorage.setItem(STORAGE_KEY, theme);
  } catch {
    // The choice then lasts only until the page is closed.
  }
  setTheme(theme);
});

// Keep other open tabs in step.
window.addEventListener("storage", (event) => {
  if (event.key === STORAGE_KEY) setTheme(event.newValue);
});
onLangChange(render);
render();
