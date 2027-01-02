// The ranges round the cloister of Croxden Abbey. Lengths are in metres. x runs east along the church, and y to the north. Heights
// are from 127 m above the sea, which is 0.2 m below the grass of the cloister.
//
// The lines of the walls and the heights of their broken tops are from the laser points of 2022. Windows, doors and arches are
// from photographs, scaled between walls that the survey measured. The ground falls by almost 2 m to the south.

use <openheritage-1.scad>

STONE = "pink-stone";          // worn blocks of pinkish brown and grey
PATCHED = "pink-stone";        // the dining hall, which is the same stone
CORE = "old-rubble";           // the rough middle of the walls, which shows along their broken tops
TRIM = "fine-ashlar";          // the cut stones round doors and windows

// ---- Pieces ----

// A broken top: points about every half metre along `tops`, each moved up or down a little. `rough` is how far.
function at(tops, x, i = 0) = i >= len(tops) - 2 || x <= tops[i + 1][0]
  ? tops[i][1] + (tops[i + 1][1] - tops[i][1]) * max(0, min(1, (x - tops[i][0]) / (tops[i + 1][0] - tops[i][0])))
  : at(tops, x, i + 1);
function jagged(tops, rough, seed, n) = let (from = tops[0][0], long = tops[len(tops) - 1][0] - from, r = rands(-rough, rough, n + 1, seed))
  [for (i = [0 : n]) let (x = from + long * i / n) each [[max(from, x - 0.12), at(tops, x) + r[i]], if (i < n) [x + 0.12, at(tops, x) + r[i]]]];

function rise(h) = is_undef(h[4]) ? h[2] * 0.87 : h[4];

// A hole is [along, sill, width, height, rise, ring]. `rise` is the height of its pointed head, and `ring` how wide the cut
// stones round it are, half of which steps back from each face.
module hole(h, more = 0) translate([h[0], h[1]]) arch("pointed", h[2] + 2 * more, h[3] + more, max(rise(h) + more * 0.9, h[2] * 0.52 + more * 1.04), $fn = h[2] > 1.4 ? 14 : 10);

// A ruined wall on its middle line. `tops` is [distance along, height], and `blind` are arches that are only hollows, on the
// side that `s` says: 1 is on the left of the way along it, and -1 on the right.
module wall(from, to, thick, tops, holes = [], blind = [], s = 1, foot = -0.5, rough = 0.14, cap = 0.45, seed = 1, stone = STONE) {
  long = norm(to - from);
  line = jagged(tops, rough, seed, max(1, round(long / 0.55)));
  translate(from) rotate(atan2(to[1] - from[1], to[0] - from[0])) {
    material(stone) difference() {
      rotate([90, 0, 0]) linear_extrude(thick, center = true) difference() {
        polygon(concat([[line[0][0], foot], [line[len(line) - 1][0], foot]], [for (i = [len(line) - 1 : -1 : 0]) [line[i][0], max(foot + 0.05, line[i][1] - cap)]]));
        for (h = holes) hole(h, is_undef(h[5]) ? 0 : h[5]);
      }
      for (h = blind) translate([0, s * thick / 2, 0]) rotate([90, 0, 0]) linear_extrude(0.5, center = true) hole(h);
    }
    if (cap > 0) material(CORE) rotate([90, 0, 0]) linear_extrude(thick - 0.16, center = true) difference() {
      polygon(concat([for (p = line) [p[0], max(foot, p[1] - cap - 0.1)]], [for (i = [len(line) - 1 : -1 : 0]) line[i]]));
      for (h = holes) hole(h, is_undef(h[5]) ? 0 : h[5]);
    }
    for (h = holes) if (!is_undef(h[5])) ring(h, thick);
    for (h = blind) material(TRIM) translate([0, s * thick / 2, 0]) rotate([90, 0, 0]) linear_extrude(0.14, center = true) difference() {
      hole(h, 0.16);
      hole(h);
    }
  }
}

// The cut stones of an opening, stepping in from both faces in rolls
module ring(h, thick) {
  n = h[5] > 1.2 ? 5 : h[5] > 0.45 ? 3 : 2;
  material(TRIM) rotate([90, 0, 0]) for (i = [0 : n - 1])
    linear_extrude((thick + 0.06) * (1 - 0.72 * i / n), center = true) difference() {
      hole(h, h[5] * (1 - i / n) + 0.01);
      hole(h, h[5] * (1 - (i + 1) / n));
    }
}

