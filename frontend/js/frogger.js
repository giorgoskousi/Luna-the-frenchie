// Luna Frogger: over the road and the river to the bowl. game.js runs it in the shared dialog.
import { t } from "/js/i18n.js";
import { sprites, toCanvas } from "/js/sprites.js";
import "/js/strings/frogger.js";

// Distances are in canvas pixels (320 x 200) and times in seconds.
const WIDTH = 320;
const CELL = 20; // one hop, and the height of one lane
const START_ROW = 9; // rows count from the top, where the bowl is (row 0)
const START_X = 152;
const LUNA_WIDTH = 16;
const LIVES = 3;
const STEP_POINTS = 10;
const BOWL_POINTS = 100;
const SPEED_UP = 0.12; // added to the speed with every level
const TOP_SPEED = 2.2;
const RESPAWN_AFTER = 0.9;

// Speeds are pixels a second (negative goes left); `period` is the distance from one to the next.
const LOGS = [
  { row: 1, speed: 28, width: 68, period: 126 },
  { row: 2, speed: -36, width: 84, period: 148 },
  { row: 3, speed: 24, width: 64, period: 112 },
];
const TRAFFIC = [
  { row: 5, speed: -50, kind: "bike", period: 140 },
  { row: 6, speed: 38, kind: "red", period: 138 },
  { row: 7, speed: -32, kind: "yellow", period: 124 },
  { row: 8, speed: 44, kind: "bike", period: 156 },
];

const LUNA = [
  "..KK........KK..",
  ".KPPK......KPPK.",
  ".KPPDK....KDPPK.",
  ".KDPDKKKKKKDPDK.",
  ".KDDDDDDDDDDDDK.",
  "KDDWEDDDDDDWEDDK",
  "KDDEEDDDDDDEEDDK",
  "KDDDDMMKKMMDDDDK",
  "KDDDMMMMMMMMDDDK",
  ".KDDMMKTTKMMDDK.",
  "..KDDDKTTKDDDK..",
  "..KDDDWWWWDDDK..",
  ".KDKDDWWWWDDKDK.",
  ".KDKDDDWWDDDKDK.",
  ".KKKKDDKKDDKKKK.",
  "....KKK..KKK....",
];
// Vehicles face right. "c" is replaced by the body colour.
const CAR = [
  "........KKKKKKKKKK..............",
  ".......KcWWWKcWWWcK.............",
  "......KcWWWWKcWWWWcK............",
  ".....KcWWWWWKcWWWWWcK...........",
  ".KKKKKKKKKKKKKKKKKKKKKKKKKKKKK..",
  "KccccccccccccccccccccccccccccYK.",
  "KRcccccccccKKcccccccccccccccccYK",
  "KccccccccccccccccccccccccccccccK",
  "KcccKKKKKcccccccccccccKKKKKccccK",
  ".KKKKDDDKKKKKKKKKKKKKKKDDDKKKKK.",
  "....KDMDK.............KDMDK.....",
  ".....KKK...............KKK......",
];
const BIKE = [
  "........KKK.......",
  ".......KPPPK......",
  ".......KPPPK......",
  "........KKK..KK...",
  "......KOOOK.KK....",
  ".....KOOOOOOK.....",
  "......KOOKKK......",
  "...KKKKDDKKRKKKK..",
  "..K.RRRRRRRRR..K..",
  ".KKKK.KR.KR..KKKK.",
  "K.K..K.RR...K..K.K",
  "K.KK.K......K.KK.K",
  "K....K......K....K",
  ".KKKK........KKKK.",
];

const paint = (rows, color) => toCanvas(rows.map((row) => row.replaceAll("c", color)));
export const luna = toCanvas(LUNA);
const vehicles = { red: paint(CAR, "R"), yellow: paint(CAR, "Y"), bike: toCanvas(BIKE) };
for (const lane of TRAFFIC) lane.width = vehicles[lane.kind].width;

let world;

function newBowl(previous) {
  const places = [40, 96, 150, 204, 260].filter((x) => x !== previous);
  return places[Math.floor(Math.random() * places.length)];
}

