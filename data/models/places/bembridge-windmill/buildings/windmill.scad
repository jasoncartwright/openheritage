// Bembridge Windmill. Lengths are in metres, x is east, y is north and zero is the middle of the tower.
// The tower's taper is from the laser survey of 2021. Ten photographs were fitted together on that taper, and every
// opening, both edges of the render, the cap and the sails were read from them. They agree to about 10 cm. The cap in
// the survey and the ticket hut beside the mill say which way is north, to about 4 degrees.

use <openheritage-1.scad>

STONE = "golden-rubble";
RENDER = "brown-render";
LICHEN = "orange-lichen";
DRESSED = "weathered-stone";
BOARDS = "silvered-timber";

BATTER = 0.157;        // how much the radius shrinks in each metre up
TOP = 9.15;            // top of the stonework, hidden in the cap
COAT = 0.05;           // thickness of the render
RENDERED = [117, 316]; // the render covers the south side, between these compass directions
function radius(z) = 4 - BATTER * z;

// compass direction, height of the sill, width, height
DOOR = [198, 0.14, 0.82, 1.86];
LOW = [123, 1.02, 0.64, 0.86];
UPPER = [[136, 6.4, 0.42, 0.55], [251, 6.37, 0.42, 0.55]];                       // in the render
PLAIN = [[79, 3.86, 0.42, 0.66], [319, 4.02, 0.42, 0.66], [22, 6.25, 0.42, 0.6]];  // in the bare stone

// The cap turned with the wind. It has faced this way in photographs since 2010.
CAP_AZ = 217;
SAIL_TURN = 34;        // how far the X of the sails is from upright
SAIL = 8.9;            // hub to tip

// stands what follows on the leaning wall, facing out towards a compass direction
module on_wall(az, z, out = 0) rotate(180 - az) translate([0, -radius(z) - out, z])
  multmatrix([[1, 0, 0, 0], [0, 1, BATTER, 0], [0, 0, 1, 0]]) children();

// an upright panel in the wall, from `front` to `front` + `deep` behind its face
module panel(front, deep) translate([0, front + deep, 0]) rotate([90, 0, 0]) linear_extrude(deep) children();

module shape(o, rise = 0) arch(rise > 0 ? "segmental" : "flat", o[2], o[3], rise);
module ring(o, rise, wide, sill = 0) difference() {
  translate([0, -sill]) arch(rise > 0 ? "segmental" : "flat", o[2] + 2 * wide, o[3] + wide + sill, rise * 1.2);
  shape(o, rise);
}

module holes() {
  on_wall(DOOR[0], DOOR[1]) panel(-0.4, 0.75) shape(DOOR, 0.24);
  on_wall(LOW[0], LOW[1]) panel(-0.4, 0.75) shape(LOW, 0.1);
  for (o = UPPER) on_wall(o[0], o[1]) panel(-0.4, 0.75) shape(o);
  for (o = PLAIN) on_wall(o[0], o[1]) panel(-0.4, 0.75) shape(o);
}

module sector(from, to, r) polygon(concat([[0, 0]], [for (i = [0 : 16]) let(a = from + (to - from) * i / 16) r * [sin(a), cos(a)]]));

module tower() {
  material(STONE) difference() {
    translate([0, 0, -0.65]) cylinder(h = TOP + 0.65, r1 = radius(-0.65), r2 = radius(TOP), $fn = 72);
    holes();
  }
  material(RENDER) difference() {
    intersection() {
      translate([0, 0, -0.6]) cylinder(h = TOP + 0.55, r1 = radius(-0.6) + COAT, r2 = radius(TOP - 0.05) + COAT, $fn = 72);
      translate([0, 0, -1]) linear_extrude(11) sector(RENDERED[0], RENDERED[1], 9);
    }
    translate([0, 0, -0.7]) cylinder(h = TOP + 0.75, r1 = radius(-0.7) - 0.03, r2 = radius(TOP + 0.05) - 0.03, $fn = 72);
    holes();
  }
  // the pale strip that the render stops against
  material("weathered-stone") for (az = RENDERED) hull() for (z = [-0.6, TOP - 0.05])
    on_wall(az, z, COAT) translate([-0.025, -0.012, 0]) cube([0.05, 0.08, 0.02]);
  uneven();
  lichen();
  door();
  low_window();
  for (o = UPPER) on_wall(o[0], o[1]) {
    material(DRESSED) panel(-COAT - 0.02, 0.3) ring(o, 0, 0.09, 0.08);
    light(o);
  }
  for (o = PLAIN) on_wall(o[0], o[1]) {
    material("dark-sandstone") translate([0, 0.05, -0.05]) cube([o[2] + 0.14, 0.24, 0.07], center = true);
    material("shadow") panel(0.3, 0.04) shape(o);
  }
}

