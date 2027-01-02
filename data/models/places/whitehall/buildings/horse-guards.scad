use <openheritage-1.scad>

// x runs from the parade ground to Whitehall and y north along the front. Zero is under the middle of the clock tower, at
// the level of the parade ground. The plan, the eaves and the roofs are from the laser survey of 2020 and OpenStreetMap.
// The levels of the windows and bands are read from photographs, with the eaves as the ruler.
STONE = "portland-stone";
$fn = 8;
BAND = 6.1; // top of the ground floor
ATTIC = 14.1; // top of the main cornice
EAVES = 17.7; // of the four square corner towers
END = 13.8; // eaves of the two pavilions at the ends
LINK = 13.2; // of the ranges between them
WING = 11.6; // of the wings beside Whitehall

// Puts what follows on a wall, facing minus y: the wall looks west, east, north or south
module west(x, y) translate([x, y, 0]) rotate([0, 0, -90]) children();
module east(x, y) translate([x, y, 0]) rotate([0, 0, 90]) children();
module north(x, y) translate([x, y, 0]) rotate([0, 0, 180]) children();
module south(x, y) translate([x, y, 0]) children();
module up(z) translate([0, 0, z]) children();

// Windows. Each has what is cut from the wall, in cut_, and what is put on it
module plain(z, high = 2.35, wide = 1.25, panes = [3, 2]) up(z) sash_window(wide, high, panes = panes, depth = 0.25, sides = STONE, ring = STONE, ring_width = 0.2, proud = 0.07, sill = STONE);
module square(z) plain(z, 1.05, 1.2, [2, 1]);
module cut_arch(z = 0.9) up(z) opening("round", 2, 3.1, depth = 0.22, fill = STONE, sides = STONE);
module arch_window(z = 0.9) up(z + 0.75) translate([0, 0.2, 0]) sash_window(1.3, 1.95, panes = [3, 2], kind = "round", fan = 3, ring = STONE, ring_width = 0.12, sill = STONE);
module hood(z, kind = "triangular") up(z) {
  material(STONE) box([-0.95, -0.25, 0], [0.95, 0.05, 0.22]);
  up(0.22) pediment(2.05, 0.55, kind, STONE, out = 0.3, deep = 0.05);
}
module rail(z, wide) up(z) balustrade([[-wide / 2, -0.1], [wide / 2, -0.1]], 0.8, STONE, 0.5, wide);
// A window of three lights under an arch, as Palladio drew them
module cut_venetian(z, wide = 4, high = 5.7) up(z) opening("round", wide, high, depth = 0.3, fill = STONE, sides = STONE);
module venetian(z) up(z) translate([0, 0.28, 0]) {
  up(0.25) sash_window(1.45, 3.5, panes = [4, 2], kind = "round", fan = 4, ring = STONE, ring_width = 0.14, proud = 0.1);
  for (side = [-1, 1]) {
    translate([side * 1.38, 0, 0.25]) sash_window(0.6, 2.45, panes = [1, 3]);
    for (at = [0.92, 1.8]) translate([side * at, 0, 0]) pilaster(0.24, 2.85, "ionic", STONE, 0.16);
    material(STONE) box([side * 1.36 - 0.62, -0.26, 2.85], [side * 1.36 + 0.62, 0.05, 3.15]);
  }
  rail(-0.6, 3.5);
}
// An arched recess with one window in it, under its own hood
module niche(z, kind = "triangular") up(z) translate([0, 0.28, 0]) {
  up(0.1) sash_window(1.3, 2.5, panes = [3, 2], ring = STONE, ring_width = 0.18, proud = 0.08, sill = STONE);
  hood(2.8, kind);
}
module passage() {
  opening("round", 3.4, 4.35, depth = 40, sides = STONE);
  for (side = [-1, 1]) translate([side * 3.45, 0, 0]) opening("round", 1.5, 3.5, depth = 40, sides = STONE);
}

