// The live numbers at the top of the admin page.
import { userReady } from "/js/account.js";
import { api } from "/js/api.js";
import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/analytics.js";
import "/js/strings/reminders.js"; // category names

const REFRESH_MS = 10_000;

const byId = (id) => document.getElementById(id);
const status = byId("stats-status");

let stats = null;
let failed = false;

function card(name, value, detail = "") {
  byId(`stat-${name}`).textContent = value; // textContent: names come from strangers
  const note = byId(`stat-${name}-detail`);
  if (note) note.textContent = detail;
}

function render() {
  status.textContent = failed ? t("stats.error") : "";
  if (!stats) return;
  const { popular_category: popular, top_score: best } = stats;
  card("users", stats.users);
  card("reminders", stats.reminders);
  card("devices", stats.devices);
  card(
    "popular",
    popular ? t(`category.${popular.category}`) : "–",
    popular ? t("stats.count", { count: popular.reminders }) : "",
  );
  card("score", best ? best.score : "–", best ? t(`stats.${best.game}`, { name: best.name }) : "");
}

async function load() {
  try {
    stats = await api("/api/admin/stats");
    failed = false;
  } catch (error) {
    console.warn(error);
    failed = true;
  }
  render();
}

onLangChange(render);

userReady.then((user) => {
  if (!user?.is_admin) return;
  render();
  load();
  setInterval(() => {
    if (!document.hidden) load();
  }, REFRESH_MS);
  // A deletion on this page should show in the numbers at once, not at the next refresh.
  const tables = new MutationObserver(load);
  tables.observe(byId("admin-scores"), { childList: true });
});
