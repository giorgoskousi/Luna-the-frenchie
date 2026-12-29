import { onLangChange, t } from "/js/i18n.js";
import { api } from "/js/api.js";
import "/js/strings/weather.js";

const HOT = 32;
const COLD = 10;

function lineFor({ condition, temperature, is_day: isDay }) {
  if (condition !== "clear") return condition;
  if (temperature >= HOT) return "hot";
  if (!isDay) return "night";
  return temperature <= COLD ? "cold" : "sunny";
}

/** Sets up the city panel. `say(key, params)` puts a line in Luna's bubble. */
export function initWeather(say) {
  const button = document.querySelector('[data-topic="weather"]');
  const panel = document.getElementById("weather");
  const form = document.getElementById("weather-form");
  const input = document.getElementById("weather-city");

  let latestRequest = 0;
  // Stays true until the visitor types, so the default city follows the language.
  let isDefault = true;

  function setOpen(open) {
    panel.hidden = !open;
    button.setAttribute("aria-expanded", String(open));
  }

  function showDefault() {
    if (isDefault) input.value = t("weather.athens");
  }

  async function ask(city) {
    const request = ++latestRequest;
    if (city.trim().length < 2) {
      say("luna.weather.invalid");
      return;
    }
    say("luna.weather.loading");

    try {
      const weather = await api(`/api/weather?${new URLSearchParams({ city })}`);
      if (request !== latestRequest) return; // the visitor has moved on
      // A function, so a language change also translates the place names.
      say(`luna.weather.${lineFor(weather)}`, () => {
        const lang = document.documentElement.lang;
        return {
          city: weather.city[lang],
          country: weather.country[lang],
          temperature: Math.round(weather.temperature),
          sky: weather.description[lang].toLocaleLowerCase(lang),
        };
      });
    } catch (error) {
      if (request !== latestRequest) return;
      console.error(error);
      if (error.code === "city_not_found") say("luna.weather.notFound");
      else if (error.status === 422) say("luna.weather.invalid");
      else say("luna.weather.error");
    }
  }

  form.addEventListener("submit", (event) => {
    event.preventDefault();
    ask(input.value);
  });

  input.addEventListener("input", () => {
    isDefault = false;
  });

  panel.querySelectorAll("[data-city]").forEach((quick) => {
    quick.addEventListener("click", () => {
      input.value = quick.textContent;
      isDefault = false;
      ask(input.value);
    });
  });

  showDefault();
  onLangChange(showDefault);

  return {
    open() {
      latestRequest += 1;
      setOpen(true);
      say("luna.weather.ask");
      input.focus({ preventScroll: true });
      input.select();
      panel.scrollIntoView({ block: "nearest" });
    },
    close() {
      latestRequest += 1; // an answer still on its way is ignored
      setOpen(false);
    },
  };
}
