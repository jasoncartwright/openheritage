use <openheritage-1.scad>

// Five fronts side by side, looking along +y from Derby Gate at the south to Richmond House at the north; x runs back from the
// street. The plan is from OpenStreetMap and the roofs are from the laser surveys of 2018 and 2020. The fronts are read from
// photographs, and the sides and backs are a guess.
STONE = "portland-stone";
CLAY = "red-sandstone";
RED = "dark-red-brick";
$fn = 12;
E = 53.9;
// On a front between two distances from the south: x from its left, seen from the street
module front(a, b, x = 0) stand([x, b], [x, a]) children();
module hole(x, z, wide, high, kind = "flat", sides = STONE, deep = 0.18, fill = "sash-window") translate([x, 0, z]) opening(kind, wide, high, depth = deep, fill = fill, sides = sides);
module frame(x, z, wide, high, w = 0.2, name = STONE) translate([x, 0, z]) material(name) { for (s = [-1, 1]) box([s * (wide / 2 + w / 2) - w / 2, -0.1, 0], [s * (wide / 2 + w / 2) + w / 2, 0.05, high + w]); box([-wide / 2, -0.1, high], [wide / 2, 0.05, high + w]); box([-wide / 2 - w - 0.1, -0.16, -0.16], [wide / 2 + w + 0.1, 0.05, 0]); }
module bars(from, to, list, out = 0.12, high = 0.28, name = STONE) for (z = list) material(name) box([from, -out, z - high], [to, 0.05, z]);

part("red-lion") {
  w = 5.9;
  openings() {
    material("pale-golden-stone") { box([0, 0, -1], [18, w, 14.2]); box([0.1, 0.05, 14], [0.9, w - 0.05, 16]); }
    front(0, w) { hole(w / 2, 11.1, 1.9, 2, sides = "pale-golden-stone"); hole(w / 2, 14.4, 1.5, 1.2, sides = "pale-golden-stone"); }
    stand([0, 0], [18, 0]) for (k = [0 : 4], r = [[4.4, 2], [7.7, 2], [11, 1.8]]) hole(1.8 + k * 3.5, r[0], 1.5, r[1], sides = "pale-golden-stone");
  }
  front(0, w) {
    // the pub front, then a bay through two floors, and a curved gable with a red lion
    material("black-boards") { box([-0.05, -0.35, 3.1], [w + 0.2, 0.05, 3.9]); for (x = [0.05, 1.7, 3.8, 5.45]) box([x, -0.3, -0.5], [x + 0.4, 0.05, 3.2]); box([0, -0.12, -0.5], [w, 0.05, 0.8]); }
    material("window-glass") box([0.3, -0.06, 0.8], [w - 0.3, 0.03, 3.1]);
    material("gold-paint") box([1.2, -0.38, 3.35], [w - 1.2, -0.33, 3.65]);
    material("hedge") for (k = [0 : 9]) translate([0.3 + k * 0.6, -0.4, 4]) sphere(r = 0.28, $fn = 6);
    translate([w / 2, 0, 0]) {
      b = [[-1.7, 0.1], [-1.7, -0.15], [-1, -0.75], [1, -0.75], [1.7, -0.15], [1.7, 0.1]];
      material("pale-golden-stone") for (z = [[3.9, 0.5], [6.6, 1.1], [9.7, 0.6]]) translate([0, 0, z[0]]) linear_extrude(z[1]) polygon(b);
      material("sash-window") for (z = [[4.4, 2.3], [7.7, 2.1]]) { for (x = [-0.95, 0.05]) translate([x, -0.7, z[0]]) cube([0.9, 0.1, z[1]]); }
      material("window-glass") for (z = [[4.4, 2.3], [7.7, 2.1]]) translate([0, 0, z[0]]) linear_extrude(z[1]) offset(delta = -0.1) polygon(b);
      material("pale-golden-stone") for (z = [[4.4, 2.3], [7.7, 2.1]]) { for (p = [b[1], b[2], b[3], b[4]]) translate([p[0], p[1] + 0.08, z[0]]) cylinder(r = 0.12, h = z[1], $fn = 6); box([-0.06, -0.78, z[0]], [0.06, -0.55, z[0] + z[1]]); }
      translate([0, -0.75, 10.2]) pediment(3.2, 0.6, "curved", "pale-golden-stone", out = 0.2, deep = 0.7);
      for (s = [-1, 1]) translate([s * 1.25, -0.2, 10.9]) column(2.4, 0.13, "ionic", "pale-golden-stone", sides = 8);
      translate([0, 0, 15.9]) material("pale-golden-stone") slab(0.6) polygon([[-2.9, 0], [-2.4, 0.5], [-1.9, 0.6], [-1.4, 1.2], [-1.1, 2.2], [-0.8, 2.7], [-0.4, 3.1], [0.4, 3.1], [0.8, 2.7], [1.1, 2.2], [1.4, 1.2], [1.9, 0.6], [2.4, 0.5], [2.9, 0]]);
      translate([0, 0, 16.5]) material("red-paint") slab(0.02, 0.16) polygon([[-0.5, 0], [-0.2, 0.1], [-0.1, 0.6], [0.15, 0.5], [0.2, 0], [0.5, 0], [0.45, 0.8], [0.5, 1.5], [0.15, 1.8], [-0.2, 1.7], [-0.25, 1.35], [-0.65, 1.3], [-0.3, 1.05], [-0.7, 0.75], [-0.3, 0.6]]);
    }
    bars(0, w, [10.9, 13.9, 16], name = "pale-golden-stone"); cornice([[0, 0], [w, 0]], 14.1, 0.3, 0.3, "pale-golden-stone");
  }
  material("slate") hull() { box([0.6, 0.1, 14.1], [17.9, w - 0.1, 14.2]); box([0.6, w / 2 - 0.1, 17.3], [16, w / 2 + 0.1, 17.4]); }
  translate([2, w - 0.6, 14]) chimney_stack([2.2, 1], 5.6, STONE, pots = 4); translate([8, 0.8, 14]) chimney_stack([2, 1], 4.5, STONE, pots = 4);
}