// a small window set back in the wall, with one upright bar
module light(o) {
  material("window-glass") panel(0.22, 0.04) shape(o);
  material(BOARDS) panel(0.16, 0.06) {
    difference() { shape(o); translate([0, 0.05]) arch("flat", o[2] - 0.1, o[3] - 0.1); }
    translate([-0.02, 0]) square([0.04, o[3]]);
  }
}

// Stones that stand out a little from the rest, of all sizes and in rough rows, because the wall is uneven in every
// photograph. Which stone is where is made up.
module uneven() {
  count = 330;
  n = rands(0, 1, count * 7, 1700);
  function clear(az, z) = len([for (o = concat(PLAIN, [LOW])) if (abs(az - o[0]) < 9 && z > o[1] - 0.35 && z < o[1] + o[3] + 0.2) 1]) == 0;
  for (k = [0 : 2]) material(["golden-stone", "smooth-buff-stone", "weathered-sandstone"][k])
    for (i = [k : 3 : count - 1]) {
      r = [for (j = [0 : 6]) n[i * 7 + j]];
      z = 0.15 + floor(r[0] * 46) * 0.19 + r[1] * 0.05;
      wide = 0.16 + 0.42 * r[2] * r[2];
      high = 0.09 + 0.1 * r[3];
      room = 90 * wide / radius(z) / PI + 1;
      az = RENDERED[1] - 360 + room + r[4] * (RENDERED[0] - RENDERED[1] + 360 - 2 * room);
      if (clear(az, z)) on_wall(az, z) rotate([90, 0, 0]) linear_extrude(0.03 + 0.015 * r[5], scale = 0.8)
        polygon([[-wide / 2, high * 0.2], [-wide * 0.3, 0], [wide * 0.36, high * 0.05], [wide / 2, high * 0.35],
                 [wide * 0.42, high * 0.9], [wide * (0.3 - 0.4 * r[6]), high], [-wide * 0.45, high * 0.85]]);
    }
}

// Orange lichen on the render: a broad patch below the cap and a smaller one below the south-west window. Where the
// patches are comes from photographs, and each spot in them is made up.
module lichen() material(LICHEN) {
  spots(226, 8.2, 15, 0.9, 170, 31);
  spots(215, 8.75, 11, 0.25, 60, 32);
  spots(253, 5.7, 5, 0.55, 60, 33);
  spots(128, 5.3, 7, 0.8, 16, 34);
}

// `count` spots round a compass direction and a height, thinning out towards `wide` degrees and `high` metres away
module spots(az, z, wide, high, count, seed) {
  n = rands(0, 1, count * 5, seed);
  for (i = [0 : count - 1]) let(r = [for (j = [0 : 4]) n[i * 5 + j]], far = pow(r[0], 0.7), a = 360 * r[1], size = 0.03 + 0.14 * r[2] * r[2] * (1.2 - far))
    on_wall(az + wide * far * cos(a), z + high * far * sin(a), COAT) rotate([90, 0, 0]) rotate(360 * r[3])
      translate([0, 0, -0.01]) linear_extrude(0.018, scale = 0.7) scale([1, 0.5 + 0.5 * r[4]]) circle(size, $fn = 7);
}

module door() on_wall(DOOR[0], DOOR[1]) {
  material(DRESSED) {
    panel(-COAT - 0.03, 0.3) ring(DOOR, 0.24, 0.11);
    translate([0, 0.05, -0.2]) cube([0.9, 0.4, 0.4], center = true);
    // larger stones at the foot of the jambs
    for (b = [[-0.62, 0, 0.3], [-0.58, 0.31, 0.22], [0.41, 0, 0.26], [0.41, 0.27, 0.3], [0.41, 0.58, 0.2]])
      translate([b[0], -COAT - 0.025, b[1]]) cube([0.2, 0.2, b[2]]);
  }
  material("grey-boards") panel(0.02, 0.1) shape(DOOR, 0.24);
  material("dark-timber") for (i = [-3 : 2]) translate([i * 0.117 + 0.05, 0.014, 0.02]) cube([0.012, 0.02, 1.6]);
  material("black-iron") translate([-0.39, -0.01, 1.48]) cube([0.5, 0.04, 0.05]);
}

