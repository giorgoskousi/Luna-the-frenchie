import { currentUser } from "/js/account.js";
import { frogger } from "/js/frogger.js";
import { onLangChange, t } from "/js/i18n.js";
import { qualifies, refresh, save, setBoard, startLive, stopLive } from "/js/leaderboard.js";
import { spaceInvaders } from "/js/space-invaders.js";
import { sprites } from "/js/sprites.js";
import { addAirTreat, addGroundTreats, drawPopups, drawTreats, newTreats, stepTreats } from "/js/treats.js";
import "/js/strings/game.js";
import { initTouchControls } from "/js/touch-controls.js";

// Distances are in canvas pixels (320 x 200) and times in seconds.
const STEP = 1 / 120;
const GROUND = 160;
const LUNA_X = 34;
const GRAVITY = 950;
const JUMP_SPEED = 310;
const SHORT_JUMP_SPEED = 130; // letting go early cuts the jump down to this
const JUMP_MEMORY = 0.12; // a press just before landing still counts
const START_SPEED = 115;
const MAX_SPEED = 270;
const ACCELERATION = 2.6;
const POINTS_PER_PIXEL = 0.1;
const AIR_TIME = (2 * JUMP_SPEED) / GRAVITY;
const OBSTACLES = ["cone", "hydrant", "hedge"];
const RESTART_DELAY_MS = 500; // so a late jump press doesn't hit a button

const byId = (id) => document.getElementById(id);
const dialog = byId("game");
const stage = byId("stage");
const canvas = byId("game-canvas");
const context = canvas.getContext("2d");
const scoreLabel = byId("game-score");
const panel = byId("game-panel");
const message = byId("game-message");
const startButton = byId("game-start");
const nameForm = byId("name-form");
const nameInput = byId("player-name");
const nameError = byId("name-error");
const saveButton = byId("name-save");

let world = newWorld();
let run = 0; // counts games, so a late answer about an old one is ignored
let running = false;
let frameRequest;
let lastTime;
let unspentTime;
let notifyClose = () => {};
let player = null; // the logged-in user when the last game ended
// Text keys rather than texts, so they can be redrawn in the other language.
let shown = { message: "game.intro", params: {}, button: "game.start", error: "" };

/** Half a jump's length, plus a little: nothing on the ground this close to an obstacle. */
function clearance(speed) {
  return (speed * AIR_TIME) / 2 + 8;
}

function newWorld() {
  const treats = newTreats();
  // Something to collect before the first obstacle arrives.
  addGroundTreats(treats, 80, canvas.width + 210, clearance(START_SPEED), GROUND);
  return {
    treats,
    speed: START_SPEED,
    distance: 0,
    height: 0, // Luna's feet above the ground
    velocity: 0,
    jumpPressedFor: Infinity, // seconds since the last unused jump press
    obstacles: [],
    nextObstacleIn: 200,
  };
}

const runPoints = () =>
  Math.floor(world.distance * POINTS_PER_PIXEL) + world.treats.points;

/* ---------- Simulation ---------- */

function spawnObstacle() {
  const sprite = sprites[OBSTACLES[Math.floor(Math.random() * OBSTACLES.length)]];
  const x = canvas.width + 10;
  world.obstacles.push({ x, y: GROUND - sprite.height, sprite });

  // Always leave room to land and react, however fast it gets.
  const fairGap = sprite.width + world.speed * (AIR_TIME + 0.3);
  world.nextObstacleIn = fairGap + Math.random() * world.speed * 0.9;

  addAirTreat(world.treats, x, sprite.width, GROUND);
  // The next obstacle will appear exactly this far behind the new one.
  addGroundTreats(world.treats, x + sprite.width, x + world.nextObstacleIn, clearance(world.speed), GROUND);
}

/** The hitbox is smaller than the drawing, so near misses go the player's way. */
function touchesLuna(item, margin) {
  const feet = GROUND - world.height;
  return (
    item.x + margin < LUNA_X + 22 &&
    item.x + item.sprite.width - margin > LUNA_X + 4 &&
    item.y + margin < feet - 1 &&
    item.y + item.sprite.height > feet - 16
  );
}

