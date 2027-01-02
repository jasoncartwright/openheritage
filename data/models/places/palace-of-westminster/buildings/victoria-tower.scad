use <openheritage-1.scad>

// Published: 98.5 m to the turrets' tips, and a flagstaff of 22.3 m above (Victoria Tower,
// Wikipedia). The walls and turrets stand where the laser survey has them, and the roof
// follows its heights. Storeys are scaled from Commons 150464407 (across the river) and
// 170897759 (from the gardens), the top from 201877867, and the entrance from 112946281.
// Overlap pieces of two materials: a gap between them leaves the hidden faces in.
WALL = 9.75;      // from the middle to the walls
DEEP = 9.05;      // and to the glass
TURRET = 9.35;    // and to the middle of each corner turret
T = 2.55;         // from the middle of a turret to its sides
SETBACK = 0.6;    // the west wall stands back behind its turrets
TOP = 98.5;
MAST = 22.3;

STONE = "pale-golden-stone";
TRIM = "smooth-buff-stone";
SHADE = "golden-stone";
GLASS = "leaded-panes";
GOLD = "gold-leaf";
IRON = "black-iron";

// Mouldings round the whole tower, and the three windows of each side.
CORNICES = [16.6, 24, 39.6, 45.6, 64.2, 70.3, 73.6];
BAYS = [-4.05, 0, 4.05];

module sides() for (a = [0 : 90 : 270]) rotate(a) translate([0, a == 270 ? SETBACK : 0, 0]) children();
module corners() for (a = [0 : 90 : 270]) rotate(a) translate([TURRET, TURRET, 0]) children();

// An outline drawn across and up, as thick as from `back` to `front` metres out from the middle.
module plate(back, front) translate([0, -back, 0]) rotate([90, 0, 0]) linear_extrude(front - back) children();
module block(x, z, w, h, back, front) translate([x - w / 2, -front, z]) cube([w, front - back, h]);
module lozenge(w, h) polygon([[0, -h / 2], [w / 2, 0], [0, h / 2], [-w / 2, 0]]);
module star(r) polygon([for (i = [0 : 7]) r * (i % 2 == 0 ? 1 : 0.55) * [cos(i * 45), sin(i * 45)]]);
module light(w, z, h, n = 2) translate([0, z]) arch("pointed", w, h, w * (n > 2 ? 0.56 : 0.85), $fn = n);
module octagon(r, h, top = -1) rotate(22.5) cylinder(r1 = r / cos(22.5), r2 = (top < 0 ? r : top) / cos(22.5), h = h, $fn = 8);

// A flower of two cones, on a pinnacle or a railing.
module fleuron(s) {
  cylinder(r1 = 0, r2 = 0.42 * s, h = 0.55 * s, $fn = 4);
  translate([0, 0, 0.55 * s]) cylinder(r1 = 0.42 * s, r2 = 0, h = 0.65 * s, $fn = 4);
}
module pinnacle(r, h) {
  rotate(45) cylinder(r = r, h = h * 0.45, $fn = 4);
  translate([0, 0, h * 0.42]) cylinder(r1 = r * 1.3, r2 = 0.03, h = h * 0.52, $fn = 4);
  translate([0, 0, h * 0.84]) fleuron(h * 0.14);
}

// ---- The walls ----

// A tall window in a deep arch. Its head has tracery, and a band of stone crosses its middle.
module window(low, high, hood) {
  tall = high - low;
  material(GLASS) block(0, low, 2.6, tall, DEEP - 0.3, DEEP + 0.05);
  material(TRIM) {
    plate(DEEP - 0.05, DEEP + 0.16) difference() {
      light(2.7, low, tall, 12);
      for (x = [-0.63, 0.63], z = [[0.03, 0.34], [0.41, 0.34]]) translate([x, 0]) light(1.05, low + tall * z[0], tall * z[1]);
      translate([0, low + tall * 0.88]) star(0.52);
      for (x = [-0.7, 0.7]) translate([x, low + tall * 0.79]) lozenge(0.5, 0.8);
    }
    for (x = [-0.63, 0.63]) block(x, low, 0.08, tall * 0.74, DEEP - 0.05, DEEP + 0.1);
    // The outer arch, and a hood that rises to a flower.
    plate(WALL - 0.1, WALL + 0.14) difference() { light(3.3, low, tall + 0.3, 12); light(2.9, low - 0.1, tall + 0.1, 12); }
  }
  if (hood) material(TRIM) {
    for (s = [-1, 1]) {
      bar([s * 1.7, -WALL - 0.12, high - 0.9], [s * 0.35, -WALL - 0.12, high + 0.75], 0.24);
      bar([s * 0.35, -WALL - 0.12, high + 0.75], [0, -WALL - 0.12, high + 2], 0.24);
    }
    translate([0, -WALL - 0.12, high + 1.9]) fleuron(1);
  }
}
LOWER = [25.6, 36.2];
UPPER = [47.2, 59.8];
ARCADES = [[40.7, 3.2], [65.3, 3.3]];

