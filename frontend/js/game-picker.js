// "Games": the three games as cards, in either theme.
import { luna } from "/js/frogger.js";
import { ship } from "/js/space-invaders.js";
import { sprites } from "/js/sprites.js";
import "/js/strings/frogger.js";
import "/js/strings/game.js";
import "/js/strings/game-picker.js";
import "/js/strings/space-invaders.js";

const dialog = document.getElementById("game-picker");
let pick = () => {};

// Each card shows Luna as she looks in that game.
for (const [name, sprite] of [["run", sprites.lunaStride], ["frogger", luna], ["space", ship]]) {
  const canvas = dialog.querySelector(`[data-game-choice="${name}"] canvas`);
  canvas.width = sprite.width;
  canvas.height = sprite.height;
  canvas.getContext("2d").drawImage(sprite, 0, 0);
}

dialog.addEventListener("click", (event) => {
  const card = event.target.closest("[data-game-choice]");
  if (!card && !event.target.closest(".picker-close")) return;
  dialog.close();
  if (card) pick(card.dataset.gameChoice);
});

/** `onPick(name)` gets "run", "frogger" or "space". */
export function openPicker(onPick) {
  pick = onPick;
  dialog.showModal();
}
