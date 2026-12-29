// When nothing happens on the home page for a while, Luna tells a fun fact.
import { FACT_COUNT } from "/js/strings/facts.js";

const IDLE_MS = 12_000;
const CHECK_MS = 500;
const STORAGE_KEY = "facts-left";

/** The facts not told yet, remembered across visits so none repeats before all are told. */
function loadLeft() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORAGE_KEY));
    return saved.filter((n) => Number.isInteger(n) && n >= 0 && n < FACT_COUNT);
  } catch {
    return []; // nothing saved yet, unreadable, or storage is blocked
  }
}

let left = loadLeft();
let last = null;

function nextFact() {
  if (!left.length) left = Array.from({ length: FACT_COUNT }, (_, i) => i);
  let pick = Math.floor(Math.random() * left.length);
  // A new round must not open with the fact that closed the previous one.
  if (left[pick] === last) pick = (pick + 1) % left.length;
  [last] = left.splice(pick, 1);
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(left));
  } catch {
    // The round then lasts only until the page is closed.
  }
  return last;
}

/** `say(key)` puts a line in Luna's bubble; `isTalking()` is true while she types one. */
export function initFacts(say, isTalking) {
  let quietSince = Date.now();
  const restart = () => {
    quietSince = Date.now();
  };

  // Capture phase, so nothing on the page can keep these from being seen.
  for (const type of ["pointerdown", "click", "keydown", "input"]) {
    document.addEventListener(type, restart, true);
  }

  // A panel or the game is open: the visitor is busy with it.
  const inUse = () =>
    document.querySelector('[data-topic][aria-expanded="true"], dialog[open]') !== null;

  setInterval(() => {
    // The countdown only runs while she is silent, the page free and on screen.
    if (inUse() || isTalking() || document.hidden) restart();
    else if (Date.now() - quietSince >= IDLE_MS) {
      say(`fact.${nextFact()}`);
      restart();
    }
  }, CHECK_MS);
}