// A low pyramid of slates
module pyramid(low, high, z, top, roof = "slate") material(roof) hull() {
  box([low[0], low[1], z - 0.05], [high[0], high[1], z]);
  translate([(low[0] + high[0]) / 2, (low[1] + high[1]) / 2, top]) box([-0.3, -0.3, -0.02], [0.3, 0.3, 0]);
}
module around(low, high, top, out, high_, kind = "brackets") cornice([[low[0], low[1]], [high[0], low[1]], [high[0], high[1]], [low[0], high[1]]], top, out, high_, STONE, kind, closed = true);
module stack(x, y, z, size = [1.1, 0.7], high = 3) translate([x, y, z]) chimney_stack(size, high, stone = STONE, cap = "slab", pots = 2, pot_height = 0.35);

// ---- The middle, with its clock and its arches ----
function corner(s) = [[-12.8, s > 0 ? 9.5 : -16.6], [-5.4, s > 0 ? 16.6 : -9.5]];
function inner(s) = [[9.4, s > 0 ? 9.4 : -15.5], [16.5, s > 0 ? 15.5 : -9.4]];
part("middle") {
  openings() {
    material(STONE) {
      box([-10.6, -9.6, -0.5], [9.7, 9.6, ATTIC + 0.1]);
      box([-11.4, -5.25, -0.5], [0, 5.25, ATTIC + 0.1]);
      box([0, -6.15, -0.5], [12.2, 6.15, ATTIC - 0.3]);
      for (s = [-1, 1]) {
        box([-6, s > 0 ? 9 : -15.3, -0.5], [10, s > 0 ? 15.3 : -9, ATTIC]);
        box([corner(s)[0][0], corner(s)[0][1], -0.5], [corner(s)[1][0], corner(s)[1][1], EAVES]);
        box([inner(s)[0][0], inner(s)[0][1], -0.5], [inner(s)[1][0], inner(s)[1][1], EAVES]);
      }
    }
    // to the parade ground
    west(-11.4, 0) { passage(); cut_venetian(6.2); }
    for (s = [-1, 1]) {
      west(-11.4, s * 3.55) { plain(6.55); square(10.6); }
      west(-10.6, s * 7.4) { plain(6.55); square(10.6); cut_arch(); }
      west(-12.8, s * 13.05) { cut_venetian(6.2); cut_arch(); square(15); }
    }
    // to Whitehall
    east(12.2, 0) { up(6.2) opening("round", 2.7, 5.3, depth = 0.3, fill = STONE, sides = STONE); square(11.8); }
    for (s = [-1, 1]) {
      east(12.2, s * 3.6) { plain(6.55); square(11.5); }
      east(9.7, s * 7.75) { plain(6.55); square(11); cut_arch(); }
      east(16.5, s * 12.45) { up(6.2) opening("round", 2.7, 4.9, depth = 0.3, fill = STONE, sides = STONE); square(11.8); square(15); cut_arch(); }
      // the towers towards the court and the sides
      if (s > 0) { south(13, 9.4) { plain(6.55); square(11.8); square(15); cut_arch(); } north(13, 15.5) { square(11.8); square(15); } north(-9.1, 16.6) square(15); south(-9.1, 9.5) square(15); }
      else { north(13, -9.4) { plain(6.55); square(11.8); square(15); cut_arch(); } south(13, -15.5) { square(11.8); square(15); } south(-9.1, -16.6) square(15); north(-9.1, -9.5) square(15); }
    }
  }
  west(-11.4, 0) venetian(6.2);
  for (s = [-1, 1]) {
    west(-11.4, s * 3.55) hood(9.1);
    west(-10.6, s * 7.4) { hood(9.1); arch_window(); }
    west(-12.8, s * 13.05) { venetian(6.2); arch_window(); }
    east(12.2, s * 3.6) { hood(9.1, "triangular"); rail(5.6, 1.7); }
    east(9.7, s * 7.75) arch_window();
    east(16.5, s * 12.45) { niche(6.35); arch_window(); }
    if (s > 0) south(13, 9.4) arch_window(); else north(13, -9.4) arch_window();
  }
  east(12.2, 0) { niche(6.35); rail(5.6, 1.9); }
  // the bands over the ground floor, the cornices, and the pediment with the royal arms
  for (b = [[0.5, 0.12], [BAND, 0.16]]) {
    cornice([[-10.6, 9.5], [-10.6, 5.25], [-11.4, 5.25], [-11.4, 1.75]], b[0], b[1], 0.35, STONE, "plain");
    cornice([[-11.4, -1.75], [-11.4, -5.25], [-10.6, -5.25], [-10.6, -9.5]], b[0], b[1], 0.35, STONE, "plain");
    for (s = [-1, 1]) { around(corner(s)[0], corner(s)[1], b[0], b[1], 0.35, "plain"); around(inner(s)[0], inner(s)[1], b[0], b[1], 0.35, "plain"); }
  }
  cornice([[-11.4, 1.75], [-11.4, -1.75]], BAND, 0.16, 0.35, STONE, "plain");
  cornice([[9.7, -9.4], [9.7, -6.15], [12.2, -6.15], [12.2, 6.15], [9.7, 6.15], [9.7, 9.4]], BAND, 0.16, 0.35, STONE, "plain");
  cornice([[-10.6, 9.5], [-10.6, 5.25], [-11.4, 5.25], [-11.4, -5.25], [-10.6, -5.25], [-10.6, -9.5]], ATTIC, 0.55, 0.65, STONE, "dentils");
  cornice([[9.7, -9.4], [9.7, -6.15]], ATTIC, 0.5, 0.6, STONE, "dentils");
  cornice([[9.7, 6.15], [9.7, 9.4]], ATTIC, 0.5, 0.6, STONE, "dentils");
  east(12.2, 0) {
    translate([0, 0, 0]) cornice([[-6.15, 0], [6.15, 0]], ATTIC - 0.3, 0.5, 0.5, STONE, "dentils");
    up(ATTIC - 0.3) pediment(13.1, 2.5, "triangular", STONE, out = 0.5, deep = 2.4);
    up(ATTIC - 0.1) material("carved-stone") {
      translate([0, -0.1, 0.85]) scale([0.62, 0.3, 0.8]) sphere(r = 1, $fn = 10);
      translate([0, -0.15, 1.72]) scale([0.34, 0.25, 0.3]) sphere(r = 1, $fn = 8);
      for (s = [-1, 1]) {
        hull() { translate([s * 0.95, -0.1, 0.85]) sphere(r = 0.24, $fn = 8); translate([s * 1.9, -0.1, 0.4]) sphere(r = 0.28, $fn = 8); }
        translate([s * 0.85, -0.12, 1.3]) sphere(r = 0.24, $fn = 8);
        hull() { translate([s * 1.95, -0.1, 0.35]) sphere(r = 0.16, $fn = 6); translate([s * 2.7, -0.1, 0.12]) sphere(r = 0.09, $fn = 6); }
      }
    }
  }
  for (s = [-1, 1]) {
    for (c = [corner(s), inner(s)]) {
      around(c[0], c[1], ATTIC, 0.45, 0.55);
      around(c[0], c[1], EAVES, 0.5, 0.5);
      pyramid([c[0][0] - 0.45, c[0][1] - 0.45], [c[1][0] + 0.45, c[1][1] + 0.45], EAVES, 19.4);
      translate([(c[0][0] + c[1][0]) / 2, (c[0][1] + c[1][1]) / 2, 19.3]) material(STONE) turned([[0.35, 0], [0.35, 0.35], [0.15, 0.45], [0.3, 0.75], [0.1, 1.05], [0, 1.3]], 8);
    }
    stack(-4.6, s * 12.5, ATTIC, [0.8, 2.2], 5.3);
    stack(8.2, s * 12.5, ATTIC, [0.8, 2.2], 5.3);
    stack(-8.6, s * 6.4, ATTIC, [0.75, 1.3], 5.4);
    stack(3.6, s * 6.4, ATTIC, [0.75, 1.3], 5.4);
  }
  // parapets
  up(ATTIC) {
    balustrade([[-10.45, 9.5], [-10.45, 5.25], [-11.2, 5.25], [-11.2, -5.25], [-10.45, -5.25], [-10.45, -9.5]], 1.15, STONE, 0.5, 3.4);
    for (s = [-1, 1]) balustrade([[9.5, s * 9.4], [9.5, s * 6.3]], 1.15, STONE, 0.5, 3);
  }
  material("lead") hull() { box([-10, -9.3, ATTIC - 0.1], [9.2, 9.3, ATTIC + 0.15]); box([-6, -5, ATTIC], [7, 5, ATTIC + 1.2]); }
  for (s = [-1, 1]) material("lead") box([-5.3, min(s * 9.3, s * 15.2), ATTIC - 0.05], [9.3, max(s * 9.3, s * 15.2), ATTIC + 0.08]);
  // the two flagpoles on the front
  for (s = [-1, 1]) material("white-paint") translate([-9.6, s * 4.2, ATTIC]) cylinder(r1 = 0.1, r2 = 0.05, h = 9, $fn = 8);
  // the floor of the three passages
  material("setts") box([-11.3, -4.3, -0.4], [12.1, 4.3, 0.06]);
}

