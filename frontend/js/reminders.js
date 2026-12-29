// The calendar page: the form, the list of reminders, and how they are delivered.
import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { formatDay, formatHour, isoDay } from "/js/dates.js";
import { onLangChange, t } from "/js/i18n.js";
import { disable, enable, isEnabled, needsInstall, pushSupported } from "/js/push.js";
import "/js/strings/reminders.js";

const ICONS = { birthday: "🎂", doctor: "🩺", personal: "⭐", pet: "🐾" };

const byId = (id) => document.getElementById(id);
const form = byId("reminder-form");
const fields = form.elements;
const list = byId("reminder-list");
const pushButton = byId("push-button");
const mailForm = byId("mail-form");
const mailInput = byId("mail-input");

let user = null;
let reminders = [];
let publicKey = null;
let pushOn = false;
let yearlyTouched = false;
// Text keys rather than texts, so they can be redrawn in the other language.
const messages = { "reminder-message": "", "push-message": "", "mail-message": "", "confirm-message": "" };

function show(id, key) {
  messages[id] = key;
  byId(id).textContent = key ? t(key) : "";
}

function errorKey(error) {
  if (["past", "bad_date", "too_many"].includes(error.code)) return `calendar.${error.code}`;
  return "error.generic";
}

/* ---------- The list ---------- */

function element(tag, className, text) {
  const node = document.createElement(tag);
  node.className = className;
  if (text !== undefined) node.textContent = text; // never innerHTML: the users write these
  return node;
}

function card(reminder) {
  const row = element("li", "reminder");
  row.classList.toggle("is-past", reminder.is_past);
  row.classList.toggle("is-today", reminder.is_today);

  const icon = element("span", "reminder-icon", reminder.builtin ? "🎂" : ICONS[reminder.category]);
  icon.setAttribute("aria-hidden", "true");

  const body = element("div", "reminder-body");
  body.append(element("strong", "reminder-title", reminder.builtin ? t("calendar.lunaBirthday") : reminder.title));
  const when = [
    reminder.is_today ? t("calendar.today") : formatDay(reminder.next_day),
    formatHour(reminder.hour),
    reminder.builtin ? t("category.pet") : t(`category.${reminder.category}`),
    ...(reminder.yearly ? [t("calendar.everyYear")] : []),
  ];
  body.append(element("span", "reminder-when", when.join(" · ")));
  if (reminder.note) body.append(element("p", "reminder-note", reminder.note));

  const actions = element("div", "reminder-actions");
  const phone = element("a", "pixel-button", t("calendar.phone"));
  phone.href = `/api/reminders/${reminder.id}/ics?lang=${document.documentElement.lang}`;
  actions.append(phone);
  if (!reminder.builtin) {
    const remove = element("button", "pixel-button", t("calendar.delete"));
    remove.type = "button";
    remove.addEventListener("click", () => removeReminder(reminder));
    actions.append(remove);
  }
  body.append(actions);
  row.append(icon, body);
  return row;
}

const render = () => list.replaceChildren(...reminders.map(card));

async function load() {
  reminders = await api("/api/reminders");
  render();
}

async function removeReminder(reminder) {
  if (!confirm(t("calendar.confirmDelete"))) return;
  try {
    await api(`/api/reminders/${reminder.id}`, { method: "DELETE" });
    show("reminder-message", "calendar.deleted");
  } catch (error) {
    show("reminder-message", errorKey(error));
  }
  await load();
}

/* ---------- The form ---------- */

// Only a date that repeats may lie in the past.
function limitDates() {
  if (fields.yearly.checked) fields.day.removeAttribute("min");
  else fields.day.min = isoDay(new Date());
}

