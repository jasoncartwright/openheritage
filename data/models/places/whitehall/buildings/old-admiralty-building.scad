use <openheritage-1.scad>

// x runs east and y north, as the building stands on Horse Guards Parade, and the front to the Parade is on the south. The
// plan is from OpenStreetMap, moved to agree with the laser surveys of 2018 and 2020, which also give the roofs and towers.
// The levels of the fronts are read from photographs.
STONE = "portland-stone";
BRICK = "red-limewash";
GROUND = 6.9; // the stone ground floor ends here
FRIEZE = 15.4;
CORNICE = 17;
ROOF = 21.6;
$fn = 12;

// Measurements are from the corner of Horse Guards, and this brings them to the zero point
ZERO = [60, -120, 0];
function long(a, b) = norm(b - a);

OUTLINE = [
  [-11, 99.8], [-11, 100.9], [-25.5, 100.9], [-25.5, 99.4], [-55.8, 99.4], [-55.8, 101.8], [-71, 101.8], [-71, 101], [-81.3, 101], [-81.3, 102.6], [-88, 103.2],
  [-94, 104.4], [-97.6, 106.6], [-99.8, 109.6], [-100.8, 113], [-101, 141.6], [-101, 166], [-99.6, 196], [0.6, 194], [0.6, 163], [-12.8, 162], [-12.8, 110.5], [0.3, 110.5], [0.3, 99.8]
];
COURT = [[-67, 112], [-56, 112], [-56, 134], [-26.2, 134], [-26.2, 111.5], [-12.8, 111.5], [-12.8, 162.2], [-56.5, 162.2], [-56.5, 158], [-65.5, 158]];
LIGHTS = [
  [[-31, 181.7], [-19.8, 181.3], [-20, 174.3], [-31.2, 174.6]], [[-63.8, 182.9], [-45.2, 182.4], [-45.4, 175.2], [-64, 175.6]],
  [[-85.8, 175.2], [-78.5, 174.9], [-79.4, 152.3], [-86.7, 152.6]], [[-87, 143.8], [-79.5, 143.6], [-80.4, 121], [-87.9, 121]], [[-45, 124.1], [-35, 123.8], [-35.4, 111], [-45.5, 111]]
];

ROWS = [[0.35, 1.3, 0.8], [2.6, 1.4, 2.9], [7.9, 1.4, 3], [12.3, 1.3, 2.2]];
module holes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * long(a, b) / n, 0, r[0]])
  opening("flat", r[1], r[2], depth = 0.25, fill = "sash-window", sides = STONE);
// The stone round the windows of the two brick floors
module frames(a, b, n, rich = true) stand(a, b) for (k = [0 : n - 1]) translate([(k + 0.5) * long(a, b) / n, 0, 0]) {
  material(STONE) for (r = [ROWS[2], ROWS[3]]) {
    for (s = [-1, 1]) if (rich) for (q = [0 : 2]) box([s * (r[1] / 2 + 0.2) - 0.2 - (q % 2) * 0.12, -0.08, r[0] + q * r[2] / 3], [s * (r[1] / 2 + 0.2) + 0.2 + (q % 2) * 0.12, 0.05, r[0] + (q + 1) * r[2] / 3]);
      else box([s * (r[1] / 2 + 0.14) - 0.14, -0.06, r[0]], [s * (r[1] / 2 + 0.14) + 0.14, 0.05, r[0] + r[2]]);
    box([-r[1] / 2 - 0.35, -0.12, r[0] - 0.22], [r[1] / 2 + 0.35, 0.05, r[0]]);
    box([-r[1] / 2 - 0.35, -0.1, r[0] + r[2]], [r[1] / 2 + 0.35, 0.05, r[0] + r[2] + 0.28]);
  }
  if (rich) translate([0, 0, 11.15]) pediment(2.3, 0.55, "triangular", STONE, out = 0.25);
}
module band(path, top, out, high, name = STONE) material(name) translate([0, 0, top - high]) linear_extrude(high) difference() { offset(delta = out) polygon(path); offset(delta = -0.3) polygon(path); }