function toStart() {
  world.x = START_X;
  world.row = START_ROW;
}

function reset() {
  world = {
    x: START_X,
    row: START_ROW,
    bestRow: START_ROW, // only new ground scores, so going back and forth earns nothing
    score: 0,
    lives: LIVES,
    level: 1,
    shift: 0, // how far the lanes have moved, in pixels of speed 1
    bowl: newBowl(),
    hop: 0, // seconds left of the little jump
    hurt: 0, // seconds left before she returns to the start
    splash: false,
    popup: null,
  };
}

/** The left edge of everything in a lane, `shift` pixels-per-speed into the game. */
function positions(lane) {
  const count = Math.ceil((WIDTH + lane.width) / lane.period);
  const span = count * lane.period;
  return Array.from({ length: count }, (_, i) => {
    const moved = i * lane.period + world.shift * lane.speed;
    return (((moved % span) + span) % span) - lane.width;
  });
}

const pace = () => Math.min(TOP_SPEED, 1 + (world.level - 1) * SPEED_UP);

function hurt(splash) {
  world.lives -= 1;
  world.hurt = RESPAWN_AFTER;
  world.splash = splash;
}

/** Advances the world by one step. Returns false when the game is over. */
function step(dt) {
  world.shift += pace() * dt;
  world.hop = Math.max(0, world.hop - dt);
  if (world.popup && (world.popup.age += dt) > 0.9) world.popup = null;

  if (world.hurt > 0) {
    world.hurt -= dt;
    if (world.hurt > 0) return true;
    if (world.lives === 0) return false;
    toStart();
    return true;
  }

  const middle = world.x + LUNA_WIDTH / 2;
  const river = LOGS.find((lane) => lane.row === world.row);
  if (river) {
    const onLog = positions(river).some((x) => middle >= x - 3 && middle <= x + river.width + 3);
    if (!onLog) hurt(true);
    else {
      world.x += river.speed * pace() * dt;
      if (middle < 0 || middle > WIDTH) hurt(true); // carried off the screen
    }
  }

  const road = TRAFFIC.find((lane) => lane.row === world.row);
  if (road && positions(road).some((x) => world.x + 13 > x + 2 && world.x + 3 < x + road.width - 2)) {
    hurt(false);
  }

  if (world.row === 0 && Math.abs(middle - (world.bowl + 10)) < 16) {
    world.score += BOWL_POINTS;
    world.popup = { x: world.bowl + 10, y: 26, age: 0 };
    world.level += 1;
    world.bowl = newBowl(world.bowl);
    world.bestRow = START_ROW;
    toStart();
  }
  return true;
}

function move(dx, dy) {
  if (world.hurt > 0) return;
  const row = Math.max(0, Math.min(START_ROW, world.row + dy));
  const x = Math.max(0, Math.min(WIDTH - LUNA_WIDTH, world.x + dx * CELL));
  if (row === world.row && x === world.x) return;
  world.row = row;
  world.x = x;
  world.hop = 0.12;
  if (row < world.bestRow) {
    world.score += STEP_POINTS;
    world.bestRow = row;
  }
}

const MOVES = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] };

