// Language switching. Each feature registers its own texts as { key: [Greek, English] }.
const LANGS = ["el", "en"];
const STORAGE_KEY = "lang";

const strings = {};
const listeners = [];
let lang = readSaved();

function readSaved() {
  try {
    const saved = localStorage.getItem(STORAGE_KEY);
    return LANGS.includes(saved) ? saved : "el";
  } catch {
    return "el"; // storage can be blocked by the browser
  }
}

export function t(key, params = {}) {
  const pair = strings[key];
  if (!pair) {
    console.warn(`Missing text: ${key}`);
    return key;
  }
  return pair[LANGS.indexOf(lang)].replace(/\{(\w+)\}/g, (_, name) => params[name]);
}

/** Fills the static texts in the HTML. Keys not registered yet are left alone. */
function apply() {
  document.documentElement.lang = lang;
  for (const [attribute, target] of [
    ["data-i18n", null],
    ["data-i18n-aria-label", "aria-label"],
    ["data-i18n-content", "content"],
  ]) {
    for (const element of document.querySelectorAll(`[${attribute}]`)) {
      const key = element.getAttribute(attribute);
      if (!strings[key]) continue;
      if (target) element.setAttribute(target, t(key));
      else element.textContent = t(key);
    }
  }
  for (const button of document.querySelectorAll("[data-lang]")) {
    button.setAttribute("aria-pressed", String(button.dataset.lang === lang));
  }
}

export function addStrings(entries) {
  Object.assign(strings, entries);
  apply();
}

/** For texts set from JavaScript: the callback redraws them after a language change. */
export function onLangChange(callback) {
  listeners.push(callback);
}

function setLang(next) {
  if (!LANGS.includes(next) || next === lang) return;
  lang = next;
  try {
    localStorage.setItem(STORAGE_KEY, lang);
  } catch {
    // The choice then lasts only until the page is closed.
  }
  apply();
  listeners.forEach((callback) => callback());
}

document.addEventListener("click", (event) => {
  const button = event.target.closest("[data-lang]");
  if (button) setLang(button.dataset.lang);
});

// Keep other open tabs in step.
window.addEventListener("storage", (event) => {
  if (event.key === STORAGE_KEY) setLang(event.newValue);
});