// Shafts standing against a wall, with a base and a capital
module shaft(p, r, from, to) translate([p[0], p[1], 0]) material(TRIM) {
  translate([0, 0, from]) cylinder(r = r, h = to - from, $fn = 10);
  translate([0, 0, from]) cylinder(r1 = r * 1.8, r2 = r, h = 0.3, $fn = 10);
  translate([0, 0, to - 0.35]) cylinder(r1 = r, r2 = r * 1.9, h = 0.35, $fn = 10);
}

// A foundation, as a line of low stones along a path of [x, y, height of its top]
module footing(path, thick, seed = 1) for (i = [0 : len(path) - 2]) {
  a = path[i]; b = path[i + 1];
  long = norm([b[0] - a[0], b[1] - a[1]]);
  n = max(1, round(long / 0.7));
  r = rands(-1, 1, n * 3, seed + i);
  translate([a[0], a[1], 0]) rotate(atan2(b[1] - a[1], b[0] - a[0])) for (k = [0 : n - 1])
    let (z = a[2] + (b[2] - a[2]) * (k + 0.5) / n + r[k] * 0.07, w = thick * (1 + 0.22 * r[n + k]))
      material(k % 3 == 1 ? STONE : CORE) translate([long * (k + 0.5) / n, 0.08 * r[2 * n + k], z - 0.6])
        linear_extrude(0.6, scale = [0.86, 0.8]) square([long / n * 1.16, w * 1.15], center = true);
}

// A rough lump of fallen or broken wall
module lump(p, size, seed) translate(p) material(CORE) rough_stone(size, seed, taper = 0.15, slope = 0.1);
// Middle lines of the walls, from the survey
WEST = -35.3;
SOUTH = -40.9;
FRONT = -1.1;              // the west wall of the east range, which faces the cloister
BACK = 8.1;                // the east wall of the undercroft, on the other side of the same range