part("white-front") {
  a = 5.9; b = 16.8; w = b - a;
  openings() {
    material(STONE) box([0, a, -1], [13, b, 15]);
    front(a, b) for (k = [0 : 5]) { x = 1 + k * 1.78; hole(x, 4.6, 1, 2.6); hole(x, 8.3, 1.05, 1.9, "segmental"); hole(x, 11.4, 1, 1.9, "round"); }
  }
  front(a, b) {
    for (k = [0 : 5]) { x = 1 + k * 1.78; frame(x, 4.6, 1, 2.6, 0.14); if (k == 1 || k == 4) translate([x, 0, 7.4]) pediment(1.5, 0.4, "triangular", STONE, out = 0.2); translate([x, 0, 11.4]) material(STONE) slab(0.02, 0.12) difference() { arch("round", 1.4, 2.1); arch("round", 1, 1.9); } }
    for (x = [0, w / 2 - 0.15, w - 0.3]) material("dark-green-paint") box([x, -0.25, -0.5], [x + 0.3, 0.05, 3.5]);
    material("window-glass") box([0.3, -0.05, 0.6], [w - 0.3, 0.03, 3.3]);
    for (x = [0.5, w / 2 + 0.3]) material("dark-green-paint") hull() { box([x, -0.2, 3], [x + 4.4, -0.1, 3.1]); box([x, -1.5, 2.3], [x + 4.4, -1.45, 2.35]); }
    material(STONE) box([0, -0.9, 3.6], [w, 0.05, 4.1]); translate([0, 0, 4.1]) railings([[0.1, -0.8], [w - 0.1, -0.8]], 1, gap = 0.22, heads = "none");
    bars(0, w, [8.1, 11.1]); cornice([[0, 0], [w, 0]], 14.4, 0.5, 0.45, STONE, "brackets"); cornice([[0, 0], [w, 0]], 17, 0.25, 0.25, STONE);
    // the attic, a row of white windows in front of the slate
    material(STONE) box([0, 0.1, 14.9], [w, 0.5, 15.2]);
    for (k = [0 : 5]) { x = 1 + k * 1.78; material("white-paint") box([x - 0.65, 0.15, 15], [x + 0.65, 1.5, 16.9]); translate([x, 0.14, 15.35]) material("sash-window") slab(0.01, 0.03) translate([-0.45, 0]) square([0.9, 1.25]); }
  }
  material("slate") hull() { box([0.4, a, 14.9], [13, b, 15]); box([2.5, a, 19], [11.5, b, 19.1]); }
  translate([3, b - 0.6, 15]) chimney_stack([3, 1], 5, STONE, pots = 6);
}