module wall(entrance) {
  material(STONE) plate(DEEP - 0.1, WALL) difference() {
    translate([-7.4, -0.8]) square([14.8, 74.5]);
    for (x = BAYS, z = [LOWER, UPPER]) translate([x, 0]) light(2.9, z[0], z[1] - z[0], 12);
    for (x = BAYS, i = [-1.5 : 1.5], z = ARCADES) translate([x + i * 0.83, 0]) light(0.55, z[0], z[1]);
    // Blind panels beside the windows, and tracery over their heads.
    for (x = [-6.15, -2.03, 2.03, 6.15], z = [LOWER, UPPER]) translate([x, 0])
      for (k = [0 : 2]) light(0.4, z[0] + 0.3 + k * 3.2, 2.8);
    for (x = [-6.15, 6.15], z = [UPPER]) translate([x, 0]) light(0.4, z[0] + 9.9, 2.8);
    for (i = [-5 : 5]) translate([i * 1.25, 0]) { translate([0, 71.95]) star(0.55); translate([0, 38.4]) lozenge(0.8, 1.1); }
    for (i = [-5.5 : 5.5]) translate([i * 1.15, 0]) translate([0, 62.9]) lozenge(0.6, 1.2);
    if (entrance) light(10.2, -1, 15.6, 16);
  }
  for (x = BAYS) translate([x, 0, 0]) { window(LOWER[0], LOWER[1], false); window(UPPER[0], UPPER[1], true); }
  // Shafts between the bays.
  material(TRIM) for (x = [-6.75, -2.5, -1.55, 1.55, 2.5, 6.75]) for (z = [[24, 39.6], [45.6, 64.2]])
    translate([x, -WALL + 0.05, z[0]]) cylinder(r = 0.17, h = z[1] - z[0], $fn = 4);
  // Kings and queens in niches, over the arch.
  for (i = [-4 : 4]) translate([i * 1.45, 0, 0]) {
    material(SHADE) plate(WALL - 0.02, WALL + 0.05) light(1, 17.8, 5.2);
    material(TRIM) {
      for (s = [-1, 1]) block(s * 0.62, 17.2, 0.16, 6.6, WALL - 0.05, WALL + 0.3);
      translate([0, -WALL - 0.2, 17.5]) cylinder(r1 = 0.1, r2 = 0.42, h = 0.9, $fn = 6);
      translate([0, -WALL - 0.22, 18.4]) cylinder(r1 = 0.3, r2 = 0.2, h = 1.75, $fn = 6);
      translate([0, -WALL - 0.22, 20.05]) sphere(r = 0.2, $fn = 6);
      translate([0, -WALL - 0.2, 21.3]) cylinder(r1 = 0.42, r2 = 0.04, h = 1.5, $fn = 6);
    }
  }
}

// The great arch, in three steps, with a round shield on each side.
module entrance() {
  material(STONE) plate(WALL - 3.2, WALL) difference() { light(10.4, -1, 15.8, 16); light(9.2, -1.1, 14.9, 16); }
  material(STONE) plate(WALL - 3.2, WALL - 0.45) difference() { light(9.3, -1, 15, 16); light(8.1, -1.1, 14.1, 16); }
  material(TRIM) {
    plate(WALL - 3.2, WALL - 0.9) difference() { light(8.2, -1, 14.2, 16); light(7.1, -1.1, 13.3, 16); }
    plate(WALL - 0.05, WALL + 0.2) difference() { light(10.8, 0, 15.1, 16); light(10.2, -0.1, 14.7, 16); }
    for (s = [-1, 1]) translate([s * 5.5, -WALL + 0.05, 14.1]) rotate([90, 0, 0]) { cylinder(r = 1.15, h = 0.22, $fn = 16); cylinder(r = 0.7, h = 0.36, $fn = 8); }
    translate([0, -WALL + 0.05, 14]) rotate([90, 0, 0]) cylinder(r1 = 0.8, r2 = 0.5, h = 0.6, $fn = 6);
  }
  material("dark-stone") plate(WALL - 3.3, WALL - 3.1) light(8, -1, 13.8, 16);
  material(GLASS) plate(WALL - 3.2, WALL - 3) for (x = [-1.2, 0, 1.2]) translate([x, 0]) light(1, 5, x == 0 ? 5.6 : 4.8);
  // Iron gates.
  material(IRON) {
    for (i = [-7 : 7]) block(i * 0.47, 0, 0.07, 4.4, WALL - 1.5, WALL - 1.43);
    for (z = [0.3, 2.3, 4]) block(0, z, 7.1, 0.12, WALL - 1.52, WALL - 1.41);
  }
  material(GOLD) for (i = [-3 : 3]) translate([i * 0.94, -WALL + 1.46, 4.35]) fleuron(0.5);
}