translate([5, 22, 0]) {    // zero is in the middle of the cloister

  // ---- What is left of the west range ----
  wall([WEST, 0.9], [WEST, -12.6], 1.1, [[0, 5.3], [6.8, 5.4], [7.6, 4.6], [12, 4.4], [12.4, 3.9], [13.5, 3.2]], [[10.2, 0, 1.1, 2.7, 0.55, 0.2]], foot = -0.8, seed = 61);

  // ---- The wall of the dining hall, along the south side ----
  wall([-23.2, SOUTH], [-1.7, SOUTH], 1.1,
    [[0, 3.7], [0.8, 3.7], [1.7, 4.5], [2.7, 5.8], [3.8, 5.8], [4.4, 7.3], [5.9, 7.3], [6.3, 5.4], [7.2, 6.1], [16, 6], [21.5, 5.5]],
    [[19.5, -0.9, 1.5, 2.7, 0.8, 0.25], [19.5, 2.8, 0.9, 1.3, 0.1], [15.5, -0.2, 3, 3.3, 1.65, 0.3],
     [11.4, 0.5, 0.8, 2.6, 0.7, 0.15], [8.6, 0.5, 0.8, 2.6, 0.7, 0.15], [11.4, 3.9, 0.6, 0.9, 0.1]],
    [[5.6, -0.1, 1.9, 4.4, 1.5], [1.2, -0.1, 1.7, 3.5, 1.4]], s = 1, foot = -1.5, seed = 67, stone = PATCHED);
  // The fireplace, cut into the face that looks to the cloister
  material("sooty-rubble") translate([-21.3, SOUTH + 0.5, -0.7]) cube([2.6, 0.1, 2.6]);
  material(PATCHED) {
    translate([-21.6, SOUTH + 0.5, 1.9]) cube([3.2, 0.24, 0.55]);
    for (x = [-21.6, -18.7]) translate([x, SOUTH + 0.5, -0.8]) cube([0.3, 0.2, 2.8]);
  }
  for (x = [-22.9, -16.6]) shaft([x, SOUTH + 0.62], 0.17, -0.3, 3);
  material(TRIM) translate([-23.2, SOUTH + 0.5, -0.8]) cube([7, 0.3, 0.6]);
  for (z = [0.5, 1]) material("black-iron") bar([-9.1, SOUTH, z], [-6.2, SOUTH, z], 0.025);
  footing([[-32, SOUTH, 1.5], [-23.2, SOUTH, 1.5]], 0.5, 71);

  // ---- The front of the east range, from the church to the south ----
  wall([FRONT, -9], [FRONT, -50], 1.3,
    [[0, 5.6], [8, 5.5], [14, 5.7], [22, 5.5], [28, 5.5], [29, 5], [31, 5], [32, 3.3], [33, 5.5], [34.5, 5.6], [36, 4.8], [39, 4.5], [40, 4.3], [41, 2.8]],
    [[1.9, 0.2, 1.15, 2.9, 1.05, 0.3],                                                         // the sacristy
     [6.35, 1.35, 1.5, 2.55, 1, 0.8], [13.45, 1.35, 1.5, 2.55, 1, 0.8],                       // the windows of the chapter house
     [9.9, 0.1, 1.9, 4.05, 1.45, 0.68],                                                        // and its door
     [18, -0.1, 2, 3.45, 1.25, 0.5],                                                           // the way through to the east
     [22.2, -0.3, 1.7, 3.9, 1.3, 1.05],                                                        // the parlour
     [34.5, 2, 0.8, 2.2, 0.7, 0.2]],
    [[38.5, -0.8, 1.2, 2.4, 0.6]], s = -1, foot = -1.9, seed = 73, rough = 0.1);
  material(TRIM) for (y = [[-11, -7.4], [-25.4, -24], [-29, -28.3]]) translate([FRONT - 0.72, y[0] - 1, 4.9]) cube([0.16, y[1] - y[0], 0.16]);
  for (y = [-16.95, -20.85, -25.1, -28.9]) shaft([FRONT - 0.66, y], 0.11, 0, 2.9);            // thin shafts between the arches

  // ---- The sacristy, with the piece of its vault that still stands ----
  wall([0, -12.75], [9.1, -12.75], 1.1, [[0, 5], [3, 4.8], [9.1, 3.9]], blind = [[1.7, 1, 2.2, 3.1, 1.4], [4.7, 1, 2.2, 3.1, 1.4], [7.6, 1, 2.2, 2.9, 1.3]], s = -1, seed = 79);
  footing([[9, -12.75, 1.1], [14, -12.75, 0.45], [21.2, -12.75, 0.7]], 1.1, 83);
  wall([8.2, -8.9], [8.2, -13.1], 1, [[0, 6], [0.8, 5.3], [2, 5.1], [4.2, 4.2]], [[2, 0.2, 2.1, 4.1, 1.9, 0.3]], seed = 89);
  material(CORE) translate([-0.6, 0, 0]) rotate([90, 0, 90]) linear_extrude(4.2) difference() {
    translate([-12.4, 3]) square([3.5, 2.1]);
    translate([-10.7, -0.5]) arch("pointed", 2.7, 4.9, 1.6);
  }

  // ---- The chapter house, which has only its west wall, its north wall and the feet of its pillars ----
  footing([[0, -24.1, 0.45], [5, -24.1, 0.15], [20.5, -24.1, 0.08]], 1, 97);
  footing([[21.2, -12.7, 0.7], [21.2, -18, 0.3], [21.2, -23.5, 0.08]], 1.1, 101);
  for (x = [4, 8, 12, 16], y = [-16.7, -20.5]) material("worn-grey-stone") translate([x, y, -0.4]) {
    rotate(22.5) cylinder(r = 0.42, h = 0.5, $fn = 8);
    cylinder(r1 = 0.36, r2 = 0.26, h = 0.64, $fn = 12);
  }
  lump([20.6, -20.4, 0], [1.3, 2, 0.6], 103);

  // ---- The parlour: a solid block with a passage through it ----
  difference() {
    union() {
      material(STONE) translate([-0.5, -33.9, -1.6]) cube([9.4, 5.2, 5.9]);
      for (i = [0 : 9]) let (r = rands(-0.14, 0.14, 12, 200 + i * 7))                               // its broken top, a little higher in the middle
        material(CORE) translate([-0.45 + i * 0.95, -28.72, 0]) rotate([90, 0, -90]) mirror([0, 0, 1]) linear_extrude(0.96)
          polygon(concat([[5.1, 4.1], [0, 4.1]], [for (k = [0 : 11]) [k * 5.1 / 11, 4.75 + 0.35 * sin(k * 180 / 11) + r[k]]]));
      // Its east face has lost its cut stones, so the rough middle shows, above a foot of worn blocks
      material(CORE) {
        translate([8.8, -33.8, -1.2]) cube([0.35, 5, 5.9]);
        for (k = [0 : 21], j = [0 : 9]) let (r = rands(0, 1, 4, 900 + k * 31 + j))
          translate([9.05, -33.85 + j * 0.5 + (k % 2) * 0.22 + r[0] * 0.1, 0.15 + k * 0.215]) cube([0.08 + r[1] * 0.2, 0.3 + r[2] * 0.2, 0.12 + r[3] * 0.1]);
      }
      material("worn-grey-stone") translate([8.9, -34, -1.6]) cube([0.55, 5.4, 1.75]);
    }
    material(STONE) translate([-1, -31.2, -0.4]) rotate([90, 0, 90]) linear_extrude(11) arch("pointed", 1.9, 3.9, 1.3);
    material(STONE) translate([8.7, -32.15, -2]) cube([1, 1.9, 1.75]);
    material(STONE) for (x = [2, 5.5]) translate([x, -28.7, 0.2]) rotate([90, 0, 0]) linear_extrude(0.5, center = true) arch("pointed", 2.3, 3.7, 1.7);
    material(STONE) translate([2.5, -33.9, -0.9]) rotate([90, 0, 0]) linear_extrude(0.6, center = true) arch("pointed", 3.2, 4.8, 2);
  }
  material(TRIM) translate([2.5, -33.9, -0.9]) rotate([90, 0, 0]) linear_extrude(0.2, center = true) difference() {
    arch("pointed", 3.5, 5, 2.2);
    arch("pointed", 3.1, 4.75, 2);
  }
  material(TRIM) translate([9.1, -31.2, -0.4]) rotate([90, 0, 90]) linear_extrude(0.28) difference() {     // the cut stones round the passage
    arch("pointed", 2.5, 4.25, 1.6);
    arch("pointed", 1.9, 3.9, 1.3);
    translate([-2, -1]) square([4, 1.02]);
  }
  material("shadow") translate([2.5, -33.58, -0.9]) rotate([90, 0, 0]) linear_extrude(0.06) arch("round", 1.1, 2.4);

  // ---- The undercroft, below where the monks slept ----
  wall([BACK, -33.5], [BACK, -40.6], 1, [[0, 4.9], [1.5, 4.5], [3, 4.3], [4.5, 3.1], [5.5, 1.5], [7.1, 1.2]], [[2.1, 1.2, 1.2, 2.5, 0.9, 0.2]], foot = -1.8, seed = 107);
  footing([[BACK, -40.6, 0.3], [BACK, -44, 0.1], [BACK, -48.4, -0.3]], 1, 109);
  wall([BACK, -48.6], [BACK, -54.9], 1.1, [[0, 4.3], [2, 4.6], [3.9, 4.7], [5, 4], [5.7, 2.2], [6.3, 0.6]], [[3.4, -1.3, 1.25, 3.2, 1, 0.25]], foot = -2.4, seed = 113);
  footing([[BACK, -55, 0.2], [BACK, -58, -1]], 1, 127);
  // Two thick piers at its south end, where the ribs of the vault began
  wall([-1.7, -49.2], [1.3, -49.2], 1.5, [[0, 4.3], [1.5, 4.7], [2.4, 4.2], [3, 3.2]], foot = -2, seed = 131, rough = 0.2);
  wall([5.7, -49.2], [8, -49.2], 1.5, [[0, 3.2], [0.7, 4.3], [2.3, 4.5]], foot = -2, seed = 137, rough = 0.2);
  for (p = [[1.35, -48.7], [5.6, -48.7], [-0.3, -42.5], [7.5, -42], [-0.3, -36.5]]) shaft(p, 0.2, -1.2, 1.5);
  footing([[-2.2, -51, 0.3], [-2.2, -57, 0.2]], 1, 139);

  // ---- The kerb where the covered walk round the cloister stood ----
  footing([[-5.5, -6, 0.5], [-5.5, -12, 0.45]], 0.4, 149);
  footing([[-5.5, -15, 0.45], [-5.5, -18, 0.45]], 0.4, 151);
}
