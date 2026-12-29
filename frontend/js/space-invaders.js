// Space Invaders with Space Luna. game.js runs it in the same dialog as "Run, Luna!".
import "/js/strings/space-invaders.js";

// Distances are in canvas pixels (320 x 200) and times in seconds.
const WIDTH = 320;
const HEIGHT = 200;
const SHIP_Y = 176;
const SHIP_SPEED = 150;
const SHOT_SPEED = 260;
const SHOT_PAUSE = 0.38;
const BOMB_SPEED = 85;
const COLUMNS = 8;
const ROWS = 4;
const SPACING_X = 26;
const SPACING_Y = 18;
const ROW_POINTS = [30, 20, 10, 10];
const BONE_POINTS = 100;
const BONE_EVERY = 14;
const LIVES = 3;
const SAFE_AFTER_HIT = 1.6;

const COLORS = {
  K: "#15100f", D: "#453c38", P: "#e0948b", B: "#a87c4f", W: "#ffffff", E: "#5a2c17",
  C: "#7de9ff", S: "#aab4c8", G: "#63f58b", V: "#c084fc", O: "#ff8a5b", Y: "#ffd54a",
};

// Luna in her helmet, sitting in a little saucer.
const SHIP = [
  "......CCCCCCCCC......",
  "....CC.........CC....",
  "...C..KK.....KK..C...",
  "...C.KPPK...KPPK.C...",
  "..C..KPBDKKKDDPK..C..",
  "..C..KDDDDDDDDDK..C..",
  "..C..KDWEDDDWEDK..C..",
  "..C..KDEEDDDEEDK..C..",
  "...C.KDDDKKKDDDK.C...",
  "....C.KDDWWWDDK.C....",
  "...SSSSSSSSSSSSSSS...",
  ".SSSCCSSCCSCCSSCCSSS.",
  "SSSSSSSSSSSSSSSSSSSSS",
  "...SSSSSSSSSSSSSSS...",
];
const ALIENS = [
  ["....VVVV....", "..VVVVVVVV..", ".VVKKVVKKVV.", ".VVVVVVVVVV.", "..V.VVVV.V..", ".V..V..V..V."],
  ["..G......G..", "...GGGGGG...", ".GGKGGGGKGG.", "GGGGGGGGGGGG", "G.GGGGGGGG.G", "...GG..GG..."],
  ["...OOOOOO...", ".OOOOOOOOOO.", "OOKKOOOOKKOO", "OOOOOOOOOOOO", "..OO.OO.OO..", ".OO......OO."],
];
const BONE = [
  ".YY........YY.", "YYYY......YYYY", "YYYYYYYYYYYYYY", ".YYYYYYYYYYYY.",
  "YYYYYYYYYYYYYY", "YYYY......YYYY", ".YY........YY.",
];

function toSprite(rows) {
  const sprite = document.createElement("canvas");
  sprite.width = rows[0].length;
  sprite.height = rows.length;
  const context = sprite.getContext("2d");
  rows.forEach((row, y) => {
    [...row].forEach((key, x) => {
      if (key === ".") return;
      context.fillStyle = COLORS[key];
      context.fillRect(x, y, 1, 1);
    });
  });
  return sprite;
}

export const ship = toSprite(SHIP);
const aliens = ALIENS.map(toSprite);
const bone = toSprite(BONE);
const stars = Array.from({ length: 60 }, (_, i) => ({
  x: (i * 83) % WIDTH,
  y: (i * 47) % HEIGHT,
  speed: 4 + (i % 3) * 6,
}));

let world;
const held = new Set();

function newWave(wave) {
  const top = 22 + Math.min(wave - 1, 4) * 8; // later waves start lower
  const fleet = [];
  for (let row = 0; row < ROWS; row += 1) {
    for (let column = 0; column < COLUMNS; column += 1) {
      fleet.push({
        x: 30 + column * SPACING_X,
        y: top + row * SPACING_Y,
        sprite: aliens[Math.min(row, aliens.length - 1)],
        points: ROW_POINTS[row],
      });
    }
  }
  return fleet;
}

function reset() {
  held.clear();
  world = {
    time: 0,
    wave: 1,
    score: 0,
    lives: LIVES,
    x: (WIDTH - ship.width) / 2,
    target: null, // where the finger or mouse wants the ship
    cooldown: 0,
    safeUntil: 0,
    direction: 1,
    fleet: newWave(1),
    shots: [],
    bombs: [],
    bombIn: 1.5,
    bone: null,
    boneIn: BONE_EVERY,
  };
}

const overlaps = (a, b) =>
  a.x < b.x + b.width && a.x + a.width > b.x && a.y < b.y + b.height && a.y + a.height > b.y;
const box = (item) => ({ x: item.x, y: item.y, width: item.sprite.width, height: item.sprite.height });

function moveShip(dt) {
  let move = 0;
  if (held.has("ArrowLeft") || held.has("KeyA")) move -= 1;
  if (held.has("ArrowRight") || held.has("KeyD")) move += 1;
  if (move) world.target = null;
  else if (world.target !== null) {
    const distance = world.target - ship.width / 2 - world.x;
    move = Math.abs(distance) < 2 ? 0 : Math.sign(distance);
  }
  world.x = Math.max(2, Math.min(WIDTH - ship.width - 2, world.x + move * SHIP_SPEED * dt));
}

