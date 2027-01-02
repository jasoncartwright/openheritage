// The Ruined Arch: a sham ruin that carries one path over another, in a cutting. Lengths are in metres, and zero is the
// path in the middle of the arch, 6.55 m above sea level. The path runs along y, and the brick court is on the south, minus y.
// "Laser" is measured in the laser points, which got in under the trees. "Photo" was scaled from a photograph against those.

use <openheritage-1.scad>

BRICK = "worn-brick";
CORNICE = "lichened-stone";
TOP = "sooty-rubble";       // the broken brick on top, which soot and moss have turned grey and brown
STONES = ["rock-faced-stone", "lichened-sandstone", "rock-faced-stone", "pale-granite", "rock-faced-stone", "lichened-sandstone"];

HALF = 3.4;                // half the width between the banks, laser
NORTH = 3.4;               // the two faces, laser
SOUTH = -3.35;
LEDGE = 4.5;               // top of the cornice, laser, 11.05 m above sea level
DECK = 4.68;               // the ground on top, laser, 11.2
BAND = [2.4, 2.65];        // the plain band of stone across the front, photo
ARCH = [0.95, 2.55];       // the big arch: radius, and where its curve begins, photo
SIDE = [0.45, 1.35];       // the low arches
SIDE_AT = 2.15;            // their middles
ROUND = [2.2, 3.52, 0.37]; // the round hollows: how far along, how high, radius

// The broken walls on top, [along, height], from the laser points and photographs. Each goes from left to right as you face it
NORTH_TOP = [[-3.4, 5.45], [-2.6, 5.55], [-2.25, 5.95], [-2.05, 6.02], [-1.8, 5.7], [-1.4, 5.85], [-1.15, 6.08], [-0.9, 5.95], [-0.4, 5.85],
  [0.6, 5.9], [1.2, 5.85], [1.6, 6.05], [1.9, 6.0], [2.1, 5.62], [2.5, 5.78], [2.75, 5.7], [3.4, 5.2]];
SOUTH_TOP = [[-3.4, 4.6], [-2.9, 5.1], [-2.5, 5.5], [-2.15, 5.6], [-1.8, 5.3], [-1, 5.2], [-0.2, 5.18], [0.9, 5.25], [1.5, 5.4], [1.95, 5.75],
  [2.2, 5.7], [2.5, 5.35], [3.4, 4.75]];

function chance(a, b) = let (v = sin(a * 127.1 + b * 311.7) * 43758.5453) v - floor(v);

// The ragged top of a broken brick wall, in steps of a brick or two
function ragged(line, seed, step = 0.13) = [for (i = [0 : round((line[len(line) - 1][0] - line[0][0]) / step) - 1])
  let (x = line[0][0] + i * step, z = round((lookup(x + step / 2, line) + 0.26 * chance(floor(i / 2 + chance(i, seed + 9)), seed) - 0.2) / 0.07) * 0.07)
  each [[x, z], [x + step, z]]];
module broken(line, seed, foot) polygon(concat([[line[len(line) - 1][0], foot], [line[0][0], foot]], ragged(line, seed)));

// What follows is drawn on the north or the south face, where x goes to the right as you look at it
module on_north() translate([0, NORTH, 0]) rotate(180) children();
module on_south() translate([0, SOUTH, 0]) children();

// The holes through the front, drawn flat, each grown by `more`
module holes(more = 0) {
  offset(delta = more, chamfer = false) translate([0, -1]) arch("round", ARCH[0] * 2, ARCH[1] + ARCH[0] + 1, $fn = 20);
  for (side = [-1, 1]) offset(delta = more) translate([side * SIDE_AT, -1]) arch("round", SIDE[0] * 2, SIDE[1] + SIDE[0] + 1, $fn = 12);
}
module rounds(more = 0) for (side = [-1, 1]) translate([side * ROUND[0], ROUND[1]]) circle(r = ROUND[2] + more, $fn = 20);