part("number-53") {
  a = 16.8; b = 28.9; w = b - a; t = 4.6;
  // red brick and brown carved clay, with a tower on the left and a gable on the right
  openings() {
    material(RED) { box([0, a, -1], [13, b, 15.3]); box([0, b - t, 15], [4.6, b, 19]); }
    front(a, b) {
      translate([t / 2, 0, 0]) opening("round", 2.5, 3.8, depth = 1, fill = "door", sides = CLAY, ring = CLAY, ring_width = 0.75, proud = 0.25);
      translate([8.3, 0, 0.7]) opening("round", 4, 3.5, depth = 0.4, fill = "window-glass", sides = CLAY, ring = CLAY, ring_width = 0.45, proud = 0.15);
      for (x = [5.45, 11.15]) { hole(x, 1, 0.85, 1.9, sides = CLAY); for (z = [[5.7, 1.9], [9, 2.1], [12.3, 1.8]]) hole(x, z[0], 0.85, z[1], sides = CLAY, fill = "leaded-window"); }
      for (x = [1.75, 2.85, 6.95, 7.85, 8.85, 9.75]) { hole(x, 5.7, 0.78, 2.3, "round", CLAY, fill = "leaded-window"); hole(x, 9, 0.78, 2.6, "round", CLAY, fill = "leaded-window"); }
      for (x = [1.2, 2.3, 3.4, 6.95, 7.85, 8.85, 9.75]) hole(x, 12.3, 0.85, 2, "round", CLAY, fill = "leaded-window");
      for (x = [1.45, 2.3, 3.15]) hole(x, 16.3, 0.7, 1.6, sides = CLAY, fill = "leaded-window");
    }
  }
  front(a, b) {
    for (x = [0, 0.75, t - 0.75, t - 0.1, 6.2, 10.4, w - 0.3]) material(CLAY) box([x, -0.28, -0.5], [x + 0.35, 0.05, x < t ? 19 : 15.3]);
    bars(0, w, [5.3, 8.6, 11.95, 15.1], 0.3, 0.3, CLAY); bars(0, w, [4.6, 8.15, 11.3, 14.8], 0.14, 0.4, CLAY);
    cornice([[0, -0.1], [w, -0.1]], 15.5, 0.35, 0.35, CLAY); cornice([[0, 0], [t, 0]], 19.1, 0.3, 0.3, CLAY);
    translate([t / 2, 0, 3.7]) pediment(4, 2.1, "triangular", CLAY, out = 0.3);
    translate([8.3, 0, 15.4]) { material(CLAY) slab(0.5) polygon([[-3.4, 0], [-2.6, 0.5], [-2, 0.9], [0, 5], [2, 0.9], [2.6, 0.5], [3.4, 0]]); for (k = [-1 : 1]) translate([k * 0.7, 0, 0.7]) material("leaded-window") slab(0.01, 0.05) translate([-0.29, 0]) square([0.58, 1.6]); }
    translate([t / 2, 0, 19]) material(CLAY) slab(0.4) polygon([[-2.3, 0], [-2.3, 1], [-1.4, 0.5], [-0.8, 0.9], [-0.7, 1.7], [0, 2.6], [0.7, 1.7], [0.8, 0.9], [1.4, 0.5], [2.3, 1], [2.3, 0]]);
  }
  translate([2.3, b - t / 2, 19]) { material("slate") rotate(45) cylinder(r1 = 2.9, r2 = 1, h = 2.6, $fn = 4); material("maroon-paint") { translate([0, 0, 2.5]) cylinder(r = 0.85, h = 1.3, $fn = 8); translate([0, 0, 3.8]) cylinder(r1 = 1.05, r2 = 0.05, h = 3, $fn = 8); } }
  material("slate") hull() { box([0.5, a, 15.2], [12.9, b, 15.3]); box([4.5, a, 20.4], [11, b - 0.5, 20.5]); }
  translate([2.5, b - t - 0.7, 15.3]) chimney_stack([1.6, 0.9], 6.2, CLAY, pots = 4); translate([4, a + 0.7, 15.3]) chimney_stack([3.4, 1], 5.5, CLAY, pots = 5);
}

