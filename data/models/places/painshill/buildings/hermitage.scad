use <openheritage-1.scad>

// The Hermitage: an eight-sided hut with a thatched roof, level with its path in the west and on tree trunks over the slope
// in the east. The roof is a cone fitted to the laser points of 2023, to within 6 cm. The rest is measured on
// commons-129612223, which is taken from the path. The door faces minus x, and the slope falls away towards plus x.
OUT = 2.31;              // from the middle to each wall
CORNER = OUT / cos(22.5);
EAVES = 2.4;             // the upper edge of the thatch
REACH = 2.87;            // how far it comes out
TOP = 4.85;
FLOOR = 0.1;
DOWN = -2.9;             // well under the ground at the foot of the slope
WALL = "white-render";

// Something on the wall that faces a direction: 0 is down the slope, 180 the path. There, minus y comes out of the wall.
module face(a) rotate(a + 90) translate([0, -OUT, 0]) children();
module at_corner(a, out = 0) rotate(a + 22.5) translate([CORNER + out, 0, 0]) children();
module eight(r, low, high) translate([0, 0, low]) rotate(22.5) cylinder(r = r, h = high - low, $fn = 8);

// A pointed window on a log sill, with its two shutters closed or standing open inside.
WIN = [0.62, 0.92];
SILL = 1.2;
module hole() translate([0, 0, SILL]) slab(0.4, 0.2) arch("pointed", WIN[0], WIN[1], 0.5);
module shutters(open) {
  material("bark") translate([-0.42, -0.05, SILL - 0.04]) rotate([0, 90, 0]) cylinder(r = 0.05, h = 0.84, $fn = 8);
  if (!open) material("timber") {
    difference() { translate([0, 0.05, SILL]) slab(0.04) arch("pointed", WIN[0] + 0.02, WIN[1] + 0.01, 0.5); box([-0.012, -1, 0], [0.012, 1, 3]); }
    for (s = [-1, 1], z = [0.1, 0.58]) box([s * 0.16 - 0.13, 0.025, SILL + z], [s * 0.16 + 0.13, 0.06, SILL + z + 0.07]);
  }
  else material("timber") for (s = [-1, 1]) translate([s * (WIN[0] / 2 + 0.02), 0.14, SILL]) box([-0.02, 0, 0], [0.02, 0.3, 0.72]);
}
OPEN = [0, -90];             // the sides whose shutters are seen open
CLOSED = [-45, 45, 90, 135, -135];   // those at 45 and 90 are a guess

// Walls of white plaster, hollow, with rough posts at the corners.
difference() {
  material(WALL) difference() { eight(CORNER, -0.12, 2.5); eight(CORNER - 0.14, FLOOR, 3); }
  material(WALL) for (a = concat(OPEN, CLOSED)) face(a) hole();
  material(WALL) face(180) translate([0.04, 0, FLOOR]) slab(0.4, 0.2) arch("pointed", 1.08, 2.02, 0.75);
}
material("timber") eight(CORNER - 0.1, 0, FLOOR);
for (a = OPEN) face(a) shutters(true);
for (a = CLOSED) face(a) shutters(false);
material("bark") for (a = [0 : 45 : 315]) at_corner(a, 0.02) translate([0, 0, -0.15]) cylinder(r1 = 0.095, r2 = 0.08, h = 2.6, $fn = 9);

// The plank door stands open, towards the path, with a branch for a handle.
face(180) {
  translate([0.56, -0.02, FLOOR]) rotate(-84) {
    material("grey-boards") slab(0.05) intersection() { translate([-0.54, 0]) arch("pointed", 1.06, 1.98, 0.75); translate([-1.07, 0]) square([1.06, 3]); }
    material("timber") for (z = [0.25, 1.15]) box([-1, 0.05, z], [-0.06, 0.08, z + 0.13]);
    material("weathered-log") bar([-0.95, -0.06, 1.15], [-0.84, -0.12, 0.8], 0.04);
  }
  material("timber") box([-0.56, -0.16, -0.35], [0.56, 0.02, FLOOR + 0.02]);
}

