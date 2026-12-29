// On-screen buttons for the games, shown only on touch screens (see touch-controls.css).
// Each button holds down a key of the game, so the games need no special touch code.
import { t } from "/js/i18n.js";
import "/js/strings/touch-controls.js";

const BUTTONS = [
  { code: "ArrowUp", group: "move", name: "up", icon: "▲" },
  { code: "ArrowDown", group: "move", name: "down", icon: "▼" },
  { code: "ArrowLeft", group: "move", name: "left", icon: "◀" },
  { code: "ArrowRight", group: "move", name: "right", icon: "▶" },
  { code: "Space", group: "action", name: "fire", icon: "●" },
  { code: "Space", group: "action", name: "jump", icon: "▲" },
];

function translated(element, attribute, key) {
  element.setAttribute(attribute, key);
  if (attribute === "data-i18n") element.textContent = t(key);
  else element.setAttribute("aria-label", t(key));
}

function makeButton({ code, group, name, icon }, press, release) {
  const button = document.createElement("button");
  button.type = "button";
  button.className = `touch-button is-${name}`;

  const symbol = document.createElement("span");
  symbol.className = "touch-icon";
  symbol.setAttribute("aria-hidden", "true");
  symbol.textContent = icon;
  button.append(symbol);

  if (group === "move") {
    translated(button, "data-i18n-aria-label", `touch.${name}`);
  } else {
    const label = document.createElement("span");
    translated(label, "data-i18n", `touch.${name}`);
    button.append(label);
  }

  let finger = null; // the pointer holding this button, so other fingers don't let go of it
  button.addEventListener("pointerdown", (event) => {
    event.preventDefault();
    if (finger !== null) return;
    finger = event.pointerId;
    button.setPointerCapture(finger);
    button.classList.add("is-held");
    press(code);
  });
  const letGo = (event) => {
    if (event.pointerId !== finger) return;
    finger = null;
    button.classList.remove("is-held");
    release(code);
  };
  button.addEventListener("pointerup", letGo);
  button.addEventListener("pointercancel", letGo);
  button.addEventListener("lostpointercapture", letGo);
  button.addEventListener("contextmenu", (event) => event.preventDefault()); // long press
  return button;
}

/** Adds the buttons after `stage`. Returns a function that shows those of "runner", "space" or "frogger". */
export function initTouchControls(stage, { press, release }) {
  const controls = document.createElement("div");
  controls.className = "touch-controls";

  for (const group of ["move", "action"]) {
    const box = document.createElement("div");
    box.className = `touch-${group}`;
    box.setAttribute("role", "group");
    translated(box, "data-i18n-aria-label", "touch.label");
    box.append(
      ...BUTTONS.filter((button) => button.group === group).map((button) => makeButton(button, press, release)),
    );
    controls.append(box);
  }
  stage.after(controls);

  return (game) => {
    controls.dataset.game = game;
  };
}