part("number-54") {
  a = 31.9; b = 46.7; w = b - a;
  // white stone at each end and red brick between, over a dark stone ground floor
  openings() {
    union() {
      material("grey-sandstone") box([0, a, -1], [15.6, b, 4.3]);
      material(STONE) { box([0, a, 4.3], [15.6, b, 15.6]); box([0, b - 4.2, 15], [4, b, 19.2]); }
      material(RED) box([-0.03, a + 3.1, 4.9], [0.5, b - 4.3, 11.2]);
    }
    front(a, b, -0.03) {
      hole(2.1, 0, 1.7, 3.2, "round", "grey-sandstone", 0.6, "black-iron"); for (x = [5.9, 8.2, 10.4]) hole(x, 0.7, 1.5, 2.8, sides = "grey-sandstone", fill = "window-glass");
      for (z = [[5.5, 2], [8.9, 1.9], [12.2, 1.6]]) hole(2.1, z[0], 1.1, z[1]);
      for (x = [5.9, 8.2, 10.4]) { hole(x, 5.5, 1.1, 1.9); hole(x, 8.8, 1.1, 1.8); translate([x, 0, 11.7]) opening("round", 1.8, 2.6, depth = 1, fill = "sash-window", sides = STONE); }
      for (z = [[8.3, 1.8], [11.6, 1.6]]) hole(13.4, z[0], 0.8, z[1]); hole(2.1, 16.1, 1.2, 1.7);
    }
  }
  front(a, b) {
    for (x = [0.5, 3.8, 4.8, 7.05, 9.3, 11.6]) translate([x, -0.45, 0.9]) column(2.9, 0.27, "doric", "grey-sandstone", sides = 12);
    material("grey-sandstone") { box([0, -0.8, 3.8], [12.2, 0.05, 4.3]); for (x = [0.5, 3.8, 4.8, 7.05, 9.3, 11.6]) box([x - 0.35, -0.8, -0.5], [x + 0.35, 0.05, 0.9]); }
    translate([2.1, -0.5, 4.3]) pediment(4.4, 1, "triangular", "grey-sandstone", out = 0.3, deep = 0.5);
    for (x = [2.1, 5.9, 8.2, 10.4]) {
      for (z = [5.5, 8.85], q = [0 : 3]) let (o = q % 2 == 0 ? 0.42 : 0.25) material(STONE) for (s = [-1, 1]) box([s * (0.55 + o / 2) - o / 2, -0.14, z + q * 0.5], [s * (0.55 + o / 2) + o / 2, 0.05, z + q * 0.5 + 0.44]);
      translate([x, 0, 7.5]) pediment(2, 0.55, x < 3 ? "curved" : "triangular", STONE, out = 0.3);
    }
    translate([2.1, 0, 10.85]) pediment(2, 0.55, "triangular", STONE, out = 0.3);
    for (x = [5.9, 8.2, 10.4]) translate([0, 0, 11.6]) railings([[x - 0.9, 0.05], [x + 0.9, 0.05]], 0.75, gap = 0.16, heads = "none");
    bars(4.4, 12.1, [11.5], 0.45, 0.35); cornice([[0, 0], [12.5, 0]], 15.7, 0.7, 0.6, STONE, "brackets");
    // a stone gable with a curved top on the left, windows in the roof, and a domed turret on the right
    for (x = [0.3, 1, 3.2, 3.9]) translate([x, -0.25, 15.8]) column(2.9, 0.24, "plain", STONE, sides = 10);
    cornice([[-0.1, 0], [4.3, 0]], 19.1, 0.4, 0.4, STONE);
    translate([2.1, 0.1, 19.1]) { material(STONE) slab(1) translate([-1.35, 0]) square([2.7, 1.5]); translate([0, 0, 0.75]) { material("shadow") slab(0.01, 0.05) circle(r = 0.42, $fn = 14); } translate([0, 0, 1.5]) pediment(3, 1.1, "curved", STONE, out = 0.35, deep = 0.8); }
    for (x = [5.9, 8.2, 10.4]) translate([x, 0.5, 16]) { material("white-paint") box([-0.7, 0, 0], [0.7, 2.5, 1.7]); translate([0, 0, 0.15]) material("sash-window") slab(0.01, 0.04) translate([-0.55, 0]) square([1.1, 1.4]); translate([0, 0, 1.7]) pediment(1.8, 0.5, "triangular", STONE, out = 0.2, deep = 2); }
  }
  translate([1.5, a + 1.4, 0]) {
    openings() { material(STONE) { translate([0, 0, -1]) rotate(22.5) cylinder(r = 1.75, h = 21, $fn = 8); } for (a = [-90, -45], z = [5.6, 8.9, 12.2, 16.4]) rotate(a) translate([0, -1.75 * cos(22.5), z]) opening("flat", 0.7, 1.9, depth = 0.2, fill = "sash-window", sides = STONE); }
    material(STONE) for (z = [4.3, 11.5, 15.7, 20]) translate([0, 0, z - 0.4]) cylinder(r1 = 1.8, r2 = 2.15, h = 0.4, $fn = 16);
    material("stained-grey-stone") { translate([0, 0, 20]) dome(1.8, 1.7, 20, 5); translate([0, 0, 21.5]) cylinder(r = 0.55, h = 0.3, $fn = 12); for (k = [0 : 5]) rotate(k * 60) translate([0.4, 0, 21.7]) cylinder(r = 0.09, h = 1.1, $fn = 6); translate([0, 0, 22.8]) dome(0.6, 0.5, 12, 3); translate([0, 0, 23.2]) cylinder(r1 = 0.12, r2 = 0.04, h = 1.3, $fn = 6); }
  }
  material("slate") hull() { box([0.5, a + 0.2, 15.5], [15.4, b - 0.1, 15.6]); box([3.2, a + 2, 21.5], [12.5, b - 1, 21.6]); }
  translate([2.8, b - 0.7, 15]) chimney_stack([3.4, 1], 7.2, "dark-red-brick", pots = 6);
}