// Ground that is drawn here because the map's is too coarse: rows of points [x, y, z] with a flat bottom.
module heap(rows, bottom) {
  long = len(rows[0]); all = [for (r = rows) each r]; n = len(all); last = len(rows) - 1;
  polyhedron(concat(all, [for (p = all) [p[0], p[1], bottom]]), concat(
    [for (i = [0 : last - 1], j = [0 : long - 2]) each let (p = i * long + j) [[p, p + 1, p + long], [p + 1, p + long + 1, p + long]]],
    [for (i = [0 : last - 1], j = [0 : long - 2]) each let (p = n + i * long + j) [[p, p + long, p + 1], [p + 1, p + long, p + long + 1]]],
    [for (j = [0 : long - 2]) each let (q = last * long + j) [[j, n + j, j + 1], [j + 1, n + j, n + j + 1], [q, q + 1, n + q], [q + 1, n + q + 1, n + q]]],
    [for (i = [0 : last - 1]) each let (p = i * long, q = i * long + long - 1) [[p, p + long, n + p], [p + long, n + p + long, n + p], [q, n + q, q + long], [q + long, n + q, n + q + long]]]));
}
// The trodden earth of the path, on the ground of the laser survey, and rising gently to the door.
PATH = [
  [[-5.2,-2.38,-0.69], [-5.2,-1.57,-0.24], [-5.2,-0.76,-0.08], [-5.2,0.05,0.03], [-5.2,0.86,0.13], [-5.2,1.67,0.1], [-5.2,2.48,-0.03]],
  [[-4.6,-2.2,-0.77], [-4.6,-1.45,-0.3], [-4.6,-0.7,-0.14], [-4.6,0.05,-0.03], [-4.6,0.8,0.07], [-4.6,1.55,0.07], [-4.6,2.3,-0.1]],
  [[-4,-2.02,-0.84], [-4,-1.33,-0.36], [-4,-0.64,-0.21], [-4,0.05,-0.1], [-4,0.74,0.01], [-4,1.43,0.04], [-4,2.12,-0.18]],
  [[-3.5,-1.87,-0.9], [-3.5,-1.23,-0.34], [-3.5,-0.59,-0.19], [-3.5,0.05,-0.11], [-3.5,0.69,-0.03], [-3.5,1.33,0.01], [-3.5,1.97,-0.24]],
  [[-3,-1.72,-0.98], [-3,-1.13,-0.35], [-3,-0.54,-0.17], [-3,0.05,-0.12], [-3,0.64,-0.06], [-3,1.23,-0.04], [-3,1.82,-0.32]],
  [[-2.5,-1.57,-1.06], [-2.5,-1.03,-0.32], [-2.5,-0.49,-0.1], [-2.5,0.05,-0.07], [-2.5,0.59,-0.05], [-2.5,1.13,-0.09], [-2.5,1.67,-0.43]],
  [[-2.1,-1.45,-1.13], [-2.1,-0.95,-0.28], [-2.1,-0.45,-0.0], [-2.1,0.05,-0.0], [-2.1,0.55,-0.0], [-2.1,1.05,-0.1], [-2.1,1.55,-0.52]]
];
material("bare-earth") heap(PATH, -2);
// On that side the plaster goes down into the ground. Behind it, under the floor, it is dark.
module west_half() intersection() { children(); translate([-5, -1.7, -2]) cube([5, 10, 3]); }
material(WALL) west_half() difference() { eight(CORNER, -0.4, -0.05); eight(CORNER - 0.12, -2, 1); }
material("dark-timber") west_half() eight(CORNER - 0.11, -1, -0.06);

// The thatch, a little hollow near its top, with the ends of the rafters under it.
material("dark-thatch") turned([[0, EAVES + 0.1], [2.3, EAVES - 0.02], [REACH - 0.1, EAVES - 0.24], [REACH, EAVES - 0.14], [REACH, EAVES - 0.02], [REACH - 0.14, EAVES + 0.12], [2.3, 2.85], [1.6, 3.42], [1, 3.9], [0.55, 4.3], [0.3, 4.58], [0.15, 4.78], [0.06, TOP], [0, TOP]], 40);
material("timber") for (a = [7.5 : 15 : 359]) rotate(a) translate([0, 0, 0]) hull() { translate([2.2, -0.035, EAVES - 0.17]) cube([0.05, 0.07, 0.12]); translate([2.58, -0.035, EAVES - 0.22]) cube([0.05, 0.07, 0.08]); }
// Hazel rods pin it down round the top.
material("pale-thatch") for (i = [0 : 11]) for (q = [[0.34, 4.55, 0.68, 4.19, 1], [0.34, 4.55, 0.68, 4.19, -1], [0.34, 4.56, 0.34, 4.56, 1], [0.69, 4.2, 0.69, 4.2, 1]])
  bar([q[0] * cos(i * 30), q[0] * sin(i * 30), q[1]], [q[2] * cos((i + q[4]) * 30), q[2] * sin((i + q[4]) * 30), q[3]], 0.022);
// A white wooden cross that faces the path.
material("white-paint") { box([-0.045, -0.055, TOP - 0.15], [0.045, 0.055, 5.46]); box([-0.04, -0.17, 5.25], [0.04, 0.17, 5.36]); }