form.addEventListener("change", (event) => {
  if (event.target === fields.yearly) yearlyTouched = true;
  // A birthday comes round every year, unless the user says otherwise.
  if (event.target.name === "category" && !yearlyTouched) fields.yearly.checked = fields.category.value === "birthday";
  limitDates();
});

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  const title = fields.title.value.trim();
  if (!title) return show("reminder-message", "calendar.titleMissing"), fields.title.focus();
  if (!fields.day.value) return show("reminder-message", "calendar.dayMissing"), fields.day.focus();

  const submit = byId("reminder-save");
  submit.disabled = true;
  try {
    await api("/api/reminders", {
      method: "POST",
      body: {
        title,
        category: fields.category.value,
        day: fields.day.value,
        hour: Number(fields.hour.value),
        note: fields.note.value,
        yearly: fields.yearly.checked,
      },
    });
    form.reset();
    fields.day.dispatchEvent(new Event("change", { bubbles: true })); // redraws the shown date
    yearlyTouched = false;
    show("reminder-message", "calendar.saved");
    await load();
  } catch (error) {
    show("reminder-message", errorKey(error));
  }
  submit.disabled = false;
});

/* ---------- Notifications ---------- */

function renderPush() {
  let reason = "";
  if (needsInstall()) reason = "push.install";
  else if (!pushSupported()) reason = "push.unsupported";
  else if (!publicKey) reason = "push.unavailable";
  else if (Notification.permission === "denied") reason = "push.denied";
  pushButton.hidden = Boolean(reason);
  pushButton.textContent = t(pushOn ? "push.disable" : "push.enable");
  if (reason) show("push-message", reason);
  else if (pushOn) show("push-message", "push.on");
  else if (messages["push-message"] !== "push.failed") show("push-message", "");
}

pushButton.addEventListener("click", async () => {
  pushButton.disabled = true;
  show("push-message", "");
  try {
    if (pushOn) {
      await disable();
      pushOn = false;
    } else {
      pushOn = await enable(publicKey, user.username);
    }
  } catch (error) {
    console.error(error);
    show("push-message", "push.failed");
  }
  pushButton.disabled = false;
  renderPush();
});

function mailState(settings) {
  if (!settings.available) return "mail.unavailable";
  if (!settings.email) return "";
  return settings.confirmed ? "mail.confirmed" : "mail.pending";
}

mailForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  mailInput.value = mailInput.value.trim();
  if (mailInput.value && !mailInput.checkValidity()) return show("mail-message", "mail.invalid");
  try {
    const settings = await api("/api/reminders/email", {
      method: "PUT",
      body: { email: mailInput.value, lang: document.documentElement.lang },
    });
    show("mail-message", settings.email ? mailState(settings) : "mail.removed");
  } catch (error) {
    if (error.code === "rate_limited") show("mail-message", "mail.rate_limited");
    else show("mail-message", error.status === 422 ? "mail.invalid" : "error.generic");
  }
});

/* ---------- The link of the confirmation email ---------- */

const token = new URLSearchParams(location.search).get("confirm");
if (token) {
  byId("confirm-panel").hidden = false;
  byId("confirm-button").addEventListener("click", async (event) => {
    event.target.hidden = true;
    try {
      await api("/api/reminders/email/confirm", { method: "POST", body: { token } });
      show("confirm-message", "mail.confirmed");
      if (user) show("mail-message", "mail.confirmed");
    } catch (error) {
      show("confirm-message", error.code === "bad_token" ? "mail.bad_token" : "error.generic");
    }
  });
}

/* ---------- Start ---------- */

onLangChange(() => {
  for (const [id, key] of Object.entries(messages)) show(id, key);
  render();
  if (!user) return;
  renderPush();
  if (pushOn) isEnabled(user.username).catch(console.warn); // the server learns the new language
});

for (let hour = 0; hour < 24; hour += 1) {
  fields.hour.add(new Option(formatHour(hour), hour, hour === 10, hour === 10));
}
limitDates();

userReady.then(async (found) => {
  user = found;
  byId("calendar-guest").hidden = Boolean(user);
  for (const id of ["calendar-member", "calendar-list", "calendar-notify"]) byId(id).hidden = !user;
  if (!user) return;

  try {
    const [settings, push] = await Promise.all([api("/api/reminders/email"), api("/api/reminders/push-key"), load()]);
    mailInput.value = settings.email;
    show("mail-message", mailState(settings));
    publicKey = push.key;
    pushOn = await isEnabled(user.username).catch(() => false);
    renderPush();
  } catch (error) {
    show("reminder-message", errorKey(error));
  }
});
