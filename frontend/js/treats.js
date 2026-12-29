// The things Luna collects in "Run, Luna!", and the points that pop up over her head.
// Distances are in canvas pixels and times in seconds, as in game.js.
import { sprites, toCanvas } from "/js/sprites.js";

const BISCUIT = [
  "..KKKKKK..",
  ".KBBBBBBK.",
  "KBEBBBBEBK",
  "KBBBEEBBBK",
  "KBBEEEEBBK",
  "KBBEEEEBBK",
  ".KBBBBBBK.",
  "..KKKKKK..",
];
const SAUSAGE = [
  "..........KKK.",
  ".........KPRrK",
  "........KPRRrK",
  "......KKPRRrK.",
  "..KKKKPPRRrK..",
  ".KPPPPRRRrK...",
  ".KRRRRRrrK....",
  "..KrrrKKK.....",
  "...KKK........",
];
const BALL = [
  "...KKKK...",
  ".KKYYYYKK.",
  ".KWYYYYYK.",
  "KYYWYYYYYK",
  "KYYYWYYYYK",
  "KYYYWYYYYK",
  "KYYWYYYYOK",
  ".KWYYYYOK.",
  ".KKYOOOKK.",
  "...KKKK...",
];

const KINDS = [
  { sprite: sprites.bone, points: 10, color: "#ffffff" },
  { sprite: toCanvas(BISCUIT), points: 15, color: "#ffd54a" },
  { sprite: toCanvas(SAUSAGE), points: 25, color: "#ff5ea8" },
  { sprite: toCanvas(BALL), points: 20, color: "#8dff6a" },
];

const AIR_CHANCE = 0.7; // above an obstacle, collected with a jump
const GROUND_CHANCE = 0.85; // between two obstacles, collected while running
const GROUND_SPACING = 24;
const POPUP_SECONDS = 0.8;
const POPUP_RISE = 18; // pixels a second

const anyKind = () => KINDS[Math.floor(Math.random() * KINDS.length)];

export const newTreats = () => ({ items: [], popups: [], points: 0 });

/** A treat high above the obstacle that starts at `x`. `ground` is the height of the grass. */
export function addAirTreat(treats, x, width, ground) {
  if (Math.random() >= AIR_CHANCE) return;
  const kind = anyKind();
  treats.items.push({ ...kind, x: x + (width - kind.sprite.width) / 2, y: ground - 42 - Math.random() * 16 });
}

/**
 * One or two treats on the ground between `from` and `to`, the facing edges of two obstacles.
 * `clearance` is kept free next to both, so a jump over an obstacle never has to skip a treat.
 */
export function addGroundTreats(treats, from, to, clearance, ground) {
  const widest = Math.max(...KINDS.map((kind) => kind.sprite.width));
  const start = from + clearance;
  const room = to - clearance - widest - start;
  if (room < 0 || Math.random() >= GROUND_CHANCE) return;

  const count = Math.min(Math.random() < 0.5 ? 1 : 2, 1 + Math.floor(room / GROUND_SPACING));
  const first = start + Math.random() * (room - (count - 1) * GROUND_SPACING);
  for (let i = 0; i < count; i += 1) {
    const kind = anyKind();
    treats.items.push({ ...kind, x: first + i * GROUND_SPACING, y: ground - kind.sprite.height });
  }
}

/**
 * Moves the treats and collects those that `isCaught` says Luna touches.
 * The points appear at `head`, the spot over her head.
 */
export function stepTreats(treats, moved, dt, isCaught, head) {
  for (const popup of treats.popups) popup.age += dt;
  treats.popups = treats.popups.filter((popup) => popup.age < POPUP_SECONDS);

  treats.items = treats.items.filter((item) => {
    item.x -= moved;
    if (!isCaught(item)) return item.x > -40;
    treats.points += item.points;
    // Only the newest number shows, so two never overlap.
    treats.popups = [{ text: `+${item.points}!`, color: item.color, x: head.x, y: head.y, age: 0 }];
    return false;
  });
}

export function drawTreats(context, treats) {
  for (const item of treats.items) context.drawImage(item.sprite, Math.round(item.x), Math.round(item.y));
}

export function drawPopups(context, treats) {
  context.save();
  context.font = '8px "Press Start 2P", monospace';
  context.textAlign = "center";
  context.lineJoin = "round";
  context.lineWidth = 3;
  context.strokeStyle = "#15100f"; // an outline, to read well against the sky
  for (const { text, color, x, y, age } of treats.popups) {
    const top = Math.round(y - age * POPUP_RISE);
    context.strokeText(text, x, top);
    context.fillStyle = color;
    context.fillText(text, x, top);
  }
  context.restore();
}
