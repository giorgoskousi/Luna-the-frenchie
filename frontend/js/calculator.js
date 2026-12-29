import { onLangChange, t } from "/js/i18n.js";
import { api } from "/js/api.js";
import { userReady } from "/js/account.js";
import "/js/strings/calculator.js";

function format(value) {
  return value.toLocaleString(document.documentElement.lang === "el" ? "el-GR" : "en-GB");
}

/** Values for Luna's lines. A function, so numbers follow the language. */
function lineParams(dog, needs) {
  return () => ({
    name: dog.name,
    calories: format(needs.calories),
    grams: format(needs.food_grams),
    water: format(needs.water_ml),
  });
}

/** Sets up the food calculator. `say(key, params)` puts a line in Luna's bubble. */
export function initCalculator(say) {
  const button = document.querySelector('[data-topic="calculator"]');
  const panel = document.getElementById("calculator");
  const form = document.getElementById("calculator-form");
  const results = document.getElementById("calculator-results");
  const save = document.getElementById("calculator-save");
  const login = document.getElementById("calculator-login");
  const status = document.getElementById("calculator-status");
  const bubble = document.getElementById("bubble");

  let user = null;
  let shown = null; // the dog and needs on screen
  let latestRequest = 0;

  function setOpen(open) {
    panel.hidden = !open;
    button.setAttribute("aria-expanded", String(open));
  }

  function reply(key, params) {
    say(key, params);
    bubble.scrollIntoView({ block: "nearest" }); // on phones it is above the panel
  }

  function render() {
    results.hidden = !shown;
    if (!shown) return;
    const { calories, food_grams: grams, water_ml: water } = shown.needs;
    document.getElementById("calculator-calories").textContent = t("calc.kcal", { value: format(calories) });
    document.getElementById("calculator-food").textContent = t("calc.grams", { value: format(grams) });
    document.getElementById("calculator-water").textContent = t("calc.ml", { value: format(water) });
    save.hidden = !user;
    login.hidden = Boolean(user);
    status.textContent = shown.saved ? t("calc.saved") : "";
  }

  function readForm() {
    const { elements } = form;
    return {
      name: elements.name.value.trim(),
      weight: Number(elements.weight.value.trim().replace(",", ".")), // Greek decimals
      age: elements.age.value,
      activity: elements.activity.value,
    };
  }

  function fillForm(dog) {
    const { elements } = form;
    elements.name.value = dog.name;
    elements.weight.value = dog.weight;
    elements.age.value = dog.age;
    elements.activity.value = dog.activity;
  }

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const dog = readForm();
    if (!dog.name || !(dog.weight >= 0.5 && dog.weight <= 100)) {
      reply("luna.calc.invalid");
      return;
    }
    const request = ++latestRequest;
    try {
      const { name, ...body } = dog;
      const needs = await api("/api/calculator", { method: "POST", body });
      if (request !== latestRequest) return;
      shown = { dog, needs, saved: false };
      render();
      reply("luna.calc.result", lineParams(dog, needs));
    } catch (error) {
      if (request !== latestRequest) return;
      console.error(error);
      reply(error.status === 422 ? "luna.calc.invalid" : "luna.calc.error");
    }
  });

  // Results no longer match the form once it is edited.
  form.addEventListener("input", () => {
    latestRequest += 1;
    shown = null;
    render();
  });

  save.addEventListener("click", async () => {
    const saving = shown;
    save.disabled = true;
    try {
      await api("/api/calculator/profile", { method: "PUT", body: saving.dog });
      saving.saved = true;
      render();
      if (!panel.hidden) reply("luna.calc.saved", () => ({ name: saving.dog.name }));
    } catch (error) {
      console.error(error);
      if (error.status === 401) reply("luna.calc.loginAgain");
      else reply(error.status === 422 ? "luna.calc.invalid" : "luna.calc.error");
    } finally {
      save.disabled = false;
    }
  });

  // A logged-in visitor's saved dog is loaded on every visit. Luna mentions it only
  // when the calculator is opened.
  userReady.then(async (found) => {
    user = found;
    render();
    if (!user) return;
    try {
      const { dog } = await api("/api/calculator/profile");
      // Never overwrite something the visitor has started typing.
      if (!dog || form.elements.name.value || form.elements.weight.value) return;
      fillForm(dog);
      shown = { dog, needs: dog.needs, saved: true };
      render();
    } catch (error) {
      console.warn(error);
    }
  });

  onLangChange(render);

  return {
    open() {
      setOpen(true);
      if (shown) say("luna.calc.result", lineParams(shown.dog, shown.needs));
      else say("luna.calc.ask");
      panel.scrollIntoView({ block: "nearest" });
    },
    close() {
      latestRequest += 1; // an answer still on its way is ignored
      setOpen(false);
    },
  };
}