/** Advances the world by one step. Returns false when Luna hits something. */
function step() {
  world.speed = Math.min(MAX_SPEED, world.speed + ACCELERATION * STEP);
  const moved = world.speed * STEP;
  world.distance += moved;

  world.jumpPressedFor += STEP;
  if (world.height === 0 && world.jumpPressedFor < JUMP_MEMORY) {
    world.velocity = JUMP_SPEED;
    world.jumpPressedFor = Infinity;
  }
  world.velocity -= GRAVITY * STEP;
  world.height += world.velocity * STEP;
  if (world.height <= 0) {
    world.height = 0;
    world.velocity = 0;
  }

  world.nextObstacleIn -= moved;
  if (world.nextObstacleIn <= 0) spawnObstacle();

  for (const item of world.obstacles) item.x -= moved;
  world.obstacles = world.obstacles.filter((item) => item.x > -40);
  const head = { x: LUNA_X + 20, y: GROUND - world.height - 24 };
  stepTreats(world.treats, moved, STEP, (item) => touchesLuna(item, 0), head);

  return !world.obstacles.some((item) => touchesLuna(item, 2));
}

/* ---------- Drawing ---------- */

function rect(color, x, y, width, height) {
  context.fillStyle = color;
  context.fillRect(Math.round(x), y, width, height);
}

function drawRunner() {
  rect("#8ecfe3", 0, 0, canvas.width, canvas.height);

  for (const [start, y, depth] of [[40, 28, 0.12], [190, 50, 0.18], [300, 20, 0.12]]) {
    const span = canvas.width + 80;
    const x = ((((start - world.distance * depth) % span) + span) % span) - 60;
    rect("#c9ebf3", x + 8, y, 32, 6);
    rect("#c9ebf3", x, y + 6, 48, 6);
  }

  rect("#6cb35c", 0, GROUND - 2, canvas.width, canvas.height);
  rect("#93cf74", 0, GROUND - 2, canvas.width, 4);
  const offset = world.distance % 20;
  for (let x = -offset; x < canvas.width; x += 20) {
    rect("#93cf74", x, GROUND - 4, 12, 2);
    rect("#5a9f4c", x + 5, GROUND + 14, 6, 2);
    rect("#5a9f4c", x + 14, GROUND + 28, 4, 2);
  }

  for (const item of world.obstacles) {
    context.drawImage(item.sprite, Math.round(item.x), Math.round(item.y));
  }
  drawTreats(context, world.treats);

  const midStride = world.height > 0 || Math.floor(world.distance / 14) % 2 === 0;
  const luna = midStride ? sprites.lunaStride : sprites.lunaGather;
  context.drawImage(luna, LUNA_X, Math.round(GROUND - world.height - luna.height));
  drawPopups(context, world.treats);
}

/* ---------- The games ---------- */

const runner = {
  title: "game.title",
  canvasLabel: "game.canvas",
  hint: "game.hint",
  intro: "game.intro",
  closed: "luna.game",
  board: "/api/scores",
  controls: "runner",
  reset() {
    world = newWorld();
  },
  step,
  draw: drawRunner,
  points: runPoints,
  keyDown(code, repeat) {
    if (code !== "Space" && code !== "ArrowUp") return false;
    if (!repeat) world.jumpPressedFor = 0;
    return true;
  },
  keyUp(code) {
    if (code === "Space" || code === "ArrowUp") this.pointerUp();
  },
  pointerDown() {
    world.jumpPressedFor = 0;
  },
  pointerMove() {},
  pointerUp() {
    world.velocity = Math.min(world.velocity, SHORT_JUMP_SPEED);
  },
};

const GAMES = { run: runner, frogger, space: spaceInvaders };
let game = runner;

function draw() {
  game.draw(context);
  scoreLabel.textContent = game.points();
}

/** Puts the chosen game's texts in the dialog. data-i18n keeps them translated. */
function choose(next) {
  game = next;
  for (const [element, key] of [
    [byId("game-title"), game.title],
    [byId("board-game"), game.title],
    [byId("game-hint"), game.hint],
  ]) {
    element.dataset.i18n = key;
    element.textContent = t(key);
  }
  canvas.dataset.i18nAriaLabel = game.canvasLabel;
  canvas.setAttribute("aria-label", t(game.canvasLabel));
  setBoard(game.board);
  showControls(game.controls);
}

/* ---------- Game flow ---------- */

function frame(time) {
  // Capped, so coming back from another tab doesn't fast-forward the game.
  unspentTime += Math.min((time - lastTime) / 1000, 0.1);
  lastTime = time;

  while (unspentTime >= STEP) {
    unspentTime -= STEP;
    if (!game.step(STEP)) {
      draw();
      gameOver();
      return;
    }
  }
  draw();
  frameRequest = requestAnimationFrame(frame);
}

function start() {
  run += 1;
  game.reset();
  running = true;
  panel.hidden = true;
  // While playing, a full-screen dialog must not scroll (game-fullscreen.css).
  dialog.classList.add("is-playing");
  dialog.scrollTop = 0;
  stage.focus({ preventScroll: true });
  lastTime = performance.now();
  unspentTime = 0;
  frameRequest = requestAnimationFrame(frame);
}