// A sloping slate roof over a straight range, flat on top
module slates(from, to, top = ROOF, in = 5) let (in = min(in, (to[0] - from[0]) / 2 - 1, (to[1] - from[1]) / 2 - 1)) {
  material("slate") hull() { box([from[0] + 0.5, from[1] + 0.5, CORNICE - 0.1], [to[0] - 0.5, to[1] - 0.5, CORNICE]); box([from[0] + in, from[1] + in, top - 0.1], [to[0] - in, to[1] - in, top]); }
}
module dormers(a, b, n) stand(a, b) for (k = [0 : n - 1]) translate([(k + 0.5) * long(a, b) / n, 0.9, CORNICE + 0.3]) {
  material("white-paint") box([-0.75, 0, 0], [0.75, 2, 1.5]);
  translate([0, 0, 0.2]) material("sash-window") slab(0.02, 0.03) translate([-0.55, 0]) square([1.1, 1.1]);
  translate([0, 0, 1.5]) pediment(1.7, 0.4, k % 2 == 0 ? "triangular" : "curved", "white-paint", out = 0.15, deep = 1);
}

part("walls") translate(ZERO) {
  openings() {
    union() {
      material(STONE) difference() { translate([0, 0, -1]) linear_extrude(GROUND + 1) polygon(OUTLINE); for (c = concat([COURT], LIGHTS)) translate([0, 0, -2]) linear_extrude(30) polygon(c); }
      material(BRICK) difference() { translate([0, 0, GROUND]) linear_extrude(FRIEZE - GROUND) polygon(OUTLINE); for (c = concat([COURT], LIGHTS)) translate([0, 0, -2]) linear_extrude(30) polygon(c); }
      material(STONE) difference() { translate([0, 0, FRIEZE]) linear_extrude(CORNICE - FRIEZE - 0.1) polygon(OUTLINE); for (c = concat([COURT], LIGHTS)) translate([0, 0, -2]) linear_extrude(30) polygon(c); }
    }
    // the Parade, from the west
    holes([-88, 103.2], [-81.3, 102.6], 3); holes([-71, 101.8], [-55.8, 101.8], 6); holes([-25.5, 100.9], [-11, 100.9], 6);
    for (w = [[10, 11], [9, 10]]) holes(OUTLINE[w[1]], OUTLINE[w[0]], w[0] == 9 ? 0 : 2);
    holes([-97.6, 106.6], [-94, 104.4], 1); holes([-99.8, 109.6], [-97.6, 106.6], 1); holes([-100.8, 113], [-99.8, 109.6], 1);
    holes([-101, 141.6], [-100.8, 113], 9); holes([-101, 166], [-101, 141.6], 7); holes([-99.6, 196], [-101, 166], 9);
    holes([0.6, 194], [-99.6, 196], 29); holes([0.6, 163], [0.6, 194], 9);
    for (c = [[2, 3, 7], [1, 2, 5], [3, 4, 5], [5, 6, 13], [6, 7, 11], [9, 0, 12]]) holes(COURT[c[1]], COURT[c[0]], c[2]);
  }
  frames([-88, 103.2], [-81.3, 102.6], 3, false); frames([-71, 101.8], [-55.8, 101.8], 6); frames([-25.5, 100.9], [-11, 100.9], 6); frames([-94, 104.4], [-88, 103.2], 2);
  frames([-97.6, 106.6], [-94, 104.4], 1); frames([-99.8, 109.6], [-97.6, 106.6], 1); frames([-100.8, 113], [-99.8, 109.6], 1);
  frames([-101, 141.6], [-100.8, 113], 9); frames([-101, 166], [-101, 141.6], 7, false); frames([0.6, 194], [-99.6, 196], 29, false); frames([0.6, 163], [0.6, 194], 9, false);
  band(OUTLINE, GROUND, 0.2, 0.45); band(OUTLINE, 1.6, 0.25, 2.5); band(OUTLINE, CORNICE, 0.9, 0.35); band(OUTLINE, CORNICE - 0.35, 0.5, 0.4); band(OUTLINE, FRIEZE + 0.15, 0.18, 0.35);
  // stone at the corners
  for (p = [[-88, 103.2], [-81.3, 102.6], [-71, 101.8], [-55.8, 101.8], [-11, 100.9], [-101, 141.6], [-101, 166], [-99.6, 196], [0.6, 194], [0.6, 163]])
    material(STONE) for (q = [0 : 6]) translate([p[0], p[1], GROUND + q * 1.22]) { box([-0.6, -0.6, 0], [0.6, 0.6, 1.1]); }
  // columns round the curved corner
  for (p = [[-90.8, 103.5], [-94, 104.2], [-97.6, 106.4], [-99.9, 109.5], [-101, 113]]) translate([p[0], p[1], GROUND]) column(FRIEZE - GROUND, 0.5, "ionic", STONE, sides = 12);
}