function draw(context) {
  const rect = (color, x, y, width, height) => {
    context.fillStyle = color;
    context.fillRect(Math.round(x), y, width, height);
  };

  // Ground: the bank with the bowl, the river, the middle bank, the road and the park at home.
  rect("#93cf74", 0, 0, WIDTH, CELL);
  rect("#3f9fd4", 0, CELL, WIDTH, CELL * 3);
  rect("#6cb35c", 0, CELL * 4, WIDTH, CELL);
  rect("#4a4d5e", 0, CELL * 5, WIDTH, CELL * 4);
  rect("#6cb35c", 0, CELL * 9, WIDTH, CELL);
  for (let x = 0; x < WIDTH; x += 32) {
    for (const row of [6, 7, 8]) rect("#e9e1d6", x + 6, CELL * row - 1, 14, 2);
    for (const row of [1, 2, 3]) rect("#8ecfe3", (x + world.shift * 8 + row * 11) % WIDTH, CELL * row + 4, 8, 2);
    rect("#93cf74", x + 4, CELL * 4 + 4, 6, 3);
    rect("#93cf74", x + 18, CELL * 9 + 12, 6, 3);
  }

  // The bowl, full of bones.
  const bowl = world.bowl;
  context.drawImage(sprites.bone, bowl - 1, 3);
  context.drawImage(sprites.bone, bowl + 7, 5);
  rect("#15100f", bowl - 2, 10, 24, 9);
  rect("#ff7a59", bowl - 1, 11, 22, 4);
  rect("#f4633f", bowl + 1, 15, 18, 3);
  rect("#ffffff", bowl + 7, 13, 6, 2);

  for (const lane of LOGS) {
    const y = lane.row * CELL + 3;
    for (const x of positions(lane)) {
      rect("#15100f", x, y, lane.width, 14);
      rect("#a87c4f", x + 1, y + 1, lane.width - 2, 12);
      rect("#6b4a2b", x + 8, y + 4, lane.width - 24, 1);
      rect("#6b4a2b", x + 14, y + 9, lane.width - 26, 1);
      rect("#e0b483", x + lane.width - 7, y + 2, 5, 10); // the cut end
    }
  }

  for (const lane of TRAFFIC) {
    const image = vehicles[lane.kind];
    const y = lane.row * CELL + Math.floor((CELL - image.height) / 2);
    for (const x of positions(lane)) {
      context.save();
      context.translate(Math.round(x), y);
      if (lane.speed < 0) {
        context.translate(image.width, 0);
        context.scale(-1, 1); // facing the way it drives
      }
      context.drawImage(image, 0, 0);
      context.restore();
    }
  }

  const x = Math.round(world.x);
  const y = world.row * CELL + 2 - (world.hop > 0 ? 3 : 0);
  if (world.hurt <= 0) context.drawImage(luna, x, y);
  else {
    const color = world.splash ? "#c9ebf3" : "#ffd54a"; // a splash, or stars
    for (const [dx, dy] of [[0, 0], [12, 0], [6, 6], [0, 12], [12, 12]]) rect(color, x + dx, y + dy, 4, 4);
  }

  // Hearts for the lives, and the level.
  for (let life = 0; life < world.lives; life += 1) {
    const left = 6 + life * 11;
    rect("#ff5ea8", left, 186, 3, 2);
    rect("#ff5ea8", left + 4, 186, 3, 2);
    rect("#ff5ea8", left, 188, 7, 3);
    rect("#ff5ea8", left + 1, 191, 5, 1);
    rect("#ff5ea8", left + 2, 192, 3, 1);
    rect("#ff5ea8", left + 3, 193, 1, 1);
  }
  const write = (text, color, textX, textY, align) => {
    context.font = '8px "Press Start 2P", monospace';
    context.textAlign = align;
    context.lineWidth = 3;
    context.lineJoin = "round";
    context.strokeStyle = "#15100f";
    context.strokeText(text, textX, textY);
    context.fillStyle = color;
    context.fillText(text, textX, textY);
  };
  write(t("frogger.level", { level: world.level }), "#ffffff", WIDTH - 6, 194, "right");
  if (world.popup) {
    const { x: popupX, y: popupY, age } = world.popup;
    write(`+${BOWL_POINTS}!`, "#ffd54a", popupX, Math.round(popupY + age * 14), "center");
  }
}

reset();

export const frogger = {
  title: "frogger.title",
  canvasLabel: "frogger.canvas",
  hint: "frogger.hint",
  intro: "frogger.intro",
  closed: "frogger.closed",
  board: "/api/frogger-scores",
  controls: "frogger",
  reset,
  step,
  draw,
  points: () => world.score,
  /** Returns true for a key the game uses. One hop for each press. */
  keyDown(code, repeat) {
    if (!Object.hasOwn(MOVES, code)) return false;
    if (!repeat) move(...MOVES[code]);
    return true;
  },
  keyUp() {},
  pointerDown() {},
  pointerMove() {},
  pointerUp() {},
};