// The parapet: three pierced gables between rows of small openings.
module parapet() {
  material(STONE) plate(WALL - 0.35, WALL + 0.05) difference() {
    union() {
      translate([-7.2, 73.6]) square([14.4, 2.9]);
      for (x = BAYS) translate([x, 0]) polygon([[-1.35, 76.4], [1.35, 76.4], [1.15, 76.9], [0, 78.5], [-1.15, 76.9]]);
    }
    for (x = BAYS, i = [-1 : 1]) translate([x + i * 0.72, 0]) light(0.45, 74.2, i == 0 ? 2.5 : 2);
    for (x = [-6.4, -2.35, -1.7, 1.7, 2.35, 6.4]) translate([x, 0]) light(0.36, 74.2, 1.7);
  }
  material(TRIM) {
    for (x = BAYS, s = [-1, 1]) bar([x + s * 1.3, -WALL + 0.15, 76.5], [x, -WALL + 0.15, 78.55], 0.25);
    for (x = BAYS) translate([x, -WALL + 0.15, 78.4]) fleuron(0.9);
    for (x = [-5.9, -2.03, 2.03, 5.9]) translate([x, -WALL, 73]) pinnacle(0.27, 7);
    block(0, 76.35, 14.4, 0.2, WALL - 0.4, WALL + 0.12);
  }
}

// ---- The corner turrets ----

PANELS = [[1.8, 8.4], [9, 15.8], [25, 31.6], [32.2, 38.8], [46.6, 54.8], [55.4, 63.4], [74, 77.6]];  // two side by side
SMALL = [[17.6, 23], [40.6, 44.9], [65.1, 69.5]];

module turret() {
  material(STONE) translate([0, 0, -0.8]) octagon(T - 0.18, 79);
  material(STONE) for (b = [0 : 45 : 315]) rotate(b) plate(T - 0.3, T) difference() {
    translate([-T * tan(22.5), -0.8]) square([2 * T * tan(22.5), 79]);
    for (x = [-0.42, 0.42], z = concat(PANELS, SMALL)) translate([x, 0]) light(0.5, z[0], z[1] - z[0]);
  }
  material(TRIM) {
    translate([0, 0, -0.8]) octagon(T + 0.5, 1.9);
    translate([0, 0, 1.1]) octagon(T + 0.5, 0.5, T);
    for (z = concat(CORNICES, [78.2])) translate([0, 0, z]) { octagon(T + 0.28, 0.42); translate([0, 0, 0.4]) octagon(T + 0.28, 0.35, T); }
    // A slim shaft up each corner.
    for (b = [22.5 : 45 : 360]) rotate(b) translate([T / cos(22.5), 0, 0]) cylinder(r = 0.17, h = 79, $fn = 4);
  }
  // Two open lanterns, one on the other, and a crocketed cap.
  cage(78.6, 5.6, T - 0.15, 0.62);
  cage(85, 5, T - 0.75, 0.5);
  material(TRIM) for (b = [22.5 : 45 : 360]) rotate(b) translate([T / cos(22.5), 0, 83.4]) pinnacle(0.2, 3.6);
  material(STONE) {
    translate([0, 0, 90.2]) rotate(22.5) turned([[2, 0], [2, 0.5], [1.75, 1.6], [1, 2.9], [0.55, 4.4], [0.28, 6.3], [0.24, 6.9], [0, 7]], sides = 8);
  }
  material(TRIM) for (b = [22.5 : 45 : 360]) rotate(b) {
    for (p = [[1.8, 91], [1.35, 92.3], [0.72, 93.6], [0.42, 95]]) translate([p[0], 0, p[1]]) rotate([0, 50, 0]) fleuron(0.55);
  }
  material(GOLD) translate([0, 0, 96.9]) turned([[0.3, 0], [0.55, 0.35], [0.55, 0.6], [0.35, 0.7], [0.5, 1], [0.2, 1.4], [0, TOP - 96.9]], sides = 8);
}
// An open stage: eight posts and arched heads round a dark middle.
module cage(z, h, r, w) {
  material("shadow") translate([0, 0, z - 0.1]) octagon(r - 0.9, h);
  material(TRIM) {
    for (b = [0 : 45 : 315]) rotate(b) plate(r - 0.3, r) difference() {
      translate([-r * tan(22.5), z]) square([2 * r * tan(22.5), h]);
      for (s = [-1, 1]) translate([s * w * 0.62, 0]) light(w, z + 0.5, h - 1.4);
    }
    translate([0, 0, z + h - 0.35]) octagon(r + 0.22, 0.4);
  }
}