// ---- The clock tower ----
// An octagon whose four main sides are wider. `half` is from the middle to a main side, `wide` half the width of that side
module octagon(half, wide, low, high, top = 1) translate([0, 0, low]) linear_extrude(high - low, scale = top)
  polygon([[half, -wide], [half, wide], [wide, half], [-wide, half], [-half, wide], [-half, -wide], [-wide, -half], [wide, -half]]);
DIAL = 21.05; // height of the middle of the clock
module dial(face) translate([0, 0, DIAL]) {
  material(STONE) rotate([90, 0, 0]) { cylinder(r = 1.32, h = 0.07, $fn = 20); cylinder(r = 0.78, h = 0.1, $fn = 32); }
  material(face) {
    for (r = [1.27, 0.84]) rotate([90, 0, 0]) difference() { cylinder(r = r, h = 0.1, $fn = 20); translate([0, 0, -1]) cylinder(r = r - 0.05, h = 3, $fn = 20); }
    for (n = [1 : 12]) rotate([0, n * 30, 0]) {
      many = [0, 1, 2, 3, 3, 2, 3, 4, 5, 3, 2, 3, 4][n];
      for (k = [0 : many - 1]) box([(k - (many - 1) / 2) * 0.085 - 0.02, -0.1, 0.9], [(k - (many - 1) / 2) * 0.085 + 0.02, -0.06, 1.18]);
    }
  }
  // the dark patch by the two
  material("blackened-stone") rotate([0, 60, 0]) translate([0, -0.075, 1.04]) rotate([90, 0, 0]) cylinder(r = 0.2, h = 0.012, $fn = 12);
  clock_hands() {
    material(face) clock_hand(0.78, 0.13, 0.2, tip = 0.03, out = 0.13, thick = 0.02);
    material(face) clock_hand(1.15, 0.08, 0.3, tip = 0.02, out = 0.17, thick = 0.02);
  }
}
part("clock-tower") {
  material(STONE) {
    octagon(3.75, 1.95, ATTIC - 0.3, 18.5);
    octagon(3.95, 2.05, 18.5, 18.85);
    octagon(3.5, 1.85, 18.85, 23.6);
    octagon(3.75, 1.95, 23.4, 23.75);
    octagon(3.95, 2.1, 23.75, 24.05);
    octagon(1.95, 0.9, 26.6, 27.3);
    octagon(1.85, 0.85, 29.3, 29.75);
    octagon(2.1, 1, 29.75, 30);
    // the eight piers of the open lantern
    for (a = [22.5 : 45 : 360]) rotate([0, 0, a]) translate([1.78, 0, 27.2]) box([-0.3, -0.28, 0], [0.16, 0.28, 2.3]);
  }
  for (s = [[3.75, 0], [3.5, 1]]) for (a = [0 : 90 : 270]) rotate([0, 0, a]) {
    if (s[1] == 0) translate([0, -s[0], 15.9]) sash_window(2, 1.05, panes = [4, 1], kind = "round", ring = STONE, ring_width = 0.2, proud = 0.08);
  }
  for (a = [45 : 90 : 315]) rotate([0, 0, a]) translate([0, -(3.5 + 1.85) / sqrt(2) - 0.01, 20.2]) round_window(0.95, 1.5, bars = "cross", ring = STONE, ring_width = 0.14);
  // the bell-shaped roof, and the little one over the lantern
  material("weathered-lead") {
    for (k = [0 : 7]) octagon(3.7 * sqrt(1 - pow(k / 9.3, 2)), 1.9 * sqrt(1 - pow(k / 9.3, 2)), 24.05 + k * 0.33, 24.05 + (k + 1) * 0.33 + 0.01, sqrt((1 - pow((k + 1) / 9.3, 2)) / (1 - pow(k / 9.3, 2))));
    for (k = [0 : 4]) octagon(2 * sqrt(1 - pow(k / 5.2, 2)), 0.95 * sqrt(1 - pow(k / 5.2, 2)), 30 + k * 0.25, 30 + (k + 1) * 0.25 + 0.01, sqrt((1 - pow((k + 1) / 5.2, 2)) / (1 - pow(k / 5.2, 2))));
  }
  material("gilding") {
    translate([0, 0, 31.1]) turned([[0.16, 0], [0.16, 0.2], [0.32, 0.5], [0.32, 0.75], [0.1, 1.05], [0.05, 1.15], [0.04, 2.6], [0, 2.65]], 12);
    for (z = [33, 33.35]) bar([-0.9, 0, z], [0.9, 0, z + 0.12], 0.07);
    box([0.2, -0.03, 33], [1, 0.03, 33.45]);
  }
  west(-3.5, 0) dial("gilding");
  east(3.5, 0) dial("gilding");
}

