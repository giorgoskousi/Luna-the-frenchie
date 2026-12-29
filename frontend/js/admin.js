import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { formatDay, formatHour } from "/js/dates.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/admin.js";
import "/js/strings/booking.js";

const byId = (id) => document.getElementById(id);
const denied = byId("admin-denied");
const content = byId("admin-content");
const message = byId("admin-message");

let bookings = [];
let scores = [];
let spaceScores = [];
let froggerScores = [];
let failed = false;

function row(cells, onDelete, className = "") {
  const tr = document.createElement("tr");
  tr.className = className;
  for (const text of cells) {
    const td = document.createElement("td");
    td.textContent = text; // never innerHTML: names come from strangers
    tr.append(td);
  }
  const button = document.createElement("button");
  button.type = "button";
  button.className = "pixel-button";
  button.textContent = t("admin.delete");
  button.addEventListener("click", onDelete);
  const td = document.createElement("td");
  td.append(button);
  tr.append(td);
  return tr;
}

function render() {
  message.textContent = failed ? t("error.generic") : "";
  byId("bookings-empty").hidden = bookings.length > 0;
  byId("scores-empty").hidden = scores.length > 0;
  byId("admin-bookings").replaceChildren(
    ...bookings.map((b) =>
      row(
        [formatDay(b.day), formatHour(b.hour), t(`service.${b.service}`), b.username],
        () => remove("bookings", b.id),
        b.is_past ? "is-past" : "",
      ),
    ),
  );
  byId("admin-scores").replaceChildren(
    ...scores.map((s, index) => row([index + 1, s.name, s.score], () => remove("scores", s.id))),
  );
  byId("space-scores-empty").hidden = spaceScores.length > 0;
  byId("admin-space-scores").replaceChildren(
    ...spaceScores.map((s, index) => row([index + 1, s.name, s.score], () => remove("space-scores", s.id))),
  );
  byId("frogger-scores-empty").hidden = froggerScores.length > 0;
  byId("admin-frogger-scores").replaceChildren(
    ...froggerScores.map((s, index) => row([index + 1, s.name, s.score], () => remove("frogger-scores", s.id))),
  );
}

async function load() {
  [bookings, scores, spaceScores, froggerScores] = await Promise.all([
    api("/api/admin/bookings"),
    api("/api/scores"),
    api("/api/space-scores"),
    api("/api/frogger-scores"),
  ]);
  render();
}

async function remove(kind, id) {
  if (!confirm(t("admin.confirm"))) return;
  failed = false;
  try {
    await api(`/api/admin/${kind}/${id}`, { method: "DELETE" });
  } catch (error) {
    failed = error.status !== 404; // already gone is fine
  }
  await load().catch(() => (failed = true));
  render();
}

onLangChange(render);

userReady.then(async (user) => {
  denied.hidden = Boolean(user?.is_admin);
  content.hidden = !user?.is_admin;
  if (user?.is_admin) {
    await load().catch(() => {
      failed = true;
      render();
    });
  }
});