// ---- The roof ----

// A skirt of lead, then a gilt gallery and four iron legs that hold the flagstaff.
module roof() {
  material("lead") {
    translate([-8.8, -9.3, 73]) cube([18.1, 18.6, 1.9]);
    translate([0, 0, 74.9]) rotate(45) cylinder(r1 = 8.3 * sqrt(2), r2 = 5.3 * sqrt(2), h = 8.4, $fn = 4);
  }
  for (a = [0 : 90 : 270]) rotate(a) {
    material(IRON) {
      for (i = [-4 : 4]) bar([i * 1.5, -7.95 , 75.9], [i * 1.15, -5.35, 83.2], 0.14);
      block(0, 83.2, 10.8, 0.25, 5.1, 5.45);
      for (i = [-4 : 4]) block(i * 1.15, 83.3, 0.1, 3, 4.85, 4.95);
      bar([2.9, -2.9, 83.3], [0.35, -0.35, 95], 0.42);
      translate([5, -5, 83]) cylinder(r = 0.22, h = 4.8, $fn = 6);
    }
    material(GOLD) {
      for (z = [84.3, 86.2]) block(0, z, 10, 0.14, 4.82, 4.98);
      for (i = [-4 : 4]) translate([i * 1.15, -4.9, 86.3]) fleuron(0.8);
      for (i = [-3.5 : 3.5]) translate([i * 1.15, -4.9, 84.45]) plate(-0.04, 0.04) difference() { light(1.05, 0, 1.75); light(0.75, -0.1, 1.5); }
      for (i = [-4.5 : 4.5]) translate([i * 1.15, -5.35, 83.4]) fleuron(0.7);
      bar([2.9, -3.15, 83.5], [0.35, -0.6, 95], 0.16);
      translate([5, -5, 87.7]) fleuron(1.1);
    }
  }
  material(IRON) {
    translate([-2.9, -2.9, 83.2]) cube([5.8, 5.8, 1.8]);
    translate([0, 0, 85]) cylinder(r1 = 0.32, r2 = 0.16, h = TOP + MAST - 85.5, $fn = 10);
  }
  material(GOLD) {
    translate([0, 0, 94.6]) turned([[0.5, 0], [0.75, 0.4], [0.75, 0.7], [0.5, 0.8], [0.7, 1.3], [0.35, 1.9], [0.3, 2]], sides = 10);
    translate([0, 0, TOP + MAST - 0.45]) sphere(r = 0.45, $fn = 10);
  }
}

// What shows at the back of the panels, hollowed out behind the two arches.
module core() {
  low = -DEEP + 0.1;
  material(STONE) difference() {
    translate([low + SETBACK, low, -0.8]) cube([-2 * low - SETBACK, -2 * low, 74.6]);
    for (a = [0, 270]) rotate(a) translate([0, a == 270 ? SETBACK : 0, 0]) plate(WALL - 3.2, WALL) light(8.2, -1, 14.2, 16);
  }
  material("shadow") for (a = [0 : 90 : 270], x = BAYS, z = ARCADES) rotate(a) translate([0, a == 270 ? SETBACK : 0, 0])
    block(x, z[0] - 0.1, 3.3, z[1] + 0.2, DEEP - 0.5, DEEP + 0.05);
}

core();
for (a = [0 : 90 : 270]) rotate(a) translate([0, a == 270 ? SETBACK : 0, 0]) {
  // The arches are on the south and west. The Palace stands against the other two sides.
  wall(a % 270 == 0);
  if (a % 270 == 0) entrance();
  parapet();
  material(TRIM) for (z = CORNICES) { block(0, z, 15, 0.42, WALL - 0.1, WALL + 0.28); block(0, z - 0.25, 15, 0.3, WALL - 0.1, WALL + 0.12); }
}
corners() turret();
roof();