// ---- The ranges on both sides, and the pavilions at their ends. Drawn to the north, and turned over for the south ----
module side(s) {
  low = 15.4; far = 33.9; end = 47;
  openings() {
    material(STONE) {
      box([1.7, min(s * low, s * (far + 0.2)), -0.5], [16.6, max(s * low, s * (far + 0.2)), LINK]);
      box([-9, min(s * low, s * far), -0.5], [2, max(s * low, s * far), 5.55]);
      box([-10.8, min(s * far, s * end), -0.5], [5.7, max(s * far, s * end), END]);
      box([16.4, min(s * low, s * 33.4), -0.5], [25.7, max(s * low, s * 33.4), 9.9]);
      box([25.6, min(s * low, s * 41.5), -0.5], [37.6, max(s * low, s * 41.5), WING]);
    }
    for (k = [0 : 3]) {
      west(1.7, s * (19.2 + k * 4)) { plain(6.3, 1.9); plain(10, 1.7); }
      if (k != 2) west(-9, s * (19.2 + k * 4)) cut_arch();
    }
    west(-9, s * 27.2) opening("round", 1.9, 3.6, depth = 0.4, fill = "black-boards", sides = STONE);
    west(-10.8, s * 40.45) {
      cut_venetian(6, 3.3, 5.9);
      for (k = [-1, 1]) translate([k * 4, 0, 0]) { up(6) opening("round", 2.8, 5.9, depth = 0.3, fill = STONE, sides = STONE); cut_arch(); }
      opening("round", 2, 3.95, depth = 0.4, fill = "black-boards", sides = STONE);
    }
    // the wings: windows over an arcade, to Whitehall and to the court
    for (k = [-3 : 3]) {
      east(37.6, s * (28.45 + k * 3.55)) { plain(6.2, 2.5); up(0.6) opening("round", 1.9, 3.6, depth = 0.3, fill = "window-glass", sides = STONE); }
      if (k > -3 && k < 3) west(25.6, s * (37.6 + k)) { }
    }
    for (x = [28.6, 31.6, 34.6]) if (s > 0) south(x, low) { plain(6.2, 2.5); up(0.6) opening("round", 1.9, 3.6, depth = 0.3, fill = "window-glass", sides = STONE); } else north(x, -low) { plain(6.2, 2.5); up(0.6) opening("round", 1.9, 3.6, depth = 0.3, fill = "window-glass", sides = STONE); }
    for (x = [19, 22.5]) if (s > 0) south(x, low) { plain(6.2, 2.1); up(0.6) opening("round", 1.9, 3.4, depth = 0.3, fill = "window-glass", sides = STONE); } else north(x, -low) { plain(6.2, 2.1); up(0.6) opening("round", 1.9, 3.4, depth = 0.3, fill = "window-glass", sides = STONE); }
    for (x = [-7, -2, 3]) if (s > 0) north(x, end) { plain(6.3); plain(1.4, 1.9); } else south(x, -end) { plain(6.3); plain(1.4, 1.9); }
  }
  for (k = [0, 1, 3]) west(-9, s * (19.2 + k * 4)) arch_window();
  west(-10.8, s * 40.45) {
    venetian(6.5);
    for (k = [-1, 1]) translate([k * 4, 0, 0]) { niche(6.9); arch_window(); up(0) translate([0, 0.2, 0]) rail(6.0, 2.5); }
    cornice([[-6.5, 0], [6.5, 0]], 5.9, 0.15, 0.35, STONE, "plain");
    up(END) pediment(14.1, 2.35, "triangular", STONE, out = 0.5, deep = 0.3);
  }
  around([-10.8, min(s * far, s * end)], [5.7, max(s * far, s * end)], END, 0.5, 0.55);
  // the pavilion's roof, with its ridge from front to back
  material("slate") hull() { box([-10.6, min(s * (far - 0.4), s * (end + 0.4)), END - 0.02], [6, max(s * (far - 0.4), s * (end + 0.4)), END]); box([-10.6, s * 40.45 - 0.05, END + 2.2], [6, s * 40.45 + 0.05, END + 2.25]); }
  for (y = [34.9, 46]) stack(-3, s * y, END, [1.6, 0.7], 2.8);
  // the range behind, its parapet and chimneys, and the terrace in front of it
  cornice(s > 0 ? [[1.7, far], [1.7, low]] : [[1.7, -low], [1.7, -far]], LINK, 0.35, 0.4, STONE, "moulded");
  material("slate") hull() { box([2.2, min(s * low, s * far), LINK], [16.2, max(s * low, s * far), LINK + 0.05]); box([6, min(s * low, s * far), LINK + 1], [12.5, max(s * low, s * far), LINK + 1.02]); }
  for (y = [20.5, 26.5]) stack(7.5, s * y, LINK, [0.8, 1.9], 3.1);
  cornice(s > 0 ? [[-9, far], [-9, 16.6]] : [[-9, -16.6], [-9, -far]], 5.6, 0.2, 0.35, STONE, "plain");
  up(5.55) balustrade([[-8.8, s * 16.7], [-8.8, s * 33.8]], 0.95, STONE, 0.5, 4.2);
  material("lead") box([-8.7, min(s * 16.7, s * far), 5.5], [1.7, max(s * 16.7, s * far), 5.62]);
  // the wing beside Whitehall
  around([25.6, min(s * low, s * 41.5)], [37.6, max(s * low, s * 41.5)], WING, 0.5, 0.5);
  for (y = [low]) cornice(s > 0 ? [[25.6, low], [37.6, low], [37.6, 41.5]] : [[37.6, -41.5], [37.6, -low], [25.6, -low]], 5.3, 0.15, 0.35, STONE, "plain");
  material("slate") hull() { box([25.2, min(s * (low - 0.4), s * 41.9), WING - 0.02], [38, max(s * (low - 0.4), s * 41.9), WING]); box([31.3, min(s * (low + 5), s * 36.5), WING + 2.9], [31.9, max(s * (low + 5), s * 36.5), WING + 2.92]); }
  east(37.6, s * 28.45) up(WING) pediment(10.5, 2.2, "triangular", STONE, out = 0.5, deep = 2.5);
  for (y = [23.5, 33.5]) stack(31.6, s * y, WING + 2, [1.9, 0.8], 3.2);
  material("lead") box([16.5, min(s * (low + 0.3), s * 33.2), 9.8], [25.6, max(s * (low + 0.3), s * 33.2), 9.95]);
}
part("north-side") side(1);
part("south-side") side(-1);

