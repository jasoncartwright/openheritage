// The church of Croxden Abbey. Lengths are in metres. x runs along the church from west to east, and y to the north. Heights are
// from 127 m above the sea, which is 0.2 m below the grass of the cloister. The floor of the church is about 1.5 m higher.
//
// The lines of the walls and the heights of their broken tops are from the laser points of 2022. Windows, doors and arches are
// from photographs, scaled between walls that the survey measured.

use <openheritage-1.scad>

STONE = "pink-stone";          // worn blocks of pinkish brown and grey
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
module wall(from, to, thick, tops, holes = [], blind = [], s = 1, foot = -0.5, rough = 0.14, cap = 0.45, seed = 1) {
  long = norm(to - from);
  line = jagged(tops, rough, seed, max(1, round(long / 0.55)));
  translate(from) rotate(atan2(to[1] - from[1], to[0] - from[0])) {
    material(STONE) difference() {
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
WEST = -43.2;
SOUTH = 1.7;               // the outer wall of the south aisle of the nave
TRAN_W = -1.2;             // the south transept: its west and south walls, and what is left of its east one
TRAN_S = -7.95;
TRAN_E = 8.3;

DOOR = 11;                 // how far north the middle of the west front is

translate([10, -5, 0]) {   // zero is in the middle of the church

  // ---- The west front, from north to south ----
  wall([WEST, 16.3], [WEST, 4.9], 1.6,
    [[0, 14.5], [0.8, 15.5], [1.8, 16.1], [2.8, 16.6], [4.3, 17], [5.8, 17.1], [7.1, 17], [8.3, 16.6], [9.5, 15.9], [10.7, 15.3], [11.4, 14.2]],
    [[16.3 - DOOR, 0.95, 2, 4.05, 1.55, 1.45],                       // the door, whose sill covers its foot
     [16.3 - DOOR, 7.6, 0.95, 8.7, 0.9], [16.3 - DOOR - 3.1, 4, 0.95, 11.4, 0.9], [16.3 - DOOR + 3.1, 4, 0.95, 11.4, 0.9]],
    seed = 5, rough = 0.16);
  // Its buttresses, and the jambs inside that carried the arcades of the nave
  for (y = [[14.5, 16.25, 15.2], [5.2, 6.9, 14.8]]) {
    material(STONE) translate([WEST - 2, y[0], -0.5]) cube([1.4, y[1] - y[0], y[2] + 0.5]);
    material(STONE) translate([WEST + 0.6, y[0] + 0.2, -0.5]) cube([1, y[1] - y[0] - 0.4, y[2] - 0.6]);
    for (z = [3.55, 8]) material(TRIM) translate([WEST - 2.08, y[0] - 0.08, z]) cube([1.45, y[1] - y[0] + 0.16, 0.18]);
    material(STONE) hull() {                                        // the foot is wider
      translate([WEST - 2.2, y[0] - 0.2, -0.5]) cube([1.5, y[1] - y[0] + 0.4, 1.9]);
      translate([WEST - 2, y[0], -0.5]) cube([1.3, y[1] - y[0], 2.2]);
    }
  }
  // The string under the side windows stops at the door
  material(TRIM) for (y = [[6.9, 8.5], [13.3, 14.5]]) translate([WEST - 0.9, y[0], 3.72]) cube([1.8, y[1] - y[0], 0.2]);
  material(TRIM) translate([WEST - 0.88, DOOR - 2.5, 7.3]) cube([0.4, 5, 0.16]);
  material(TRIM) for (s = [-1, 1]) for (i = [0 : 3]) translate([WEST - 0.78 + i * 0.16, DOOR + s * (2.32 - i * 0.3), 0]) {
    translate([0, 0, 1.55]) cylinder(r = 0.11, h = 1.8, $fn = 8);       // the shafts of the door, and their capitals
    translate([0, 0, 3.15]) cylinder(r1 = 0.11, r2 = 0.2, h = 0.3, $fn = 8);
  }
  material("worn-grey-stone") {                                     // the sill across the door, in two courses, and a loose step
    translate([WEST - 1.02, DOOR - 2.65, 0.4]) cube([1.95, 5.3, 1.2]);
    translate([WEST - 1.14, DOOR - 2.8, 0.4]) cube([0.5, 5.6, 0.98]);
    translate([WEST - 1.55, DOOR - 0.45, 0.8]) cube([0.5, 1, 0.52]);
  }

  // ---- The aisle south of the front, with its own door ----
  wall([WEST, 5.2], [WEST, -1.5], 1.3, [[0, 7.4], [0.5, 5.7], [1.3, 4.7], [6.7, 4.5]], [[1.75, 0.5, 1.5, 3.3, 1.2, 0.4]], seed = 8);

  // ---- The south wall of the nave, high in the west and hardly there in the middle ----
  wall([-42.6, 1.6], [-0.6, SOUTH], 1.35,
    [[0, 4.6], [1, 3.7], [2, 3.2], [4, 3.3], [4.6, 5], [5.2, 8.6], [6.5, 9.1], [8.5, 9.5], [13.4, 9.4], [16.4, 9.2], [18, 7.3], [20, 4.4],
     [21.6, 1.9], [31, 2.5], [34.3, 3.6], [35.4, 5.2], [37, 5.9], [38.4, 6.8], [40.5, 6.6], [42, 6]],
    [[38.3, 0.5, 1.95, 4.5, 1.7, 0.5]], seed = 3);
  material(TRIM) translate([-37.3, 0.82, 6]) cube([10.6, 0.16, 0.2]);   // the corbels and string that carried the cloister roof
  for (x = [-36.6 : 1.35 : -26]) material(TRIM) translate([x, 0.7, 5.3]) cube([0.22, 0.3, 0.28]);
  material(STONE) for (x = [-32.3, -27.5]) translate([x, 0.72, -0.5]) cube([0.9, 0.3, 9.2]);

  // ---- The south transept ----
  wall([TRAN_W, -1.6], [TRAN_W, -9.1], 1.9,
    [[0, 15.2], [0.8, 17], [1.6, 17.7], [2.6, 17.5], [3.5, 17.9], [4.6, 18.4], [5.5, 18.8], [7.5, 18.7]],
    [[3.55, 5.9, 1.4, 10.9, 1]], seed = 11, rough = 0.16);
  wall([-2.1, TRAN_S], [9.1, TRAN_S], 1.5,
    [[0, 18.6], [1.4, 18.9], [2.9, 19], [4.1, 19.4], [5.5, 19.8], [6.6, 19.2], [8.2, 19], [9.2, 18.5], [10.2, 18.5], [11.2, 17.6]],
    [[3.3, 9.3, 1.25, 7, 1.1, 0.2], [7.8, 9.3, 1.25, 7, 1.1, 0.2],    // the two lancets
     [2.9, 4.7, 1.3, 2.6, 0.8, 0.25],                                 // the door of the night stair
     [6.8, 1, 0.95, 2.3, 0.7, 0.2]],                                  // the door to the sacristy
    seed = 13, rough = 0.16);
  wall([TRAN_E, TRAN_S], [TRAN_E, -5.4], 1.5, [[0, 18.4], [0.5, 18.2], [0.8, 15.6], [1.6, 15.2], [2.1, 13.8], [2.4, 11], [2.55, 8]], seed = 17, rough = 0.25);
  for (x = [[3, 1.2, 0.95, 12.6], [-2.05, 1, 0.3, 14], [8.1, 1.1, 0.35, 17.2]])   // the flat buttresses outside
    material(STONE) translate([x[0], TRAN_S - 0.7 - x[2], -0.5]) cube([x[1], x[2] + 0.1, x[3] + 0.5]);
  material(TRIM) for (x = [1.2, 5.7]) translate([x - 1, TRAN_S - 0.87, 9.05]) cube([2, 0.24, 0.18]);
  material(TRIM) translate([-0.2, TRAN_S + 0.7, 8.9]) cube([7.7, 0.2, 0.2]);        // the string inside
  material(TRIM) translate([TRAN_E + 0.7, TRAN_S - 0.75, 13.9]) cube([0.25, 1.4, 0.22]);
  for (x = [0, 3.5, 7.1]) shaft([x, TRAN_S + 0.85], 0.2, 1, 16.3);                      // and its wall shafts
  for (y = [-1.35, -2.1]) shaft([-0.15, y], 0.24, 1, 14.6);
  for (x = [-1.9, -1.2, -0.5]) shaft([x, -1.5], 0.26, 1, 14.6);

  // Where the transept meets the nave, and the wall of its chapel
  wall([TRAN_W, 1.6], [TRAN_W, -1.8], 1.5, [[0, 6], [1, 5.6], [2, 5.7], [3.4, 6]], seed = 19);
  wall([9, -7.9], [12.7, -7.9], 1.4, [[0, 8.4], [1.5, 7.9], [3, 7.7], [3.4, 6], [3.7, 3.6]], blind = [[1.9, 1.9, 2.1, 4.6, 1.8]], s = 1, seed = 23, rough = 0.22);

  // ---- The fence that keeps the field off the lane ----
  fence([[-21.5, 17.8, 1.6], [-5, 6.6, 1.5], [3, 1.8, 1.45], [13, -4.2, 0.9], [21.5, -9.3, 0.5]]);
}

// Thin iron posts with wires, along points of [x, y, ground]
module fence(path) for (i = [0 : len(path) - 2]) {
  a = path[i]; b = path[i + 1];
  n = round(norm(b - a) / 2.6);
  material("black-iron") {
    for (k = [0 : n - 1]) let (p = a + (b - a) * k / n) translate(p - [0.03, 0.03, 0.5]) cube([0.06, 0.06, 1.7]);
    for (z = [0.3, 0.6, 0.9, 1.15]) bar(a + [0, 0, z], b + [0, 0, z], 0.012);
  }
}