// A tower over the Parade: a pediment on four columns, an open stone lantern and a copper dome
module tower(x, y) translate([x, y, 0]) {
  openings() {
    material(STONE) { box([-5.2, -0.5, -1], [5.2, 10, GROUND]); box([-5.2, -0.5, FRIEZE], [5.2, 10, CORNICE]); }
    material(BRICK) box([-5.2, -0.5, GROUND], [5.2, 10, FRIEZE]);
    translate([0, -0.5, 0]) for (k = [-1.5 : 1 : 1.5], r = ROWS) translate([k * 2.6, 0, r[0]]) opening("flat", 1.25, r[2], depth = 0.25, fill = "sash-window", sides = STONE);
  }
  translate([0, -0.5, 0]) {
    frames([-5.2, 0], [5.2, 0], 4);
    for (k = [-2 : 2]) if (k != 0 || true) { translate([k * 2.45, -0.25, 1.5]) material(STONE) box([-0.6, -0.4, -2], [0.6, 0.4, GROUND - 1.5]); translate([k * 2.45, -0.3, GROUND]) column(FRIEZE - GROUND, 0.45, "ionic", STONE, sides = 12); }
    material(STONE) box([-5.5, -0.8, FRIEZE], [5.5, 0.2, CORNICE]);
    cornice([[-5.5, 0], [-5.5, -0.8], [5.5, -0.8], [5.5, 0]], CORNICE, 0.7, 0.4, STONE);
    translate([0, -0.8, CORNICE]) pediment(12, 2.6, "triangular", STONE, out = 0.7, deep = 0.3);
  }
  translate([0, 4.9, 0]) {
    material(STONE) { box([-4.6, -4.6, CORNICE - 0.2], [4.6, 4.6, 19.8]); box([-3.2, -3.2, 19.8], [3.2, 3.2, 23.7]); }
    material("shadow") box([-3.3, -3.3, 20.2], [3.3, 3.3, 23.5]);
    for (x = [-1, 1], y = [-1, 1]) material(STONE) box([x * 3.75 - 0.75, y * 3.75 - 0.75, 19.8], [x * 3.75 + 0.75, y * 3.75 + 0.75, 23.8]);
    for (a = [0 : 90 : 270], k = [-1.5 : 1 : 1.5]) rotate(a) translate([k * 1.45, -4, 19.8]) column(3.9, 0.27, "ionic", STONE, sides = 8);
    material(STONE) { box([-4.7, -4.7, 23.7], [4.7, 4.7, 24.6]); box([-5.3, -5.3, 24.6], [5.3, 5.3, 25]); box([-4.5, -4.5, 25], [4.5, 4.5, 26]); }
    // four curved sides, drawn as thin slices, and a small square lantern
    material("verdigris") for (k = [0 : 7]) let (a = k * 9.5, b = (k + 1) * 9.5, r = 4.75 * cos(a), s = 4.75 * cos(b)) translate([0, 0, 26 + 5.4 * sin(a)]) hull() {
      linear_extrude(0.01) offset(delta = 0) square(2 * r, center = true); translate([0, 0, 5.4 * (sin(b) - sin(a))]) linear_extrude(0.01) square(2 * s, center = true); }
    material("verdigris") { box([-1.5, -1.5, 31.2], [1.5, 1.5, 32.4]); box([-1.8, -1.8, 32.4], [1.8, 1.8, 32.7]); hull() { box([-1.5, -1.5, 32.7], [1.5, 1.5, 32.75]); box([-0.2, -0.2, 33.4], [0.2, 0.2, 33.5]); } }
    material("grey-paint") translate([0, 0, 33.3]) cylinder(r1 = 0.14, r2 = 0.07, h = 13, $fn = 6);
  }
}

part("towers") translate(ZERO) { tower(-76.1, 101); tower(-5.4, 100); }