// ---- The gates on Whitehall, between two stone boxes for the mounted sentries ----
module sentry_box(s) translate([35.3, s * 7.75, 0]) {
  material(STONE) difference() {
    box([-2.1, -2.35, -0.5], [2.1, 2.35, 4.1]);
    translate([-5, 0, 0]) rotate([90, 0, 90]) linear_extrude(10) arch("round", 2.1, 3.65);
    translate([0, -5, 1.2]) rotate([90, 0, 180]) linear_extrude(4) arch("round", 1.7, 2.2);
  }
  material("black-iron") for (x = [-1.9, 1.9]) for (k = [-1, 1]) box([x - 0.04, k * 1.04 - 0.1, 0], [x + 0.04, k * 1.04 + 0.1, 2.6]);
  material(STONE) {
    box([-2.16, -2.42, -0.5], [-2.05, -1.05, 0.55]); box([-2.16, 1.05, -0.5], [-2.05, 2.42, 0.55]);
    box([2.05, -2.42, -0.5], [2.16, -1.05, 0.55]); box([2.05, 1.05, -0.5], [2.16, 2.42, 0.55]);
    for (x = [-2.18, 2.06]) for (k = [-1, 1]) box([x, k * 1.73 - 0.69, 2.45], [x + 0.12, k * 1.73 + 0.69, 2.75]);
    hull() { box([-2.3, -2.6, 4.1], [2.3, 2.6, 4.2]); box([-2.3, -0.05, 5.25], [2.3, 0.05, 5.3]); }
  }
  for (a = [90, -90]) rotate([0, 0, a]) translate([0, -2.1, 4.1]) pediment(5.1, 1.2, "triangular", STONE, out = 0.25, deep = 0.1);
}
// A pier of wrought iron, with a lantern on top
module lamp_pier() {
  material("black-iron") {
    for (x = [-0.42, 0.42]) for (y = [-0.42, 0.42]) box([x - 0.05, y - 0.05, -0.3], [x + 0.05, y + 0.05, 3.2]);
    for (z = [0.1, 1.1, 2.1, 3.1]) difference() { box([-0.48, -0.48, z], [0.48, 0.48, z + 0.1]); box([-0.36, -0.36, z - 1], [0.36, 0.36, z + 1]); }
    for (a = [0 : 90 : 270]) rotate([0, 0, a]) for (z = [0.65, 1.65, 2.65]) for (k = [-1, 1]) translate([k * 0.18, -0.42, z]) rotate([90, 0, 0]) difference() { cylinder(r = 0.17, h = 0.05, $fn = 10); translate([0, 0, -1]) cylinder(r = 0.12, h = 3, $fn = 10); }
    box([-0.55, -0.55, 3.2], [0.55, 0.55, 3.35]);
    for (a = [45 : 90 : 315]) rotate([0, 0, a]) { bar([0.5, 0, 3.3], [0.12, 0, 4], 0.05); bar([0.12, 0, 4], [0.3, 0, 4.35], 0.05); }
    translate([0, 0, 3.3]) cylinder(r = 0.07, h = 1.2, $fn = 8);
  }
  translate([0, 0, 4.45]) lantern();
}
module lantern() {
  material("glass") translate([0, 0, 0.1]) cylinder(r1 = 0.17, r2 = 0.33, h = 0.6, $fn = 6);
  material("black-iron") {
    for (a = [0 : 60 : 300]) rotate([0, 0, a]) bar([0.18, 0, 0.08], [0.345, 0, 0.72], 0.035);
    cylinder(r = 0.2, h = 0.1, $fn = 6);
    translate([0, 0, 0.7]) turned([[0.42, 0], [0.4, 0.06], [0.16, 0.34], [0.17, 0.42], [0.05, 0.5], [0.08, 0.6], [0, 0.75]], 6);
  }
}
part("gates") {
  for (s = [-1, 1]) {
    sentry_box(s);
    translate([37, s * 2.6, 0]) lamp_pier();
    railings([[37, s * 3.1], [37, s * 5.3]], 2.7, gap = 0.3);
    railings([[37, s * 10.15], [37, s * 15.3]], 2.7, gap = 0.3);
    // the gates stand open
    railings([[36.6, s * 2.6], [34.3, s * 2.75]], 2.6, gap = 0.3);
  }
}