function moveFleet(dt) {
  // Faster with every wave, and as fewer aliens are left.
  const missing = 1 - world.fleet.length / (COLUMNS * ROWS);
  const speed = 10 + world.wave * 3 + missing * 45;
  const move = world.direction * speed * dt;
  const atEdge = world.fleet.some((a) => a.x + move < 4 || a.x + a.sprite.width + move > WIDTH - 4);
  if (atEdge) world.direction *= -1;
  for (const alien of world.fleet) {
    if (atEdge) alien.y += 7;
    else alien.x += move;
  }
}

function dropBomb() {
  // Only the lowest alien of a column has a clear view.
  const front = new Map();
  for (const alien of world.fleet) {
    const column = Math.round(alien.x / SPACING_X);
    if (!front.has(column) || front.get(column).y < alien.y) front.set(column, alien);
  }
  const shooters = [...front.values()];
  const from = shooters[Math.floor(Math.random() * shooters.length)];
  world.bombs.push({ x: from.x + from.sprite.width / 2 - 1, y: from.y + from.sprite.height });
  const pause = Math.max(0.45, 1.5 - world.wave * 0.15);
  world.bombIn = pause * (0.6 + Math.random() * 0.8);
}

/** Advances the world by one step. Returns false when the game is over. */
function step(dt) {
  world.time += dt;
  moveShip(dt);

  world.cooldown -= dt;
  if ((held.has("Space") || held.has("ArrowUp") || held.has("Pointer")) && world.cooldown <= 0) {
    world.shots.push({ x: world.x + ship.width / 2 - 1, y: SHIP_Y - 4 });
    world.cooldown = SHOT_PAUSE;
  }

  moveFleet(dt);
  world.bombIn -= dt;
  if (world.bombIn <= 0) dropBomb();

  world.boneIn -= dt;
  if (world.boneIn <= 0) {
    world.bone = { x: -bone.width, y: 8, sprite: bone };
    world.boneIn = BONE_EVERY;
  }
  if (world.bone) {
    world.bone.x += 55 * dt;
    if (world.bone.x > WIDTH) world.bone = null;
  }

  world.shots = world.shots.filter((shot) => {
    shot.y -= SHOT_SPEED * dt;
    const flying = { x: shot.x, y: shot.y, width: 2, height: 6 };
    if (world.bone && overlaps(flying, box(world.bone))) {
      world.score += BONE_POINTS;
      world.bone = null;
      return false;
    }
    const hit = world.fleet.findIndex((alien) => overlaps(flying, box(alien)));
    if (hit >= 0) {
      world.score += world.fleet[hit].points;
      world.fleet.splice(hit, 1);
      return false;
    }
    return shot.y > -6;
  });

  // Smaller than the drawing, so near misses go the player's way.
  const body = { x: world.x + 4, y: SHIP_Y + 3, width: ship.width - 8, height: ship.height - 5 };
  world.bombs = world.bombs.filter((bomb) => {
    bomb.y += BOMB_SPEED * dt;
    if (world.time >= world.safeUntil && overlaps({ x: bomb.x, y: bomb.y, width: 2, height: 5 }, body)) {
      world.lives -= 1;
      world.safeUntil = world.time + SAFE_AFTER_HIT;
      return false;
    }
    return bomb.y < HEIGHT;
  });

  if (world.fleet.length === 0) {
    world.wave += 1;
    world.fleet = newWave(world.wave);
    world.direction = 1;
    world.shots = [];
    world.bombs = [];
  }
  const landed = world.fleet.some((alien) => alien.y + alien.sprite.height >= SHIP_Y);
  return world.lives > 0 && !landed;
}

function draw(context) {
  const rect = (color, x, y, width, height) => {
    context.fillStyle = color;
    context.fillRect(Math.round(x), Math.round(y), width, height);
  };
  rect("#0b0b23", 0, 0, WIDTH, HEIGHT);
  for (const star of stars) {
    rect(star.speed > 10 ? "#ffffff" : "#8b8fc7", star.x, (star.y + world.time * star.speed) % HEIGHT, 1, 1);
  }
  for (const item of [...world.fleet, ...(world.bone ? [world.bone] : [])]) {
    context.drawImage(item.sprite, Math.round(item.x), Math.round(item.y));
  }
  for (const shot of world.shots) rect("#7de9ff", shot.x, shot.y, 2, 6);
  for (const bomb of world.bombs) rect("#ff5ea8", bomb.x, bomb.y, 2, 5);

  // Blinks while she cannot be hit again.
  if (world.time >= world.safeUntil || Math.floor(world.time * 10) % 2 === 0) {
    context.drawImage(ship, Math.round(world.x), SHIP_Y);
  }
  for (let life = 0; life < world.lives; life += 1) rect("#ff5ea8", 6 + life * 8, HEIGHT - 8, 5, 5);
}

const CONTROLS = ["ArrowLeft", "ArrowRight", "ArrowUp", "Space", "KeyA", "KeyD"];
window.addEventListener("blur", () => held.clear()); // a key released elsewhere is not heard

reset();

export const spaceInvaders = {
  title: "space.title",
  canvasLabel: "space.canvas",
  hint: "space.hint",
  intro: "space.intro",
  closed: "space.closed",
  board: "/api/space-scores",
  controls: "space",
  reset,
  step,
  draw,
  points: () => world.score,
  /** Returns true for a key the game uses. */
  keyDown(code) {
    if (!CONTROLS.includes(code)) return false;
    held.add(code);
    return true;
  },
  keyUp: (code) => held.delete(code),
  pointerDown(x) {
    held.add("Pointer");
    world.target = x;
  },
  pointerMove(x) {
    if (held.has("Pointer")) world.target = x;
  },
  pointerUp() {
    held.delete("Pointer");
    world.target = null;
  },
};