part("number-85") {
  a = 46.7; b = E; w = b - a; top = 17.6;
  openings() {
    union() { material(STONE) box([0, a, -1], [14, b, 4.5]); material("yellow-brick") box([0, a, 4.5], [14, b, top]); }
    front(a, b) { for (x = [1.35, 3.5]) hole(x, 0.9, 1.25, 2.5); hole(5.8, 0, 1.2, 2.6, deep = 0.4, fill = "black-boards"); for (x = [1.35, 3.6, 5.85], r = [[5, 2.8], [9.2, 2.2], [13, 1.8]]) hole(x, r[0], 1.25, r[1], sides = "white-paint", deep = 0.1); }
    stand([14, b], [0, b]) for (x = [2, 5.5, 9, 12], r = [[0.9, 2.3], [5, 2.6], [9.2, 2.1], [13, 1.7]]) hole(x, r[0], 1.2, r[1], sides = "white-paint", deep = 0.1);
  }
  front(a, b) { for (x = [1.35, 3.6, 5.85], r = [[5, 2.8], [9.2, 2.2], [13, 1.8]]) frame(x, r[0], 1.25, r[1], 0.22, "white-paint"); bars(0, w, [3.7, 4.6], 0.2); bars(0, w, [8.7, 12.5], 0.1, 0.25, "stone"); bars(0, w, [16.6, top + 0.1], 0.1, 0.35, "white-paint"); material(STONE) box([4.9, -0.7, 2.9], [6.7, 0.05, 3.2]); railings([[0.1, -1.3], [4.8, -1.3]], 1.1); }
  material("lead") box([0.2, a + 0.2, top - 0.1], [14, b - 0.1, top + 0.1]);
  material("slate") hull() { box([2, a + 0.5, top], [13.5, b - 0.5, top + 0.1]); box([5, a + 2.5, 20.2], [11, b - 2.5, 20.3]); }
  translate([1.5, b - 0.6, top]) chimney_stack([2, 0.9], 1.8, "yellow-brick", pots = 3);
}