// Down the slope it rests on logs, two deep, and on rough trunks. The photographs show their tops, over the ferns.
module log(from, to, r, seed = 1) { d = to - from; translate(from) rotate([0, acos(d[2] / norm(d)), atan2(d[1], d[0])]) rotate(seed * 20) cylinder(r1 = r, r2 = r * 0.86, h = norm(d), $fn = 9); }
function corner(a, r, z) = [r * cos(a + 22.5), r * sin(a + 22.5), z];
material("bark") for (a = [-135, -90, -45, 0, 45]) {
  log(corner(a - 45, CORNER + 0.03, -0.14), corner(a, CORNER + 0.03, -0.14), 0.13, a);
  log(corner(a - 45, CORNER - 0.02, -0.4), corner(a, CORNER - 0.02, -0.4), 0.15, a + 1);
}
// A gnarled trunk through points [x, y, z, how thick], with a knobbly, uneven skin.
module trunk(path, seed) for (i = [0 : len(path) - 2]) hull() for (k = [i, i + 1]) {
  u = rands(0.8, 1.2, 8, seed + k * 13);
  translate([path[k][0], path[k][1], path[k][2]]) for (j = [0 : 7]) rotate(j * 45 + seed * 7) translate([path[k][3] * u[j], 0, 0.05 * (u[j] - 1)]) cube(0.02, center = true);
}
// The same, from directions round the hut, each [direction, how far out, height, how thick].
function out(path) = [for (p = path) [p[1] * cos(p[0]), p[1] * sin(p[0]), p[2], p[3]]];
material("weathered-log") {
  // They lean and bend, and are as tall as the log floor or taller (commons-103668105 and commons-81749151).
  // The tallest, with a fist at its top and stumps of branches.
  trunk(out([[-79, 3.5, DOWN, 0.36], [-77, 3.3, -1.6, 0.31], [-73, 3.02, -0.9, 0.25], [-67, 2.84, -0.35, 0.28], [-66, 2.78, 0.2, 0.21], [-67.5, 2.75, 0.75, 0.2], [-68, 2.74, 1.05, 0.25], [-67, 2.72, 1.28, 0.13]]), 1);
  trunk(out([[-67, 2.75, 1.05, 0.14], [-62, 2.8, 1.2, 0.09], [-57, 2.84, 1.42, 0.06]]), 2);
  trunk(out([[-67, 2.84, -0.45, 0.16], [-60, 2.98, -0.25, 0.11], [-56, 3.05, -0.2, 0.08]]), 3);
  // Thick and sawn off flat, with a split, dead one leaning on it from the same root.
  trunk(out([[-19, 3.5, DOWN, 0.38], [-20, 3.25, -1.5, 0.3], [-22, 2.95, -0.8, 0.27], [-22.5, 2.8, -0.2, 0.24], [-22.5, 2.76, 0.5, 0.22]]), 4);
  trunk(out([[-27, 3.75, DOWN, 0.34], [-28, 3.6, -1.75, 0.27], [-26, 3.3, -0.9, 0.15], [-22, 3.02, -0.2, 0.05]]), 5);
  trunk(out([[-29, 3.65, -1.9, 0.18], [-33, 3.75, -1.3, 0.1], [-34, 3.7, -0.8, 0.04]]), 6);
  trunk(out([[-27, 3.65, -1.9, 0.18], [-22, 3.95, -1.5, 0.1], [-18, 4.15, -1.25, 0.05]]), 7);
  // A forked one: a fat foot, a knuckle, one arm up beside the wall and one long arm out over the slope.
  trunk(out([[29, 3.35, DOWN, 0.42], [28, 3.2, -1.5, 0.32], [24, 3, -0.9, 0.26], [22, 2.92, -0.4, 0.33], [23, 2.85, -0.05, 0.25], [25, 2.8, 0.45, 0.17], [25, 2.78, 0.66, 0.16]]), 8);
  trunk(out([[22, 2.95, -0.35, 0.24], [31, 3.15, -0.2, 0.19], [41, 3.45, -0.1, 0.16], [49, 3.85, 0.08, 0.13]]), 9);
  trunk(out([[17, 2.9, -0.4, 0.2], [13, 2.95, -0.25, 0.1]]), 10);
  // A short one at the end of the logs.
  trunk(out([[-112, 3.15, DOWN, 0.26], [-112, 2.95, -0.9, 0.19], [-113, 2.82, -0.1, 0.16], [-112, 2.8, 0.45, 0.14]]), 11);
  trunk(out([[-113, 2.85, -0.3, 0.12], [-119, 2.95, -0.2, 0.07]]), 12);
  trunk(out([[68, 3, DOWN, 0.28], [66, 2.8, -1, 0.22], [67, 2.6, -0.2, 0.2]]), 13);
}
// Posts under the middle, in the dark.
material("dark-timber") for (p = [[1.1, 0.9], [1.1, -0.9], [-0.2, 0]]) log([p[0], p[1], DOWN + 0.5], [p[0], p[1], -0.1], 0.14);
