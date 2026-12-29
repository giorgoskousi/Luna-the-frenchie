import { onLangChange, t } from "/js/i18n.js";
import { userReady } from "/js/account.js";
import "/js/strings/home.js";
import { initWeather } from "/js/weather.js";
import { initChat } from "/js/chat.js";
import { initFacts } from "/js/facts.js";
import { initTour } from "/js/tour.js";
import { initPet } from "/js/pet.js";
import { initCalculator } from "/js/calculator.js";
import { openingLine } from "/js/today.js";

const LETTER_MS = 45;
const MOUTH_MS = 150;

const mascot = document.getElementById("mascot");
const bubble = document.getElementById("bubble");
const typed = document.getElementById("typed");
const pending = document.getElementById("pending");
const announcement = document.getElementById("announcement");
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

let currentKey = "";
let currentText = "";
let currentParams;
let letterTimer;
let mouthTimer;

function show(count) {
  typed.textContent = currentText.slice(0, count);
  pending.textContent = currentText.slice(count);
}

function finish() {
  clearInterval(letterTimer);
  clearInterval(mouthTimer);
  mascot.classList.remove("is-open");
  show(currentText.length);
}

// `params` is a function, so the values can be translated again after a language change.
function say(key, params) {
  // Stop any line still being typed, so two never overlap.
  clearInterval(letterTimer);
  clearInterval(mouthTimer);

  currentKey = key;
  currentParams = params;
  currentText = t(key, params?.());
  announcement.textContent = currentText;

  if (reducedMotion.matches) {
    finish();
    return;
  }

  let count = 0;
  show(count);
  mascot.classList.add("is-open");

  mouthTimer = setInterval(() => mascot.classList.toggle("is-open"), MOUTH_MS);
  letterTimer = setInterval(() => {
    count += 1;
    show(count);
    if (count >= currentText.length) finish();
  }, LETTER_MS);
}

// Choices that stay open: the tour in the bubble, and the panels under the buttons.
const panels = {
  about: initTour(say),
  weather: initWeather(say),
  calculator: initCalculator(say),
  chat: initChat(say),
};

// The games' code is only downloaded when someone wants to play.
async function playGame() {
  try {
    const [{ openPicker }, { openGame }] = await Promise.all([
      import("/js/game-picker.js"),
      import("/js/game.js"),
    ]);
    finish();
    openPicker((name) => openGame(name, { onClose: (line) => say(line) }));
  } catch (error) {
    console.error(error);
    say("luna.gameError");
  }
}

document.querySelectorAll("[data-topic]").forEach((button) => {
  button.addEventListener("click", () => {
    const { topic } = button.dataset;
    Object.entries(panels).forEach(([name, panel]) => {
      if (name !== topic) panel.close();
    });
    if (panels[topic]) panels[topic].open();
    else if (topic === "game") playGame();
    else if (topic === "calendar") location.assign("/calendar.html");
  });
});

// A pet interrupts the tour; open panels stay as they are.
initPet(say, () => panels.about.close());

// Text still waiting to be typed means she is in the middle of a line.
initFacts(say, () => pending.textContent !== "");

// Skip the typing effect.
bubble.addEventListener("click", finish);
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape") finish();
});

// A language change shows the current line translated at once, without retyping it.
onLangChange(() => {
  currentText = t(currentKey, currentParams?.());
  announcement.textContent = currentText;
  finish();
});

// Waits to know who is visiting, so only one greeting is typed.
userReady.then(async (user) => {
  const today = await openingLine(user);
  if (currentKey) return; // the visitor has already chosen something
  // Today's reminders and Luna's birthday come before any greeting.
  if (today) say(...today);
  else if (user) say("luna.welcomeBack", () => ({ name: user.username }));
  else say("luna.welcome");
});