// One rough stone of the front, which bulges in two steps
module stone(seed, course, out) material(STONES[floor(chance(seed + 3, course) * 5.99)]) {
  slab(0.05, out) children();
  slab(0.05, out + 0.035 + 0.03 * chance(seed, course + 7)) offset(delta = -0.035) children();
}
// The wedge-shaped stones round an arch, [radius, spring], `count` of them. They come out by turns to `short` and `long`, and
// with a `top`, those near the middle go right up to it
module wedges(at, ring, count, short, long, seed, top = 0) for (i = [0 : count - 1]) let (
    a = 180 * i / count + 0.5, b = 180 * (i + 1) / count - 0.5, high = top > 0 && abs((a + b) / 2 - 90) < 42, r = high ? 2.6 : i % 2 == 0 ? long : short)
  stone(seed + i, 91, i % 2 == 0 ? 0.1 : 0.07) translate([at, ring[1]]) intersection() {
    polygon([[ring[0] * cos(a), ring[0] * sin(a)], [r * cos(a), r * sin(a)], [r * cos(b), r * sin(b)], [ring[0] * cos(b), ring[0] * sin(b)]]);
    translate([-1.25, 0]) square([2.5, high ? top - ring[1] : 9]);
  }

// Rows of stones between two points along the front. `gone` says where the brick shows instead
module rows(from, to, low, high, count, seed) {
  high_ = (high - low) / count;
  for (row = [0 : count - 1]) let (
      wide = to - from, n = max(1, round(wide / 0.52)), shift = row % 2 == 0 ? 0.12 : -0.12)
    for (i = [0 : n - 1]) let (
        a = i == 0 ? from : from + i * wide / n + shift, b = i == n - 1 ? to : from + (i + 1) * wide / n + shift, z = low + row * high_)
      if (!gone((a + b) / 2, z + high_ / 2, seed)) stone(seed * 7 + i + from * 3, row + seed, 0.05 + 0.05 * chance(i + from, row)) difference() {
        translate([a + 0.012, z + 0.012]) square([b - a - 0.024, high_ - 0.024]);
        children();
      }
}
function gone(x, z, seed) = seed == 1  // north, then south
  ? (x > 2.75 && z > 2.7 && z < 3.9) || (x > 1.9 && z > 2.7 && z < 3) || (x < -3 && z < 0.9)
  : (x < -2.6 && z > 2.9) || (x < -1.9 && z > 2.6 && z < 3.1) || (x > 1.8 && x < 2.9 && z > 2.7 && z < 3.3) || (x > 2.6 && z > 1.6 && z < 2.4);

module front(seed) {
  // below the band
  for (side = [-1, 1]) {
    rows(side < 0 ? -1.7 : ARCH[0], side < 0 ? -ARCH[0] : 1.7, 0, 1.35, 5, seed);
    rows(side < 0 ? -HALF : 2.6, side < 0 ? -2.6 : HALF, 0, 1.35, 5, seed);
    rows(side < 0 ? -HALF : ARCH[0], side < 0 ? -ARCH[0] : HALF, 1.35, BAND[0], 4, seed) translate([side * SIDE_AT, SIDE[1]]) circle(r = 0.77, $fn = 16);
    wedges(side * SIDE_AT, SIDE, 7, 0.75, 0.78, seed * 50 + side * 9);
    // above it
    rows(side < 0 ? -HALF : ARCH[0], side < 0 ? -ARCH[0] : HALF, BAND[1], 4.16, 6, seed) {
      translate([0, ARCH[1]]) circle(r = 1.41, $fn = 32);
      rounds(0.13);
    }
    material("ashlar") box([side < 0 ? -HALF : ARCH[0], -0.08, BAND[0]], [side < 0 ? -ARCH[0] : HALF, 0.05, BAND[1]]);
  }
  wedges(0, ARCH, 13, 1.4, 1.52, seed * 31, top = 4.15);
  // rings of brick round the hollows
  material("old-brick") slab(0.05, 0.05) difference() {
    rounds(0.12);
    rounds();
  }
}

