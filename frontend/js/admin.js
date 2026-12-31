import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/admin.js";

const byId = (id) => document.getElementById(id);
const denied = byId("admin-denied");
const content = byId("admin-content");
const message = byId("admin-message");

let scores = [];
let spaceScores = [];
let froggerScores = [];
let catchScores = [];
let memoryScores = [];
let failed = false;

function row(cells, onDelete) {
  const tr = document.createElement("tr");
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
  byId("scores-empty").hidden = scores.length > 0;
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
  byId("catch-scores-empty").hidden = catchScores.length > 0;
  byId("admin-catch-scores").replaceChildren(
    ...catchScores.map((s, index) => row([index + 1, s.name, s.score], () => remove("catch-scores", s.id))),
  );
  byId("memory-scores-empty").hidden = memoryScores.length > 0;
  byId("admin-memory-scores").replaceChildren(
    ...memoryScores.map((s, index) => row([index + 1, s.name, s.score], () => remove("memory-scores", s.id))),
  );
}

async function load() {
  [scores, spaceScores, froggerScores, catchScores, memoryScores] = await Promise.all([
    api("/api/scores"),
    api("/api/space-scores"),
    api("/api/frogger-scores"),
    api("/api/catch-scores"),
    api("/api/memory-scores"),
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
