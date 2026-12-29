import { onLangChange, t } from "/js/i18n.js";
import "/js/strings/game.js";

const REFRESH_MS = 5000;
const TOP_SIZE = 10;

const list = document.getElementById("board-list");
const status = document.getElementById("board-status");
const record = document.getElementById("game-record");

let url = "/api/scores"; // each game has its own board
let scores = null; // null until the first successful load
let ownId = null;
let refreshTimer;
let latestRequest = 0;
let statusKey = "board.loading";

function setStatus(key) {
  statusKey = key;
  status.textContent = key ? t(key) : "";
}

setStatus(statusKey);
onLangChange(() => setStatus(statusKey));

function render() {
  list.replaceChildren(
    ...scores.map((entry, index) => {
      const row = document.createElement("li");
      row.classList.toggle("is-own", entry.id === ownId);
      // textContent, never innerHTML: names come from strangers.
      for (const [className, text] of [
        ["rank", index + 1],
        ["name", entry.name],
        ["points", entry.score],
      ]) {
        const cell = document.createElement("span");
        cell.className = className;
        cell.textContent = text;
        row.append(cell);
      }
      return row;
    }),
  );
  setStatus(scores.length ? "" : "board.empty");
  record.textContent = scores[0]?.score ?? 0;
}

export function setBoard(next) {
  if (next === url) return;
  url = next;
  scores = null;
  ownId = null;
  latestRequest += 1; // answers about the other board are ignored
  list.replaceChildren();
  record.textContent = 0;
  setStatus("board.loading");
}

export async function refresh() {
  const request = ++latestRequest;
  try {
    const response = await fetch(url, { cache: "no-store" });
    if (!response.ok) throw new Error(`GET ${url}: ${response.status}`);
    const fresh = await response.json();
    if (request !== latestRequest) return; // a newer answer is on its way or already shown
    scores = fresh;
    render();
  } catch (error) {
    console.warn(error);
    if (request === latestRequest) setStatus("board.error");
  }
}

export function startLive() {
  stopLive();
  refresh();
  refreshTimer = setInterval(() => {
    if (!document.hidden) refresh();
  }, REFRESH_MS);
}

export function stopLive() {
  clearInterval(refreshTimer);
}

export function qualifies(score) {
  if (score <= 0) return false;
  // If the board never loaded, let the player try: the server has the final say.
  return scores === null || scores.length < TOP_SIZE || score > scores[TOP_SIZE - 1].score;
}

/** Returns {rank, name}, or null if others filled the top 10. Logged-in players send no name. */
export async function save(name, score) {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ name, score }),
  });
  if (!response.ok) {
    const code = (await response.json().catch(() => null))?.detail;
    if (code === "not_top_10") {
      refresh();
      return null;
    }
    throw Object.assign(new Error(`POST ${url}: ${response.status}`), { status: response.status, code });
  }

  const saved = await response.json();
  latestRequest += 1; // ignore any older refresh still in flight
  ownId = saved.id;
  scores = saved.scores;
  render();
  return { rank: saved.rank, name: saved.scores.find((entry) => entry.id === saved.id).name };
}