// the arched window at the edge of the render: glass in its head and boards below
module low_window() on_wall(LOW[0], LOW[1]) {
  material(DRESSED) panel(-COAT - 0.02, 0.3) ring(LOW, 0.1, 0.1, 0.08);
  material("window-glass") panel(0.22, 0.04) shape(LOW, 0.1);
  material("dark-timber") {
    for (i = [-2 : 2]) translate([i * 0.126 - 0.058, 0.17, 0]) cube([0.116, 0.04, 0.6]);
    for (i = [-1 : 1]) translate([i * 0.16 - 0.015, 0.17, 0.6]) cube([0.03, 0.04, 0.24]);
  }
}

// ---- The cap. Its front looks along minus y.

REAR = [2.87, 3.55, 9.25];  // outer corner of the eaves at the back
SIDE = [2.7, -1.3, 9.45];   // where the side turns in towards the front
FRONT = [1.4, -2.8, 9.72];
RIDGE_BACK = [0, 2.4, 11.8];
RIDGE_TURN = [0, -1.1, 11.8];
RIDGE_FRONT = [0, -2.05, 11.82];
function left(p) = [-p[0], p[1], p[2]];
function low(p, z) = [p[0], p[1], z];

// overlapping boards on a slope, from the edge a, b at the bottom to the edge d, c at the top
module laps(a, b, c, d, rows, lift = 0.045) {
  n = cross(b - a, (c + d) / 2 - a) / norm(cross(b - a, (c + d) / 2 - a));
  for (i = [0 : rows - 1]) let(s = i / rows, t = (i + 1) / rows, p = a + (d - a) * s, q = b + (c - b) * s,
                               r = b + (c - b) * t, u = a + (d - a) * t)
    hull() polyhedron([p + n * lift, q + n * lift, r + n * 0.008, u + n * 0.008, p - n * 0.02, q - n * 0.02, r - n * 0.02, u - n * 0.02],
                      [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]);
}

module cap() {
  // the dark inside, and the timbers under the eaves at the back
  material("black-boards") {
    hull() polyhedron([for (p = [REAR, left(REAR), SIDE, left(SIDE), FRONT, left(FRONT), RIDGE_BACK, RIDGE_FRONT]) [p[0] * 0.92, p[1] * 0.92, p[2] - 0.16]],
                      [[0, 1, 6], [0, 2, 4], [1, 3, 5], [4, 5, 7]]);
    translate([0, 0, 9.08]) linear_extrude(0.25) polygon([for (p = [SIDE, FRONT, left(FRONT), left(SIDE), left(REAR), REAR]) [p[0] * 0.97, p[1] * 0.97]]);
  }
  material("dark-timber") {
    translate([0, 0, 8.86]) difference() {
      cylinder(h = 0.25, r = 2.72, $fn = 48);
      translate([0, 0, -0.1]) cylinder(h = 0.5, r = 2.5, $fn = 48);
    }
    for (x = [-1.1, 1.1]) translate([x - 0.11, 1.9, 8.84]) cube([0.22, 1.6, 0.26]);
    translate([-1.3, 3.1, 8.62]) cube([2.6, 0.24, 0.24]);
    for (x = [-2.2, 0, 2.2]) translate([x - 0.06, 2.4, 8.98]) cube([0.12, 1.05, 0.14]);
  }
  material(BOARDS) {
    laps(SIDE, REAR, RIDGE_BACK, RIDGE_TURN, 18);
    laps(left(REAR), left(SIDE), RIDGE_TURN, RIDGE_BACK, 18);
    laps(FRONT, SIDE, RIDGE_TURN, RIDGE_FRONT, 16);
    laps(left(SIDE), left(FRONT), RIDGE_FRONT, RIDGE_TURN, 16);
    laps(left(FRONT), FRONT, RIDGE_FRONT, RIDGE_FRONT, 12);
    laps(REAR, left(REAR), RIDGE_BACK, RIDGE_BACK, 16);
    // upright boards below the eaves, deep at the front and narrow at the back
    laps(low(SIDE, 9.08), low(REAR, 9.1), REAR, SIDE, 2);
    laps(low(left(REAR), 9.1), low(left(SIDE), 9.08), left(SIDE), left(REAR), 2);
    laps(low(FRONT, 8.92), low(SIDE, 9.08), SIDE, FRONT, 4);
    laps(low(left(SIDE), 9.08), low(left(FRONT), 8.92), left(FRONT), left(SIDE), 4);
    laps(low(left(FRONT), 8.92), low(FRONT, 8.92), FRONT, left(FRONT), 4);
    translate([-2.87, 3.5, 9.08]) cube([5.74, 0.09, 0.2]);
  }
  // boards over the joints
  material("grey-boards") {
    for (s = [1, -1]) {
      m = [s, 1, 1];
      bar([for (i = [0 : 2]) RIDGE_TURN[i] * m[i]], [for (i = [0 : 2]) SIDE[i] * m[i]], 0.16);
      bar([for (i = [0 : 2]) RIDGE_FRONT[i] * m[i]], [for (i = [0 : 2]) FRONT[i] * m[i]], 0.13);
      bar([for (i = [0 : 2]) RIDGE_BACK[i] * m[i]], [for (i = [0 : 2]) REAR[i] * m[i]], 0.13);
      bar([s * 1.42, -2.84, 8.92], [s * 1.42, -2.84, 9.74], 0.11);
      bar([s * 2.73, -1.32, 9.08], [s * 2.73, -1.32, 9.47], 0.11);
    }
    bar(RIDGE_FRONT, RIDGE_BACK, 0.13);
  }
  skylight();
  // the small window in the front
  translate([-0.27, -2.42, 10.72]) rotate([-19, 0, 0]) {
    material("window-glass") cube([0.54, 0.06, 0.36]);
    material("grey-boards") for (x = [-0.05, 0.245, 0.54]) translate([x, -0.03, -0.04]) cube([0.05, 0.08, 0.44]);
  }
  wheel();
  material("black-iron") {
    bar([0, 2.4, 11.72], [0, 2.4, 13], 0.045);
    translate([0, 2.4, 12.68]) rotate([90, 0, 0]) linear_extrude(0.03)
      polygon([[0, 0], [0.62, 0.02], [0.42, 0.16], [0.62, 0.3], [0, 0.3]]);
  }
}

