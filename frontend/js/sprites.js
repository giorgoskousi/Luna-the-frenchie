// Pixel art as text: each character is one pixel, "." is transparent.
const COLORS = {
  K: "#15100f", // outline
  D: "#453c38", // coat
  M: "#6b5855", // muzzle
  P: "#e0948b", // ears
  B: "#a87c4f", // brindle patch
  W: "#ffffff",
  E: "#5a2c17", // eyes
  T: "#f07f8c", // tongue
  R: "#d8432f",
  r: "#a52d1f",
  Y: "#f6c945",
  O: "#f08a2c",
  G: "#2f7d3b",
  g: "#4fa552",
};

const LUNA_BODY = [
  "...............KK.....KK..",
  "..............KPPK...KPPK.",
  "..............KPPK...KPPK.",
  "..............KPPDK.KDPPK.",
  "..............KDPDKKKDPDK.",
  "..............KDDDBDDDDDK.",
  ".............KDDDBBDDDDDDK",
  ".KK..........KDDDWEDDDWEDK",
  "KDDK..KKKKKKKKDDDEEDDDEEDK",
  "KDDKKKDDDDDDDDDDDDDMKMDDDK",
  ".KDDDDDDDDDDDDKDDMMMMMMMDK",
  "..KDDDDDDDDDDDKDDMMTTTMMDK",
  "..KDDDDDDDDDDDDKKDDDDDDKK.",
  "..KDDDDDDDDDDDDWWKKKKKK...",
  "..KDDDDDDDDDDDWWWDK.......",
  "..KDDDDDDDDDDDWWDDK.......",
  "..KDDDDKKKKKKDDDDDK.......",
];

const ART = {
  lunaStride: [
    ...LUNA_BODY,
    "..KDDKDDK....KDDKDDK......",
    "..KDK.KDDK...KDK.KDDK.....",
    "..KKK..KKK...KKK..KKK.....",
  ],
  lunaGather: [
    ...LUNA_BODY,
    "...KDDDK......KDDDK.......",
    "...KDDDK......KDDDK.......",
    "...KKKKK......KKKKK.......",
  ],
  hydrant: [
    "....KKKK....",
    "...KRRRRK...",
    "..KRRRRrrK..",
    ".KKKKKKKKKK.",
    "..KRWRRrrK..",
    "..KRWRRrrK..",
    "KKKRRRRrrKKK",
    "KYKRKKKrrKYK",
    "KYKRKYKrrKYK",
    "KKKRKKKrrKKK",
    "..KRRRRrrK..",
    "..KRWRRrrK..",
    "..KRWRRrrK..",
    "..KRRRRrrK..",
    ".KKKKKKKKKK.",
    ".KRRRRRrrrK.",
    ".KKKKKKKKKK.",
  ],
  cone: [
    "....KKKK....",
    "....KOOK....",
    "...KOOOOK...",
    "...KWWWWK...",
    "...KWWWWK...",
    "..KOOOOOOK..",
    "..KOOOOOOK..",
    "..KWWWWWWK..",
    ".KWWWWWWWWK.",
    ".KOOOOOOOOK.",
    "KKKKKKKKKKKK",
    "KOOOOOOOOOOK",
    "KKKKKKKKKKKK",
  ],
  hedge: [
    "....KKKK....KKKKK.....",
    "..KKggggKKKKgggggKKK..",
    ".KgggGgggggggggGggggK.",
    "KgggggggGgggggggggGggK",
    "KgGgggggggggGggggggggK",
    "KggggGgggggggggGgggggK",
    "KgGgggggGgggggggggGgGK",
    "KGgggGggggggGgggGggGGK",
    "KGGgGgggGgGgggGgggGGGK",
    "KGGGGGgGGGGGgGGGgGGGGK",
    "KKKKKKKKKKKKKKKKKKKKKK",
  ],
  bone: [
    ".KK........KK.",
    "KWWK......KWWK",
    "KWWWKKKKKKWWWK",
    ".KWWWWWWWWWWK.",
    "KWWWKKKKKKWWWK",
    "KWWK......KWWK",
    ".KK........KK.",
  ],
};

export function toCanvas(rows) {
  const canvas = document.createElement("canvas");
  canvas.width = rows[0].length;
  canvas.height = rows.length;
  const context = canvas.getContext("2d");
  rows.forEach((row, y) => {
    [...row].forEach((key, x) => {
      if (key === ".") return;
      context.fillStyle = COLORS[key];
      context.fillRect(x, y, 1, 1);
    });
  });
  return canvas;
}

export const sprites = Object.fromEntries(
  Object.entries(ART).map(([name, rows]) => [name, toCanvas(rows)]),
);