part("centre") translate(ZERO) {
  // all stone, with a turret at each end, a row of columns between them and the arch below
  w = 30.3;
  stand([-55.8, 99.4], [-25.5, 99.4]) {
    openings() {
      material(STONE) box([0, -0.3, -1], [w, 11, CORNICE]);
      translate([0, -0.3, 0]) {
        for (x = [3, w - 3], r = ROWS) translate([x, 0, r[0]]) opening("flat", 1.5, r[2], depth = 0.3, fill = "sash-window", sides = STONE);
        for (k = [0 : 6]) translate([w / 2 + (k - 3) * 2.75, 0, 0]) {
          translate([0, 0, 8.1]) opening("round", 1.5, 3, depth = 0.3, fill = "sash-window", sides = STONE, ring = STONE, ring_width = 0.25);
          translate([0, 0, 12.5]) opening("flat", 1.4, 1.9, depth = 0.3, fill = "sash-window", sides = STONE);
          if (abs(k - 3) > 1) translate([0, 0, 2.6]) opening("flat", 1.4, 2.9, depth = 0.3, fill = "sash-window", sides = STONE);
        }
      }
    }
    for (x = [3, w - 3]) translate([x, -0.3, 0]) {
      for (s = [-1, 1]) { material(STONE) box([s * 2.1 - 0.6, -0.9, -1], [s * 2.1 + 0.6, 0.1, GROUND]); translate([s * 2.1, -0.4, GROUND]) column(FRIEZE - GROUND, 0.5, "ionic", STONE, sides = 12); }
      material(STONE) { box([-2.9, -1, FRIEZE], [2.9, 0, CORNICE - 0.3]); box([-1.1, -0.6, 7.4], [1.1, 0, 7.9]); }
      cornice([[-2.9, 0], [-2.9, -1], [2.9, -1], [2.9, 0]], CORNICE, 0.6, 0.4, STONE);
      openings() {
        material(STONE) box([-2.9, -0.5, CORNICE], [2.9, 5, 22.6]);
        for (s = [-0.7, 0.7]) translate([s, -0.5, 18.9]) opening("round", 0.85, 1.9, depth = 0.3, fill = "shadow", sides = STONE);
      }
      cornice([[-2.9, -0.5], [2.9, -0.5], [2.9, 5], [-2.9, 5]], 22.8, 0.45, 0.4, STONE, closed = true);
      translate([0, -0.5, 22.8]) pediment(5.4, 1.2, "curved", STONE, out = 0.3, deep = 1);
    }
    for (k = [0 : 7]) translate([w / 2 + (k - 3.5) * 2.75, -0.55, GROUND]) column(FRIEZE - GROUND, 0.38, "ionic", STONE, sides = 12);
    material(STONE) box([5.5, -0.9, FRIEZE], [w - 5.5, 0, CORNICE - 0.3]);
    cornice([[5.5, -0.9], [w - 5.5, -0.9]], CORNICE, 0.6, 0.4, STONE);
    translate([0, -0.6, CORNICE]) balustrade([[6.3, 0], [w - 6.3, 0]], 1, STONE, pier = 2.75, gap = 0.36, kind = "square");
    material(STONE) { box([5.8, 0.6, CORNICE], [w - 5.8, 9, 20.4]); box([5.8, 0.3, 20.4], [w - 5.8, 9.2, 20.8]); }
    for (k = [0 : 6]) translate([w / 2 + (k - 3) * 2.5, 0.6, 19]) { material("shadow") slab(0.02, 0.03) circle(r = 0.5, $fn = 14); material(STONE) slab(0.02, 0.15) difference() { circle(r = 0.75, $fn = 14); circle(r = 0.5, $fn = 14); } }
    // the way in: an arch between two doors, in a block of its own with a balustrade
    translate([w / 2, 0, 0]) {
      openings() {
        material(STONE) box([-5.6, -3, -1], [5.6, 0, GROUND + 0.6]);
        translate([0, -3, 0]) opening("round", 3.2, 5.9, depth = 2.6, fill = "black-iron", sides = STONE, ring = STONE, ring_width = 0.5, proud = 0.15);
        for (s = [-1, 1]) translate([s * 4, -3, 0]) opening("flat", 1.2, 3.2, depth = 1, fill = "shadow", sides = STONE);
      }
      cornice([[-5.6, 0], [-5.6, -3], [5.6, -3], [5.6, 0]], GROUND + 0.6, 0.4, 0.4, STONE);
      translate([0, -2.9, GROUND + 0.6]) balustrade([[-5.4, 0], [5.4, 0]], 0.9, STONE, pier = 2.7, gap = 0.34, kind = "square");
    }
  }
  // the low wall along the Parade
  for (q = [[[-88, 100.5], [-46.5, 98]], [[-34.8, 97.6], [-3, 97]]]) { stand(q[0], q[1]) material(STONE) box([0, -0.2, -0.5], [long(q[0], q[1]), 0.2, 0.3]); translate([0, 0, 0.3]) balustrade(q, 0.8, STONE, pier = 3.4, gap = 0.5, kind = "square"); }
}

