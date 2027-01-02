// The Waterlily House. Lengths are in metres, and zero is the ground under the middle of the glasshouse, 6.1 m above sea
// level. The low entrance is at -y, nearly south. Roofs, eaves, ridges, the stone foot and the edge of the pool are from
// the laser points. The south front, the east side and the inside are from photographs. The north and west are drawn to match.

use <openheritage-1.scad>

IRON = "fresh-white-paint";
STONE = "old-plaster";        // pale, stained stone without clear joints

HALF = 7.22;              // from the middle to the walls, on every side
PORCH = [3.3, -11.6];     // half its width, and its front wall
FOOT = 0.86;              // the top of the stone wall that the glass stands on
EAVE = 2.78;
RIDGE = 5.38;
PORCH_RIDGE = 4.1;
OVER = 0.3;               // how far the roof comes out past the glass
POOL = 4.6;               // its radius
BAY = 2 * HALF / 7;

function cross3(a, b) = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function unit(v) = v / max(norm(v), 1e-6);
// One sheet of glass
module sheet(a, b, c, d, t = 0.03) {
  n = unit(cross3(c - a, d - b)) * t;
  material("glass") polyhedron([a, b, c, d, a - n, b - n, c - n, d - n], [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]);
}
// A three-sided bar from a to b, just clear of the glass
module strip(a, b, w, side) {
  o = unit(cross3(side, b - a));
  p = [for (q = [a, b]) each [q + side * w / 2 + o * 0.012, q - side * w / 2 + o * 0.012, q + o * w * 0.8]];
  polyhedron(p, [[2, 1, 0], [3, 4, 5], [4, 3, 0, 1], [5, 4, 1, 2], [3, 5, 2, 0]]);
}

// One slope of a roof, along y from y0 to y1, that falls from the ridge towards +x
module slope(y0, y1, half, ridge, lights = 0) {
  function at(x, y) = [x, y, ridge - (ridge - EAVE) * x / half];
  sheet(at(half, y0), at(half, y1), at(0.02, y1), at(0.02, y0));
  n = round((y1 - y0) / 0.46);
  material(IRON) {
    for (i = [0 : n]) let (y = y0 + 0.04 + i * (y1 - y0 - 0.08) / n) strip(at(half - 0.06, y), at(0.1, y), 0.045, [0, 1, 0]);
    translate([half - 0.05, y0, EAVE - 0.14]) cube([0.13, y1 - y0, 0.14]);          // gutter
    translate([0, y0, ridge - 0.02]) cube([0.12, y1 - y0, 0.1]);
  }
  // Opening lights along the ridge
  w = (y1 - y0) / max(1, lights);
  if (lights > 0) for (i = [0 : lights - 1]) let (a = y0 + (i + 0.3) * w, b = a + w * 0.52, up = [0, 0, 0.13]) {
    sheet(at(1.35, a) + up, at(1.35, b) + up, at(0.25, b) + up, at(0.25, a) + up);
    material(IRON) {
      for (y = [a, b]) bar(at(1.38, y) + up * 0.6, at(0.2, y) + up * 0.6, 0.09);
      for (x = [0.25, 1.35]) bar(at(x, a) + up * 0.6, at(x, b) + up * 0.6, 0.09);
    }
  }
}
// The glass gable over a front, in stand(), centred on 0
module glass_gable(half, ridge) {
  rise = ridge - EAVE;
  material("glass") translate([0, 0.03, 0]) rotate([90, 0, 0]) linear_extrude(0.03) polygon([[-half, EAVE], [half, EAVE], [0, ridge]]);
  n = round(2 * half / 0.6);
  material(IRON) {
    rotate([90, 0, 0]) translate([0, 0, 0.012]) linear_extrude(0.05) for (i = [1 : n - 1]) let (x = -half + i * 2 * half / n)
      translate([x - 0.022, EAVE - 0.05]) square([0.044, rise * (1 - abs(x) / half)]);
    // edge boards with small teeth under them
    for (s = [-1, 1]) {
      translate([0, -0.04, 0]) rotate([90, 0, 0]) linear_extrude(0.1) polygon([[0, ridge + 0.1], [s * (half + 0.08), EAVE + 0.06], [s * (half + 0.08), EAVE - 0.16], [0, ridge - 0.14]]);
      m = round(half / 0.55);
      translate([0, -0.05, 0]) rotate([90, 0, 0]) linear_extrude(0.06) for (i = [1 : m - 1]) let (x = i * half / m, z = ridge - 0.12 - rise * x / half)
        polygon([[s * (x - 0.12), z + 0.06], [s * (x + 0.12), z], [s * x, z - 0.09]]);
    }
    translate([-half, -0.1, EAVE - 0.16]) cube([2 * half, 0.18, 0.18]);
  }
  // an iron loop on the point
  material(IRON) translate([0, -0.06, ridge]) {
    cylinder(r = 0.035, h = 0.3, $fn = 6);
    translate([0, 0.03, 0.4]) rotate([90, 0, 0]) linear_extrude(0.05) difference() { scale([0.8, 1.2]) circle(0.13, $fn = 8); scale([0.8, 1.2]) circle(0.08, $fn = 8); }
  }
}

