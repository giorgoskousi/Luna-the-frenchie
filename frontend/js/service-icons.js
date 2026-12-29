// Pixel-art service icons, drawn as SVG. Each layer is a group that CSS can animate on its own.
const COLORS = {
  K: "#2d3142", // outline
  S: "#8b93a7", // steel
  W: "#ffffff",
  R: "#e8485a", // heart
  P: "#ffb3bd",
  B: "#7cc6e8", // water
  C: "#ff7a59", // coral
  D: "#c9553b",
  T: "#e0b07a", // wood
  Y: "#f6c945",
  G: "#4caf50",
};

const BUBBLE = [".BBB.", "BWWBB", "BWBBB", "BBBBB", ".BBB."];
const SMALL_BUBBLE = [".BB.", "BWBB", "BBBB", ".BB."];
const Z = ["KKKK", "..K.", ".K..", "KKKK"];
const SMALL_Z = ["KKK", ".K.", "KKK"];

// [class, x, y, rows] on a 24 x 24 grid.
const ICONS = {
  vet: [
    ["", 0, 1, [
      "..KK......KK",
      "..KK......KK",
      "..K........K",
      "..K........K",
      "..K........K",
      "..KK......KK",
      "...KK....KK",
      "....KK..KK",
      ".....KKKK",
      "......KK",
      "......KK",
      "......KK.........KKKK",
      "......KK........KSSSSK",
      "......KK.......KSSWWSSK",
      "......KK.......KSSWSSSK",
      ".......KK......KSSSSSSK",
      "........KK......KSSSSK",
      ".........KKKKKKKKKKKK",
      "..........KKKKKK",
    ]],
    ["icon-heart", 13, 1, [
      ".KK...KK.",
      "KRRK.KRRK",
      "KRPRKRRRK",
      "KRPRRRRRK",
      "KRRRRRRRK",
      ".KRRRRRK.",
      "..KRRRK..",
      "...KRK...",
      "....K....",
    ]],
  ],
  grooming: [
    ["icon-bubble", 4, 6, BUBBLE],
    ["icon-bubble icon-late", 11, 8, SMALL_BUBBLE],
    ["icon-bubble icon-later", 15, 5, BUBBLE],
    ["", 0, 13, [
      "KKKKKKKKKKKKKKKKKKKKKKKK",
      "KWWWWWWWWWWWWWWWWWWWWWWK",
      "KKKKKKKKKKKKKKKKKKKKKKKK",
      ".KWWWWWWWWWWWWWWWWWWWWK",
      ".KWBBBBBBBBBBBBBBBBBBWK",
      "..KWBBBBBBBBBBBBBBBBWK",
      "...KWWWWWWWWWWWWWWWWK",
      "....KKKKKKKKKKKKKKKK",
      "....KYK..........KYK",
      "...KKK............KKK",
    ]],
  ],
  training: [
    ["icon-shadow", 5, 21, ["..GGGGGGGGGG..", "GGGGGGGGGGGGGG"]],
    ["icon-bone", 2, 7, [
      "..KKK..........KKK..",
      ".KWWWK........KWWWK.",
      ".KWWWWK......KWWWWK.",
      "..KWWWWKKKKKKWWWWK..",
      "...KWWWWWWWWWWWWK...",
      "...KWWWWWWWWWWWWK...",
      "..KWWWWKKKKKKWWWWK..",
      ".KWWWWK......KWWWWK.",
      ".KWWWK........KWWWK.",
      "..KKK..........KKK..",
    ]],
  ],
  daycare: [
    ["", 0, 7, [
      ".......KK",
      ".....KKCCKK",
      "...KKCCCCCCKK",
      ".KKCCCCCCCCCCKK",
      "KDDDDDDDDDDDDDDK",
      "KKKKKKKKKKKKKKKK",
      ".KTTTTTTTTTTTTK",
      ".KTTTTKKKKTTTTK",
      ".KTTTKKKKKKTTTK",
      ".KTTKKKKKKKKTTK",
      ".KTTKKKKKKKKTTK",
      ".KTTKKKKKKKKTTK",
      ".KTTKKKKKKKKTTK",
      ".KTTKKKKKKKKTTK",
      ".KKKKKKKKKKKKKK",
    ]],
    ["icon-z", 14, 9, SMALL_Z],
    ["icon-z icon-late", 16, 5, Z],
    ["icon-z icon-later", 19, 0, Z],
  ],
};

const SVG = "http://www.w3.org/2000/svg";

function element(tag, attributes) {
  const node = document.createElementNS(SVG, tag);
  for (const [name, value] of Object.entries(attributes)) node.setAttribute(name, value);
  return node;
}

function draw(layers) {
  const svg = element("svg", { viewBox: "0 0 24 24", "shape-rendering": "crispEdges", focusable: "false" });
  for (const [className, x, y, rows] of layers) {
    const group = element("g", { class: className });
    rows.forEach((row, dy) => {
      // One rectangle per run of the same colour.
      for (const run of row.matchAll(/([^.])\1*/g)) {
        group.append(
          element("rect", { x: x + run.index, y: y + dy, width: run[0].length, height: 1, fill: COLORS[run[1]] }),
        );
      }
    });
    svg.append(group);
  }
  return svg;
}

for (const slot of document.querySelectorAll("[data-icon]")) {
  slot.replaceChildren(draw(ICONS[slot.dataset.icon]));
}
