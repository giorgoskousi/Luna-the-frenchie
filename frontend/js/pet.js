// Clicking Luna: a happy wiggle and a playful line.
import { PET_LINES } from "/js/strings/pet.js";

/** `say(key)` puts a line in Luna's bubble; `onPet` runs first, to clear what was there. */
export function initPet(say, onPet) {
  const mascot = document.getElementById("mascot");
  let last = -1;

  document.getElementById("mascot-pet").addEventListener("click", () => {
    // Any line but the one just said.
    let pick = Math.floor(Math.random() * (PET_LINES - (last < 0 ? 0 : 1)));
    if (last >= 0 && pick >= last) pick += 1;
    last = pick;

    // Removing and re-adding the class restarts the wiggle on quick clicks.
    mascot.classList.remove("is-happy");
    void mascot.offsetWidth;
    mascot.classList.add("is-happy");

    onPet();
    say(`luna.pet.${pick}`);
  });

  mascot.addEventListener("animationend", (event) => {
    if (event.animationName === "happy") mascot.classList.remove("is-happy");
  });
}
