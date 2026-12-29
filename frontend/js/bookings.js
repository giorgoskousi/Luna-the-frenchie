import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { formatDay, formatHour, isoDay } from "/js/dates.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/booking.js";
import { readEmail, showConfirmation } from "/js/email-confirmation.js";

const byId = (id) => document.getElementById(id);
const guestPanel = byId("booking-guest");
const memberPanel = byId("booking-member");
const form = byId("booking-form");
const dayInput = byId("day");
const dayLabel = byId("day-label");
const slotList = byId("slots");
const confirmButton = byId("book");
const message = byId("booking-message");
const mine = byId("my-bookings");
const mineEmpty = byId("my-empty");
const minePanel = byId("booking-mine");
const dayStep = byId("step-day");
const timeStep = byId("step-time");

let slots = [];
let selectedHour = null;
let bookings = [];
let messageKey = "";
let latestSlotRequest = 0;

const service = () => new FormData(form).get("service");

/** Unhides a step (CSS animates it in) and brings it into view the first time. */
function reveal(step) {
  if (!step.hidden) return;
  step.hidden = false;
  const calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  step.scrollIntoView({ behavior: calm ? "auto" : "smooth", block: "nearest" });
}

function say(key) {
  messageKey = key;
  message.textContent = key ? t(key) : "";
}

function errorKey(error) {
  const known = ["past", "sunday", "too_far", "slot_taken", "already_past", "login_required"];
  if (error.status === 422 && !error.code) return "email.invalid"; // the server refused the address
  return known.includes(error.code) ? `booking.${error.code}` : "error.generic";
}

function renderSlots() {
  dayLabel.textContent = dayInput.value ? formatDay(dayInput.value) : "";
  slotList.replaceChildren(
    ...slots.map(({ hour, status }) => {
      const button = document.createElement("button");
      button.type = "button";
      button.className = "slot";
      button.disabled = status !== "free";
      button.setAttribute("aria-pressed", String(hour === selectedHour));
      button.textContent = formatHour(hour);
      if (status !== "free") {
        const note = document.createElement("small");
        note.textContent = t(`slot.${status}`);
        button.append(note);
      }
      button.addEventListener("click", () => {
        selectedHour = hour;
        say("");
        renderSlots();
      });
      return button;
    }),
  );
  confirmButton.disabled = selectedHour === null;
}

async function loadSlots() {
  const request = ++latestSlotRequest;
  slots = [];
  selectedHour = null;
  renderSlots();
  if (!service() || !dayInput.value) {
    timeStep.hidden = true;
    return;
  }
  try {
    const fresh = await api(`/api/bookings/slots?service=${service()}&day=${dayInput.value}`);
    if (request !== latestSlotRequest) return; // the choice changed in the meantime
    slots = fresh;
    renderSlots();
    reveal(timeStep);
  } catch (error) {
    if (request !== latestSlotRequest) return;
    timeStep.hidden = true; // e.g. a Sunday: nothing to choose from
    say(errorKey(error));
  }
}

function renderMine() {
  mineEmpty.hidden = bookings.length > 0;
  mine.replaceChildren(
    ...bookings.map((booking) => {
      const row = document.createElement("li");
      row.classList.toggle("is-past", booking.is_past);
      const text = document.createElement("span");
      text.textContent = `${t(`service.${booking.service}`)} · ${formatDay(booking.day)} · ${formatHour(booking.hour)}`;
      row.append(text);
      if (!booking.is_past) {
        const cancel = document.createElement("button");
        cancel.type = "button";
        cancel.className = "pixel-button";
        cancel.textContent = t("booking.cancel");
        cancel.addEventListener("click", () => cancelBooking(booking));
        row.append(cancel);
      }
      return row;
    }),
  );
}

async function loadMine() {
  bookings = await api("/api/bookings");
  renderMine();
}

async function cancelBooking(booking) {
  if (!confirm(t("booking.confirmCancel"))) return;
  try {
    await api(`/api/bookings/${booking.id}`, { method: "DELETE" });
    say("booking.cancelled");
  } catch (error) {
    say(errorKey(error));
  }
  await Promise.all([loadMine(), loadSlots()]);
}

form.addEventListener("change", () => {
  say("");
  reveal(dayStep);
  loadSlots();
});

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (selectedHour === null) return;
  const email = readEmail();
  if (!email) {
    say("email.invalid");
    return;
  }
  confirmButton.disabled = true;
  let result = "booking.done";
  try {
    const booking = await api("/api/bookings", {
      method: "POST",
      body: {
        service: service(),
        day: dayInput.value,
        hour: selectedHour,
        email,
        lang: document.documentElement.lang,
      },
    });
    showConfirmation(booking.email_id, email); // not awaited: the list updates meanwhile
  } catch (error) {
    result = errorKey(error);
  }
  await Promise.all([loadMine(), loadSlots()]);
  say(result);
});

onLangChange(() => {
  say(messageKey);
  renderSlots();
  renderMine();
});

userReady.then(async (user) => {
  guestPanel.hidden = Boolean(user);
  memberPanel.hidden = !user;
  minePanel.hidden = !user;
  if (!user) return;

  const last = new Date();
  last.setDate(last.getDate() + 90);
  dayInput.min = isoDay(new Date());
  dayInput.max = isoDay(last);
  await loadMine().catch((error) => say(errorKey(error)));
});