// two panes in the boards at the back
module skylight() {
  slope = atan2(RIDGE_BACK[2] - REAR[2], REAR[1] - RIDGE_BACK[1]);
  translate([-0.2, REAR[1], REAR[2]]) rotate([90 - slope, 0, 0]) translate([0, 0, 0.45]) {
    material("window-glass") cube([1.05, 0.09, 0.62]);
    material("grey-boards") for (x = [-0.03, 0.5, 1.03]) translate([x, 0, -0.03]) cube([0.05, 0.12, 0.68]);
  }
}

// the chain wheel that turned the cap
module wheel() translate([-0.4, 4.05, 8.95]) rotate([90, 0, 0]) material("grey-boards") {
  difference() {
    cylinder(h = 0.14, r = 0.98, center = true, $fn = 32);
    cylinder(h = 1, r = 0.84, center = true, $fn = 32);
  }
  for (a = [0 : 60 : 300]) rotate(a + 12) translate([0.45, 0, 0]) cube([0.86, 0.08, 0.08], center = true);
  translate([0, 0, 0.45]) cylinder(h = 1.3, r = 0.1, center = true, $fn = 12);
}

// ---- One sail, upright. Seen from the front, its lattice is on the right of its stock.
HEEL = 1.3;
WIDE = 1.36;
BARS = 18;
function weather(r) = 21 - 11 * (r - HEEL) / (SAIL - HEEL);  // the twist of the lattice
function spot(w, r) = [w * cos(weather(r)), w * sin(weather(r)), r];

module sail() {
  material(BOARDS) {
    translate([-0.14, -0.02, 0]) cube([0.28, 0.26, 4.7]);
    translate([-0.08, -0.16, 0.25]) cube([0.16, 0.16, SAIL - 0.25]);
    hull() for (r = [HEEL, SAIL]) rotate(weather(r)) translate([-0.27, -0.19, r - 0.01]) cube([0.3, 0.035, 0.02]);
    for (i = [0 : BARS]) let(r = HEEL + i * (SAIL - HEEL - 0.04) / BARS) bar(spot(0, r), spot(WIDE + 0.03, r), 0.05);
    for (w = [1 : 3], i = [0 : 3]) let(d = (SAIL - HEEL) / 4)
      bar(spot(w * WIDE / 3, HEEL + i * d), spot(w * WIDE / 3, HEEL + (i + 1) * d), 0.045);
  }
}

tower();
rotate(180 - CAP_AZ) {
  cap();
  translate([0, -3.32, 10.48]) rotate([-8, 0, 0]) {
    material("black-iron") rotate([90, 0, 0]) {
      cylinder(h = 0.56, r = 0.3, center = true, $fn = 8);
      translate([0, 0, -1]) cylinder(h = 2, r = 0.2, center = true, $fn = 12);
    }
    for (a = [0 : 90 : 270]) rotate([0, a + SAIL_TURN, 0]) sail();
  }
}