// The brick inside, with the ways through it
material(BRICK) difference() {
  box([-HALF, SOUTH, -0.5], [HALF, NORTH, LEDGE - 0.05]);
  translate([0, SOUTH - 1, 0]) slab(NORTH - SOUTH + 2) holes();
  for (face = [0, 1]) if (face == 0) on_north() slab(0.28, 0.2) rounds(); else on_south() slab(0.28, 0.2) rounds();
  // a doorway from the big arch into each of the passages beside it
  for (side = [-1, 1]) box([side < 0 ? -SIDE_AT : ARCH[0] - 0.3, -0.15, -0.6], [side < 0 ? 0.3 - ARCH[0] : SIDE_AT, 0.75, 2]);
}
material("carved-grey-stone") on_north() translate([-ROUND[0], 0.2, ROUND[1]]) rotate([90, 0, 0]) cylinder(r = ROUND[2] + 0.02, h = 0.1, $fn = 20);
on_north() front(1);
on_south() front(2);
// The band goes on through the arch, and each doorway has a stone shelf
material("ashlar") for (side = [-1, 1]) box([side * ARCH[0] - 0.05, SOUTH + 0.02, BAND[0]], [side * ARCH[0] + 0.05, NORTH - 0.02, BAND[1] - 0.02]);
material(CORNICE) for (turn = [0, 180]) translate([0, 0.3, 0]) rotate(turn) {
  box([ARCH[0] - 0.05, -0.5, 2], [ARCH[0] + 0.05, 0.5, 2.14]);
  box([ARCH[0] - 0.16, -0.58, 2.13], [ARCH[0] + 0.05, 0.58, 2.24]);
}

// The cornices, which have fallen away at the eastern end of the north side and the western end of the south side
on_north() {
  cornice([[-1.85, 0], [3.1, 0]], LEDGE, 0.34, 0.34, stone = CORNICE, kind = "dentils");
  material("worn-flagstone") box([-HALF, -0.07, 4.17], [-1.8, 0.1, 4.47]);
}
on_south() {
  cornice([[-1.55, 0], [0.22, 0]], LEDGE, 0.34, 0.34, stone = CORNICE, kind = "dentils");
  cornice([[0.3, 0], [HALF, 0]], LEDGE - 0.03, 0.34, 0.34, stone = CORNICE, kind = "dentils");
  for (x = [-2.55, -2.05]) material(CORNICE) {
    box([x - 0.13, -0.26, 4.3], [x + 0.13, 0.1, 4.48]);
    box([x - 0.08, -0.16, 4.18], [x + 0.08, 0.1, 4.31]);
  }
}
// Two pieces of a broken pediment, on the north
on_north() for (piece = [[-1.22, 4.5, 0.96, 24], [-0.02, 5.02, 1, -24]]) translate([piece[0], 0, piece[1]]) rotate([0, -piece[3], 0])
  material(CORNICE) {
    box([0, -0.3, 0.13], [piece[2], 0.75, 0.24]);
    box([0.02, -0.2, 0.05], [piece[2] - 0.02, 0.75, 0.14]);
    for (i = [0 : 5]) box([0.05 + i * piece[2] / 6, -0.15, -0.03], [0.14 + i * piece[2] / 6, 0.7, 0.06]);
  }
material(TOP) on_north() slab(1) polygon([[-1.15, 4.4], [1, 4.4], [0.92, 4.62], [0.05, 5.05], [-0.35, 4.85], [-1.1, 4.52]]);

// The broken walls on top, and the earth between them
material(TOP) {
  on_north() translate([0, 0.9, 0]) slab(1.15) broken(NORTH_TOP, 1, 4.3);
  on_south() translate([0, 0.9, 0]) slab(0.8) broken(SOUTH_TOP, 2, 4.3);
}
material("rough-turf") box([-HALF - 0.1, SOUTH + 1.5, LEDGE - 0.1], [HALF + 0.1, NORTH - 1.9, DECK]);
material("weathered-stone") for (y = [[SOUTH + 0.01, SOUTH + 1], [NORTH - 1, NORTH - 0.01]]) box([-HALF, y[0], LEDGE - 0.06], [HALF, y[1], LEDGE - 0.02]);