part("roofs") translate(ZERO) {
  material("lead") difference() { translate([0, 0, CORNICE - 0.2]) linear_extrude(0.25) polygon(OUTLINE); for (c = concat([COURT], LIGHTS)) translate([0, 0, 0]) linear_extrude(30) polygon(c); }
  slates([-101, 112], [-88.5, 196]); slates([-79, 112], [-67, 166]); slates([-100, 103.5], [-71, 121]); slates([-71, 101.8], [-55.8, 112], 20);
  slates([-25.5, 100.9], [-11, 111.5], 20.5); slates([-56, 111], [-46, 134]); slates([-34.6, 111], [-26.2, 134]); slates([-56, 124.4], [-26.2, 134]);
  slates([-67, 162.2], [0.6, 174]); slates([-100, 183.5], [0.6, 195]);
  for (b = [[-78, 162, -64.3, 189, 21.9], [-50, 172, -31.5, 186, 21.6], [-20, 170, -4.5, 189, 21.9], [-65, 183.3, -4.5, 189, 21.7], [-65, 167, -50, 175, 21.6], [-31.5, 167, -20, 175, 21.6], [-91.5, 143.8, -78.5, 152, 19.8], [-91.5, 112, -76, 121, 21.4], [-78.5, 121, -76, 162, 21], [-46.5, 104, -34.2, 111.2, 21.7], [-55, 104, -46, 125, 21.4], [-35, 104, -27.5, 125, 21.4], [-92.5, 121, -87.6, 183.5, 20.8], [-62, 158.5, -54, 166, 19.5]])
    material("weathered-lead") box([b[0], b[1], CORNICE], [b[2], b[3], b[4]]);
  dormers([-71, 101.8], [-55.8, 101.8], 6); dormers([-25.5, 100.9], [-11, 100.9], 6); dormers([-101, 141], [-101, 114], 7);
  for (c = [[-83.5, 110], [-67.5, 108.5], [-58.5, 108.5], [-22, 108.5], [-14, 108.5], [-73, 128], [-74, 143], [-74, 157], [-92, 125], [-92, 135], [-92, 150], [-92, 180]]) translate([c[0], c[1], ROOF - 2]) chimney_stack([1.3, 2.2], 5, STONE, cap = "slab", pots = 0);
  // the dome over the back of the court, and the two turrets to the Mall
  translate([-38.4, 169, 0]) { material(STONE) { cylinder(r = 6.2, h = 27.5, $fn = 24); translate([0, 0, 27.5]) cylinder(r = 6.6, h = 0.6, $fn = 24); } material("verdigris") { translate([0, 0, 28]) dome(6, 5.6, 24, 6); translate([0, 0, 33.3]) cylinder(r = 1.5, h = 2, $fn = 10); translate([0, 0, 35.2]) dome(1.6, 2, 10, 3); } }
  for (t = [[-87, 193.4], [-1.2, 191]]) translate([t[0], t[1], 0]) {
    openings() { material(STONE) box([-2.6, -2.6, CORNICE - 1], [2.6, 2.6, 23.4]); for (a = [0 : 90 : 270]) rotate(a) translate([0, -2.6, 19.4]) opening("round", 1.3, 2.8, depth = 0.5, fill = "shadow", sides = STONE); }
    cornice([[-2.6, -2.6], [2.6, -2.6], [2.6, 2.6], [-2.6, 2.6]], 23.6, 0.4, 0.4, STONE, closed = true);
    material("shadow") translate([0, 0, 23.5]) cylinder(r = 1.5, h = 4, $fn = 8);
    for (a = [0 : 45 : 315]) rotate(a + 22.5) translate([0, -2.1, 23.5]) column(4, 0.28, "ionic", STONE, sides = 8);
    material(STONE) { translate([0, 0, 27.5]) cylinder(r = 2.6, h = 0.6, $fn = 16); translate([0, 0, 28]) turned([[2.3, 0], [2.15, 1.4], [1.5, 2.9], [0.6, 3.8], [0.55, 4.8], [0.75, 5], [0.05, 6.4]], 14); }
  }
}
