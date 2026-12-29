// "Tell me about the site": a tour in four short cards inside Luna's bubble.
import "/js/strings/tour.js";

const STEPS = 4;

/** `say(key)` puts a line in Luna's bubble. Returns the same open/close pair as the panels. */
export function initTour(say) {
  const button = document.querySelector('[data-topic="about"]');
  const next = document.getElementById("tour-next");
  let step = 0;

  // While there are cards left, the button counts as open, which also holds back the fun facts.
  function show(number) {
    step = number;
    const more = step > 0 && step < STEPS;
    next.parentElement.hidden = !more;
    button.setAttribute("aria-expanded", String(more));
    if (step > 0) say(`luna.tour.${step}`);
  }

  next.addEventListener("click", (event) => {
    event.stopPropagation(); // a click on the bubble would skip the typing of the new card
    show(step + 1);
    if (step === STEPS) button.focus({ preventScroll: true }); // the Next button is gone
  });

  return {
    open: () => show(1),
    close: () => show(0),
  };
}