// The court on the south: two brick walls with three arches each, whose tops are broken
COURT = -8.7;
NICHES = [[1.0, 0.25], [2.3, 0.45], [3.65, 1.1]];  // how far from the front, and how deep: photo, and the third from the laser
WEST_TOP = [[0, 2.72], [0.9, 2.75], [1.1, 3.15], [1.7, 3.45], [2, 3.5], [2.4, 2.95], [3.1, 2.8], [3.4, 3.35], [4, 3.3], [4.2, 3.5], [4.7, 3.75], [5.35, 3.85]];
EAST_TOP = [[0, 3.75], [0.8, 3.6], [1, 3.1], [1.9, 2.8], [2.5, 2.7], [3.6, 2.75], [4.2, 3.0], [4.8, 2.9], [5.35, 2.72]];
// Each wall is 1.3 m thick at its foot, which leaves room for the arches, and the broken part on top is thinner
module court_wall(top, seed, flip) {  // in stand(), which goes along the wall with the court on the right
  long = SOUTH - COURT;
  function at(x) = flip ? long - x : x;
  material(BRICK) {
    difference() {
      slab(1.3) polygon([[0, -0.5], [long, -0.5], [long, 2.6], [0, 2.6]]);
      for (n = NICHES) translate([at(n[0]), 0, 0]) slab(n[1], 0.2) translate([0, -0.3]) arch("round", 0.95, 2, $fn = 12);
    }
    slab(0.5) broken(top, seed, 2.5);
    slab(0.05, 0.07) polygon([[0, 2.45], [long, 2.45], [long, 2.58], [0, 2.58]]);
  }
  material("old-brick") for (n = NICHES) translate([at(n[0]), 0, 0]) slab(0.03, 0.02) difference() {
    translate([0, 1.225]) circle(r = 0.68, $fn = 24);
    translate([0, 1.225]) circle(r = 0.475, $fn = 24);
    translate([-1, 0]) square([2, 1.225]);
  }
  material("shadow") translate([at(NICHES[2][0]), 1.08, 0]) slab(0.05) arch("round", 0.97, 1.7, $fn = 12);
  // pieces of white marble in the two nearer arches
  material("marble") {
    translate([at(NICHES[0][0]), 0, 0]) box([-0.28, -0.12, -0.05], [0.26, 0.22, 0.86]);
    translate([at(NICHES[1][0]), 0.1, 0]) if (!flip) {  // east: the foot of a column
      box([-0.27, -0.27, -0.05], [0.27, 0.27, 0.16]);
      turned([[0.27, 0.15], [0.24, 0.26], [0.17, 0.34], [0.17, 0.76]], 12);
    } else {  // west: a carved shield with a round top
      box([-0.3, -0.22, -0.05], [0.3, 0.2, 0.55]);
      translate([0, 0.2, 0.55]) rotate([90, 0, 0]) cylinder(r = 0.3, h = 0.42, $fn = 14);
      translate([0, -0.2, 0.5]) rotate([90, 0, 0]) scale([0.8, 1.25, 1]) cylinder(r = 0.22, h = 0.06, $fn = 14);
    }
  }
}
stand([-HALF, COURT], [-HALF, SOUTH + 0.02]) court_wall(WEST_TOP, 5, true);
stand([HALF, SOUTH + 0.02], [HALF, COURT]) court_wall(EAST_TOP, 6, false);

// The path, as wide as the cutting, a little above the ground of the map. South of the court it goes on in ruined-arch-banks.scad
material("pale-tarmac") {
  hull() {
    box([-HALF, COURT, -0.3], [HALF, COURT + 0.1, -0.02]);
    box([-HALF, NORTH + 0.2, -0.3], [HALF, NORTH + 0.3, 0.05]);
  }
  hull() {
    box([-HALF, NORTH + 0.25, -0.3], [HALF, NORTH + 0.35, 0.05]);
    box([-2.9, 9, -0.3], [2.9, 9.1, 0.09]);
  }
  hull() {
    box([-2.9, 9, -0.3], [2.9, 9.1, 0.09]);
    box([-2.2, 13.4, -0.5], [2.2, 13.5, -0.1]);
  }
}

// Buried under the banks, so that the ground of the map keeps clear of the whole width of the cutting
material("shadow") box([-7.5, -3, -1.2], [7.5, 8.6, -0.7]);

// Brick that steps down beyond the western end of the north side
material("worn-brick") translate([-HALF + 0.05, NORTH - 0.02, 0]) rotate(180) slab(0.5) polygon([[0, 2.5], [1.5, 2.5], [1.5, 3.7], [1.2, 3.7], [1.2, 3.95], [0.8, 3.95], [0.8, 4.15],
  [0.4, 4.15], [0.4, 4.3], [0, 4.3]]);

// Iron railings at the ends, above the cutting
railings([[-HALF - 0.1, NORTH - 0.5, 4.1], [-5.6, NORTH - 0.5, 3.5]], height = 1, gap = 0.15, heads = "none");
railings([[HALF + 0.1, NORTH - 0.5, 3.6], [5.6, NORTH - 0.5, 3.3]], height = 1, gap = 0.15, heads = "none");