// A post with its little head, and the stone scroll below it
module post() {
  material(IRON) {
    box([-0.1, -0.1, FOOT - 0.02], [0.1, 0.08, EAVE - 0.1]);
    box([-0.14, -0.15, EAVE - 0.28], [0.14, 0.08, EAVE - 0.1]);
  }
  material(STONE) translate([-0.1, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.2)
    polygon([[-0.1, FOOT - 0.1], [-0.4, FOOT - 0.1], [-0.43, FOOT - 0.22], [-0.34, FOOT - 0.34], [-0.3, 0.3], [-0.46, 0.2], [-0.42, -0.2], [-0.1, -0.2]]);
}
// A glass wall between two points, in bays, with posts from number `first` to number `last`
module wall(a, b, n, first = 0, last = -1, door = -1) stand(a, b) {
  length = norm(b - a);
  w = length / n;
  for (i = [0 : n - 1]) translate([i * w, 0, 0]) if (i != door) {
    material(STONE) { box([-0.01, -0.2, -0.5], [w + 0.01, 0.25, FOOT - 0.1]); box([-0.01, -0.27, FOOT - 0.12], [w + 0.01, 0.3, FOOT]); box([-0.01, -0.27, -0.5], [w + 0.01, 0, 0.12]); }
    material("glass") box([0.08, 0, FOOT], [w - 0.08, 0.03, EAVE - 0.12]);
    material(IRON) {
      for (k = [1 : 3]) box([k * w / 4 - 0.02, -0.05, FOOT], [k * w / 4 + 0.02, -0.012, EAVE - 0.12]);
      box([0.08, -0.04, 1.75], [w - 0.08, -0.012, 1.785]);
    }
  } else {
    material("york-stone") box([0, -0.3, -0.4], [w, 0.3, 0.12]);
    material(IRON) {
      for (x = [0.1, w - 0.1]) box([x - 0.06, -0.06, 0], [x + 0.06, 0.06, EAVE - 0.1]);
      for (x = [0.22, w / 2 - 0.05, w / 2 + 0.05, w - 0.22]) box([x - 0.05, -0.05, 0.14], [x + 0.05, 0.04, EAVE - 0.3]);
      box([0.1, -0.06, EAVE - 0.36], [w - 0.1, 0.06, EAVE - 0.1]);
      box([0.2, -0.04, 0.14], [w - 0.2, 0.03, 0.8]);
    }
    material("glass") box([0.27, 0, 0.8], [w - 0.27, 0.02, EAVE - 0.34]);
  }
  material(IRON) box([0, -0.08, EAVE - 0.16], [length, 0.08, EAVE - 0.02]);
  for (i = [first : (last < 0 ? n : last)]) translate([i * w, 0, 0]) post();
}

SE = [HALF, -HALF];
NE = [HALF, HALF];
NW = [-HALF, HALF];
SW = [-HALF, -HALF];
P = PORCH[0];
wall(SE, NE, 7);
wall(NE, NW, 7, 1, 6);
wall(NW, SW, 7);
wall(SW, [-P, -HALF], 2, 1);
wall([P, -HALF], SE, 2, 0, 1);
wall([-P, -HALF], [-P, PORCH[1]], 2, 1);
wall([P, PORCH[1]], [P, -HALF], 2, 0, 1);
wall([-P, PORCH[1]], [P, PORCH[1]], 3, 1, 2, door = 1);

R = HALF + OVER;
for (s = [0, 180]) rotate(s) slope(-R + 0.1, R - 0.1, R, RIDGE, lights = 4);
for (s = [0, 1]) mirror([s, 0, 0]) slope(PORCH[1] - OVER + 0.1, -HALF - 0.12, P + 0.2, PORCH_RIDGE);
translate([0, -R + 0.1, 0]) glass_gable(R, RIDGE);
rotate(180) translate([0, -R + 0.1, 0]) glass_gable(R, RIDGE);
translate([0, PORCH[1] - OVER + 0.1, 0]) glass_gable(P + 0.2, PORCH_RIDGE);

// The iron arches inside, filled with rings
function low(x) = 2.5 + 1.5 * (1 - pow(x / HALF, 2));
function high(x) = RIDGE - 0.22 - (RIDGE - EAVE) * abs(x) / R;
module iron_arch() rotate([90, 0, 0]) material(IRON) linear_extrude(0.06) {
  for (s = [-1, 1]) polygon([[0, high(0) + 0.08], [s * (HALF - 0.1), high(HALF) + 0.08], [s * (HALF - 0.1), high(HALF) - 0.04], [0, high(0) - 0.04]]);
  polygon([for (i = [-5 : 5]) [i * HALF / 5.1, low(i * HALF / 5.1)], for (i = [5 : -1 : -5]) [i * HALF / 5.1, low(i * HALF / 5.1) - 0.08]]);
  for (s = [-1, 1], x = [0.56, 1.52, 2.25]) let (r = (high(x) - low(x)) / 2 + 0.02) if (r > 0.1)
    translate([s * x, (high(x) + low(x)) / 2]) difference() { circle(r, $fn = 8); circle(r - 0.05, $fn = 8); }
}
for (i = [1 : 6]) translate([0, -HALF + i * BAY + 0.03, 0]) iron_arch();

// Inside: a dark iron floor, beds with a stone edge in the corners, the raised round pool and its giant lily pads
material("tarmac") {
  box([-HALF + 0.2, -HALF + 0.1, -0.3], [HALF - 0.2, HALF - 0.2, 0.14]);
  box([-P + 0.2, PORCH[1] + 0.1, -0.3], [P - 0.2, -HALF + 0.2, 0.14]);
}
material("smooth-buff-stone") difference() { cylinder(r = POOL + 0.22, h = 0.55, $fn = 30); translate([0, 0, 0.1]) cylinder(r = POOL, h = 1, $fn = 30); }
material("still-water") translate([0, 0, 0.12]) cylinder(r = POOL + 0.05, h = 0.3, $fn = 30);
for (p = [[-1.5, -2.6, 0.95], [0.6, -2.4, 0.9], [2.6, -1.9, 0.75], [-2.9, -0.9, 0.85], [0.5, -0.5, 0.6], [3.2, 0.1, 0.7], [-1.6, 0.6, 0.65],
          [-3.2, 1.3, 0.7], [-1.2, 2.4, 0.65], [0.3, 2.7, 0.6], [1.9, 2.6, 0.7], [3.1, 1.9, 0.6]]) translate([p[0], p[1], 0.4]) {
  material("dark-red-paint") cylinder(r1 = p[2] - 0.03, r2 = p[2], h = 0.1, $fn = 12);
  material("climbing-leaves") cylinder(r = p[2] - 0.03, h = 0.106, $fn = 12);
}
material("dark-green-paint") {
  for (z = [0.72, 1.05]) translate([0, 0, z]) rotate_extrude($fn = 24) translate([POOL + 0.12, 0]) square(0.045);
  for (a = [0 : 45 : 315]) rotate(a) translate([POOL + 0.11, -0.03, 0.5]) cube([0.06, 0.06, 0.58]);
}
// Plants in the corners
module beds(r, h) translate([0, 0, 0.05]) linear_extrude(h) difference() { square(2 * HALF - 0.6, center = true); circle(r, $fn = 24); square([2 * P, 40], center = true); }
material("smooth-buff-stone") beds(POOL + 1.4, 0.4);
material("climbing-leaves") beds(POOL + 1.6, 0.5);
for (c = [[1, 1], [1, -1], [-1, 1], [-1, -1]]) material("climbing-leaves") translate([c[0] * 5.7, c[1] * 5.7, 0.1]) scale([1, 1, 1.15]) sphere(1.15, $fn = 10);

// The paved landing and steps in front of the doors, and the two white urns. The steps are from the laser points and a photograph, and the urns are sized from the photograph
STEPS = -14.65;           // the top edge
material("york-stone") {
  box([-2.1, STEPS, -0.7], [2.1, PORCH[1] - 0.2, 0.03]);
  for (i = [1 : 3]) box([-2.1, STEPS - i * 0.36, -0.8], [2.1, STEPS + 0.05, 0.03 - i * 0.135]);
}
for (x = [-2.32, 2.32]) {
  material("weathered-stone") {
    box([x - 0.27, STEPS - 0.3, -0.7], [x + 0.27, STEPS + 0.24, 0.45]);
    box([x - 0.27, STEPS - 1.1, -0.8], [x + 0.27, STEPS - 0.25, -0.12]);
  }
  material("white-render") translate([x, STEPS - 0.03, 0.44]) turned([[0.2, 0], [0.2, 0.05], [0.08, 0.16], [0.09, 0.28], [0.26, 0.42], [0.25, 0.72], [0.36, 0.82], [0.36, 0.86]], sides = 10);
  material("red-paint") translate([x, STEPS - 0.03, 1.28]) scale([1, 1, 0.5]) sphere(0.3, $fn = 7);
}