function stop() {
  running = false;
  dialog.classList.remove("is-playing");
  cancelAnimationFrame(frameRequest);
}

function renderPanelText() {
  message.textContent = t(shown.message, shown.params);
  startButton.textContent = t(shown.button);
  nameError.textContent = shown.error ? t(shown.error) : "";
}

function setError(key) {
  shown.error = key;
  renderPanelText();
}

function showPanel(key, { params = {}, askName = false, button = "game.retry" } = {}) {
  shown = { message: key, params, button, error: "" };
  renderPanelText();
  nameForm.hidden = !askName;
  startButton.hidden = askName;
  panel.hidden = false;
}

async function gameOver() {
  stop();
  const ended = run;
  const pause = new Promise((resolve) => setTimeout(resolve, RESTART_DELAY_MS));
  const [, , user] = await Promise.all([refresh(), pause, currentUser()]);
  if (!dialog.open || run !== ended) return; // closed in the meantime

  const score = game.points();
  if (qualifies(score)) {
    showPanel("game.top", { params: { score }, askName: true });
    setPlayer(user);
    if (user) {
      nameForm.requestSubmit(); // saved under the username, nothing to type
    } else {
      nameInput.focus();
      nameInput.select();
    }
  } else {
    showPanel("game.lost", { params: { score } });
    startButton.focus();
  }
}

/** Logged-in players get no name field; the button then only retries a failed save. */
function setPlayer(user) {
  player = user;
  nameInput.hidden = Boolean(user);
  nameForm.querySelector("label").hidden = Boolean(user);
}

function nameProblem(name) {
  const length = [...name].length;
  if (length < 3 || length > 12) return "name.length";
  if (!/^[\p{L}\p{N}_ .-]+$/u.test(name) || !/[\p{L}\p{N}]/u.test(name)) {
    return "name.chars";
  }
  return "";
}

async function submitName(event) {
  event.preventDefault();
  if (saveButton.disabled) return;

  const name = nameInput.value.normalize("NFC").trim().replace(/\s+/g, " ");
  const problem = player ? "" : nameProblem(name);
  setError(problem);
  if (problem) {
    nameInput.focus();
    return;
  }

  const ended = run;
  saveButton.disabled = true;
  try {
    const saved = await save(player ? null : name, game.points());
    if (run !== ended) return;
    if (saved === null) showPanel("save.taken");
    else showPanel("save.ok", { params: saved });
    startButton.focus();
  } catch (error) {
    console.error(error);
    if (error.code === "name_required") setPlayer(null); // the session ran out
    if (error.code === "name_registered") setError("name.registered");
    else setError(error.status === 422 ? "name.rejected" : "name.failed");
  } finally {
    saveButton.disabled = false;
  }
}

/* ---------- Controls ---------- */

dialog.addEventListener("keydown", (event) => {
  if (running && game.keyDown(event.code, event.repeat)) event.preventDefault();
});
dialog.addEventListener("keyup", (event) => {
  if (running) game.keyUp(event.code);
});

/** A pointer position in canvas pixels, whatever size the canvas is shown at. */
function canvasX(event) {
  const bounds = canvas.getBoundingClientRect();
  return ((event.clientX - bounds.left) * canvas.width) / bounds.width;
}

const showControls = initTouchControls(stage, {
  press: (code) => running && game.keyDown(code, false),
  release: (code) => running && game.keyUp(code),
});

// Only the finger on the canvas: lifting one from a touch button must not stop a drag.
let canvasPointer = null;
function endDrag(event) {
  if (event.pointerId !== canvasPointer) return;
  canvasPointer = null;
  if (running) game.pointerUp();
}

canvas.addEventListener("pointerdown", (event) => {
  if (!running) return;
  canvasPointer = event.pointerId;
  game.pointerDown(canvasX(event));
});
canvas.addEventListener("pointermove", (event) => running && game.pointerMove(canvasX(event)));
window.addEventListener("pointerup", endDrag);
window.addEventListener("pointercancel", endDrag);

startButton.addEventListener("click", start);
nameForm.addEventListener("submit", submitName);
byId("name-skip").addEventListener("click", () => {
  showPanel("game.again");
  startButton.focus();
});
byId("game-close").addEventListener("click", () => dialog.close());

// Also runs when the dialog is closed with Escape.
dialog.addEventListener("close", () => {
  stop();
  stopLive();
  notifyClose(game.closed);
});

onLangChange(renderPanelText);

export function openGame(name, { onClose }) {
  notifyClose = onClose;
  run += 1;
  choose(GAMES[name]);
  game.reset();
  draw();
  showPanel(game.intro, { button: "game.start" });
  dialog.showModal();
  startButton.focus();
  startLive();
}
