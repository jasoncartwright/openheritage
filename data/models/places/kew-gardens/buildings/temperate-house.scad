// The Temperate House. Lengths are in metres, and zero is the top of its terrace, 8 m above sea level.
// x runs across the house and y along it. Every wall, roof and ridge is from the laser points, and the piers along the
// walls are where OpenStreetMap has them, which agrees. Windows, urns and ironwork are from photographs.

use <openheritage-1.scad>

WHITE = "white-render";
IRON = "fresh-white-paint";
PARAPET = 4.4;
SILL = 1.35;
HEAD = 4.0;

// [middle x, middle y, half width, half length]
CENTRE = [-0.15, 0.5, 21.2, 32.5];
NORTH = [0.2, 71, 9.9, 17.6];
SOUTH = [-0.85, -70.85, 10, 17.55];
OCTAGONS = [[0.4, 43.2], [-0.4, -42.5]];
OCTAGON = 7.75;           // from the middle to a side

function cross3(a, b) = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function unit(v) = v / max(norm(v), 1e-6);
module sheet(a, b, c, d, t = 0.03) {
  n = unit(cross3(c - a, d - b)) * t;
  polyhedron([a, b, c, d, a - n, b - n, c - n, d - n], [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]);
}
// A three-sided bar from a to b, just clear of the glass
module strip(a, b, w, side) {
  o = unit(cross3(side, b - a));
  p = [for (q = [a, b]) each [q + side * w / 2 + o * 0.012, q - side * w / 2 + o * 0.012, q + o * w * 0.8]];
  polyhedron(p, [[2, 1, 0], [3, 4, 5], [4, 3, 0, 1], [5, 4, 1, 2], [3, 5, 2, 0]]);
}

// One slope of a glass roof. Zero is the middle of its foot, x runs along it and y goes in. `corner` is how much shorter it
// gets at each end for every metre in
module slope(length, deep, z0, z1, corner = 1, pane = 1.15) {
  n = max(1, round(length / pane));
  w = length / n;
  top = max(0.02, length - 2 * deep * corner);
  function in(x) = corner == 0 ? deep : min(deep, max(0, (length / 2 - abs(x)) / corner));
  function at(x, y) = [x, y, z0 + (z1 - z0) * y / deep];
  material("glass") sheet(at(-length / 2, 0), at(length / 2, 0), at(top / 2, deep), at(-top / 2, deep));
  material(IRON) {
    for (i = [0 : n]) let (x = -length / 2 + i * w) if (in(x) > 0.5) strip(at(x, 0.09), at(x, in(x) - (corner == 0 || in(x) == deep ? 0.1 : 0.14)), i % 4 ? 0.1 : 0.14, [1, 0, 0]);
    translate([-length / 2 + 0.07, -0.06, z0 - 0.1]) cube([length - 0.14, 0.14, 0.16]);
    if (corner != 0) for (s = [-1, 1]) bar(at(s * length / 2, 0), at(s * top / 2, deep), 0.13);
    if (top > 0.2) translate([-top / 2, deep - 0.08, z1 - 0.1]) cube([top, 0.16, 0.18]);
  }
}
// Upright windows under a roof, with a band of iron leaves along the eave
module clerestory(length, z0, z1) {
  n = max(1, round(length / 1.9));
  w = length / n;
  material("glass") translate([-length / 2, 0.03, z0 + 0.05]) cube([length, 0.03, z1 - z0 - 0.2]);
  m = round(length / 1.35);
  material(IRON) rotate([90, 0, 0]) {
    linear_extrude(0.1) difference() {
      translate([-length / 2, z0]) square([length, z1 - z0]);
      for (i = [0 : n - 1]) translate([-length / 2 + i * w + 0.07, z0 + 0.15]) square([w - 0.14, z1 - z0 - 0.47]);
    }
    translate([0, 0, 0.1]) linear_extrude(0.04) {
      translate([-length / 2, z1 - 0.3]) square([length, 0.31]);
      for (i = [0 : m - 1]) translate([-length / 2 + (i + 0.5) * length / m, z1]) polygon([[-0.22, 0], [0.22, 0], [0, 0.34]]);
    }
  }
}
module finial(h = 1.5) material(IRON) {
  cylinder(r1 = 0.09, r2 = 0.02, h = h, $fn = 6);
  translate([0, 0, h * 0.35]) sphere(0.14, $fn = 5);
  for (r = [0, 90]) rotate(r) translate([-0.22, -0.02, h * 0.55]) cube([0.44, 0.04, 0.05]);
}

module white_urn() material("white-render") turned([[0.2, 0], [0.1, 0.18], [0.3, 0.5], [0.26, 0.68], [0.08, 0.8]], sides = 7);
// The great vases of fruit and flowers, in golden stone
module gold_vase() material("pale-golden-stone") {
  turned([[0.42, 0], [0.2, 0.25], [0.5, 0.85], [0.6, 1.15]], sides = 8);
  for (a = [0 : 120 : 240]) rotate(a) translate([0.33, 0, 1.22]) sphere(0.3, $fn = 5);
  translate([0, 0, 1.45]) sphere(0.38, $fn = 6);
}

// A length of outside wall with n bays, whose outside is at y = 0, drawn in one go so that it stays light
module bays(length, n, pier = 0.85) {
  w = length / n;
  open = w - pier - 0.15;
  module windows() for (i = [0 : n - 1]) translate([(i + 0.5) * w, SILL]) arch("segmental", open, HEAD - SILL, 0.35, $fn = 6);
  material("stone") box([0, -0.1, -0.6], [length, 0.35, 0.95]);
  material(WHITE) {
    translate([0, 0.35, 0]) rotate([90, 0, 0]) linear_extrude(0.35) difference() { translate([0, 0.9]) square([length, PARAPET - 0.9]); windows(); }
    box([0, -0.12, PARAPET - 0.18], [length, 0.4, PARAPET + 0.06]);
    box([0, -0.08, SILL - 0.16], [length, 0.3, SILL - 0.01]);
  }
  material("glass") translate([0, 0.27, 0]) rotate([90, 0, 0]) linear_extrude(0.03) windows();
  material(IRON) for (i = [0 : n - 1]) translate([(i + 0.5) * w, 0.2, SILL]) rotate([90, 0, 0]) linear_extrude(0.06) intersection() {
    arch("segmental", open, HEAD - SILL, 0.35, $fn = 6);
    union() { for (k = [1, 2]) translate([-open / 2 + k * open / 3 - 0.035, 0]) square([0.07, HEAD]); translate([-open / 2, 1.85]) square([open, 0.1]); }
  }
}
// A pier that stands at a point of the wall, with its urn
module pier(w = 0.85, urn = true) {
  material("stone") box([-w / 2 - 0.06, -0.78, -0.6], [w / 2 + 0.06, 0.1, 0.5]);
  material(WHITE) {
    box([-w / 2, -0.6, 0.45], [w / 2, 0.1, PARAPET + 0.1]);
    box([-w / 2 - 0.07, -0.68, PARAPET - 0.2], [w / 2 + 0.07, 0.3, PARAPET + 0.16]);
  }
  if (urn) translate([0, -0.15, PARAPET + 0.14]) scale([1, 1, 1.3]) white_urn();
}
module corner_pier(h = 6.9) {
  material("stone") box([-0.95, -0.95, -0.6], [0.95, 0.95, 0.9]);
  material(WHITE) { box([-0.85, -0.85, 0.85], [0.85, 0.85, h - 0.5]); box([-1, -1, h - 0.75], [1, 1, h - 0.35]); box([-0.6, -0.6, h - 0.4], [0.6, 0.6, h]); }
  translate([0, 0, h]) gold_vase();
}

// A wall from a to b made of n bays, with a pier between each two. The outside is on the right as you walk
module wall_run(a, b, n, first = false, last = false) stand(a, b) {
  w = norm(b - a) / n;
  bays(norm(b - a), n);
  for (i = [(first ? 0 : 1) : (last ? n : n - 1)]) translate([i * w, 0, 0]) pier();
}

// A block with a lean-to roof all round, upright windows and a hipped roof: [inset of the windows, their foot and head, ridge]
module glasshouse(p, inset, z1, z2, ridge) translate([p[0], p[1], 0]) {
  hx = p[2] - 0.15;
  hy = p[3] - 0.15;
  ix = hx - inset;
  iy = hy - inset;
  for (s = [0, 180]) rotate(s) {
    translate([0, -hy, 0]) slope(2 * hx, inset, PARAPET + 0.1, z1);
    translate([hx, 0, 0]) rotate(90) slope(2 * hy, inset, PARAPET + 0.1, z1);
    translate([0, -iy, 0]) clerestory(2 * ix, z1, z2);
    translate([ix, 0, 0]) rotate(90) clerestory(2 * iy, z1, z2);
    translate([0, -iy - 0.1, 0]) slope(2 * ix + 0.2, ix + 0.1, z2, ridge);
    translate([ix + 0.1, 0, 0]) rotate(90) slope(2 * iy + 0.2, ix + 0.1, z2, ridge);
    translate([0, iy - ix, ridge]) finial(1.7);
    for (x = [-ix, ix]) translate([x, iy, z2]) finial(1.3);
  }
  material(IRON) translate([0, 0, ridge]) cube([0.25, 2 * (iy - ix), 0.16], center = true);
  // roof lights along the ridge, standing open
  for (s = [-1, 1], y = [-(iy - ix) * 0.7, 0, (iy - ix) * 0.7]) material("aluminium") translate([s * 1.1, y, ridge - 0.28]) rotate([0, s * 18, 0]) cube([1.5, (iy - ix) * 0.45, 0.08], center = true);
  // iron columns under the windows
  material(IRON) for (x = [-ix, ix], i = [0 : round(iy / 2.6)]) translate([x, -iy + i * 2 * iy / round(iy / 2.6), 0]) cylinder(r = 0.1, h = z1, $fn = 4);
  material("york-stone") translate([0, 0, -0.1]) cube([2 * hx, 2 * hy, 0.3], center = true);
}

// The entrance in the middle of each long side, facing +x
module porch_of_honour(x0, x1, half) {
  h = 5.75;
  w = 2 * half / 3;
  stand([x1, -half], [x1, half]) {
    difference() {
      union() { material("stone") box([0, -0.05, -0.6], [2 * half, 0.5, 0.6]); material(WHITE) box([0, 0, 0.55], [2 * half, 0.45, h]); }
      for (i = [0 : 2]) material(WHITE) translate([(i + 0.5) * w, 1, i == 1 ? 0 : 1.1]) rotate([90, 0, 0]) linear_extrude(2) arch("round", i == 1 ? 2.3 : 1.7, i == 1 ? 4.3 : 3.1, $fn = 8);
    }
    material(WHITE) { box([-0.2, -0.3, h - 0.45], [2 * half + 0.2, 0.6, h - 0.15]); box([-0.1, -0.15, h - 0.2], [2 * half + 0.1, 0.5, h + 0.15]); }
    for (x = [0.5, w, 2 * w, 2 * half - 0.5]) {
      material("stone") box([x - 0.65, -1.0, -0.6], [x + 0.65, 0.1, 0.6]);
      material(WHITE) { box([x - 0.55, -0.9, 0.55], [x + 0.55, 0.1, h - 0.1]); box([x - 0.68, -1.02, h - 0.5], [x + 0.68, 0.1, h - 0.1]); box([x - 0.45, -0.75, h], [x + 0.45, 0.15, h + 0.55]); }
      translate([x, -0.3, h + 0.5]) scale(0.9) gold_vase();
    }
    material("glass") for (i = [0 : 2]) translate([(i + 0.5) * w, 0.3, i == 1 ? 0.05 : 1.1]) rotate([90, 0, 0]) linear_extrude(0.03) arch("round", i == 1 ? 2.3 : 1.7, i == 1 ? 4.25 : 3.1, $fn = 8);
    material(IRON) for (i = [0 : 2]) translate([(i + 0.5) * w, 0.28, i == 1 ? 0 : 1.1]) {
      ww = i == 1 ? 2.3 : 1.7;
      hh = i == 1 ? 4.3 : 3.1;
      for (x = [-ww / 4, 0, ww / 4]) translate([x - 0.04, -0.08, 0]) cube([0.08, 0.08, hh - 0.2]);
      for (z = [hh - ww / 2 - 0.06, (hh - ww / 2) / 2]) translate([-ww / 2, -0.09, z]) cube([ww, 0.09, 0.1]);
    }
    material("york-stone") for (i = [0 : 3]) box([w - 0.3, -2.3 + i * 0.35, -1], [2 * w + 0.3, 0.1, -0.45 + i * 0.15]);
  }
  for (s = [-1, 1]) difference() {
    union() { material("stone") box([x0 - 0.5, s * half - 0.22, -0.6], [x1 - 0.1, s * half + 0.22, 0.6]); material(WHITE) { box([x0 - 0.5, s * half - 0.2, 0.55], [x1 - 0.1, s * half + 0.2, h]); box([x0 - 0.5, s * half - 0.35, h - 0.45], [x1, s * half + 0.35, h - 0.15]); } }
    material(WHITE) translate([(x0 + x1) / 2, s * half + 1, 1.1]) rotate([90, 0, 0]) linear_extrude(2) arch("round", 2.2, 3.5, $fn = 8);
  }
  for (s = [-1, 1]) {
    material("glass") translate([(x0 + x1) / 2, s * half, 1.1]) rotate([90, 0, 0]) linear_extrude(0.03) arch("round", 2.2, 3.5, $fn = 8);
    material(IRON) for (x = [-0.55, 0, 0.55]) translate([(x0 + x1) / 2 + x - 0.03, s * half - 0.05, 1.1]) cube([0.06, 0.1, 3.3]);
  }
  material("lead") box([x0 - 1, -half + 0.1, h - 0.3], [x1 - 0.2, half - 0.1, h - 0.05]);
  // the glass gable over the door
  g = 3.5;
  top = 8.45;
  for (s = [0, 1]) mirror([0, s, 0]) translate([(x0 - 7.5 + x1) / 2, -g, 0]) slope(x1 - x0 + 7.5, g, h + 0.35, top, corner = 0);
  translate([x1 - 0.05, 0, 0]) rotate([90, 0, 90]) {
    material("glass") linear_extrude(0.03) polygon([[-g, h + 0.35], [g, h + 0.35], [0, top]]);
    material(IRON) linear_extrude(0.12) {
      difference() { polygon([[-g - 0.1, h + 0.2], [g + 0.1, h + 0.2], [0, top + 0.12]]); polygon([[-g + 0.5, h + 0.45], [g - 0.5, h + 0.45], [0, top - 0.25]]); }
      for (x = [-2, -1, 0, 1, 2]) translate([x - 0.04, h + 0.3]) square([0.08, (top - h - 0.45) * (1 - abs(x) / g)]);
    }
  }
  translate([x1, 0, top]) finial(1.2);
}

// The small entrance at the outer end of each end block, facing +y
module end_porch(y0, y1, half = 2.25) {
  h = 4.55;
  stand([half, y1], [-half, y1]) {
    difference() {
      material(WHITE) box([0, 0, -0.5], [2 * half, 0.4, h]);
      material(WHITE) translate([half, 1, 0]) rotate([90, 0, 0]) linear_extrude(2) arch("round", 2.1, 3.7, $fn = 8);
    }
    for (x = [0.4, 2 * half - 0.4]) {
      material(WHITE) { box([x - 0.5, -0.55, -0.5], [x + 0.5, 0.1, h]); box([x - 0.6, -0.65, h - 0.35], [x + 0.6, 0.3, h + 0.05]); box([x - 0.4, -0.5, h], [x + 0.4, 0.3, h + 0.45]); }
      translate([x, -0.1, h + 0.45]) scale(0.85) gold_vase();
    }
    material("glass") translate([half, 0.25, 0.05]) rotate([90, 0, 0]) linear_extrude(0.03) arch("round", 2.1, 3.6, $fn = 8);
    material(IRON) translate([half, 0.22, 0]) { for (x = [-0.5, 0, 0.5]) translate([x - 0.04, -0.06, 0]) cube([0.08, 0.06, 3.5]); translate([-1.05, -0.07, 2.55]) cube([2.1, 0.07, 0.12]); }
  }
  material(WHITE) for (s = [-1, 1]) box([s * half - 0.2, y0 - 0.5, -0.5], [s * half + 0.2, y1, h]);
  material("lead") box([-half, y0 - 0.5, h - 0.25], [half, y1 - 0.1, h - 0.05]);
}

module octagon_house() {
  side = 2 * OCTAGON * tan(22.5);
  inner = 4.5;
  for (k = [0 : 7]) rotate(k * 45) {
    if (k % 4 != 0) {
      translate([0, -OCTAGON, 0]) stand([-side / 2, 0], [side / 2, 0]) bays(side, 2, 0.5);
    }
    rotate(22.5) translate([0, -OCTAGON / cos(22.5), 0]) pier(0.8);
    translate([0, -OCTAGON + 0.1, 0]) slope(side - 0.05, OCTAGON - inner - 0.1, PARAPET + 0.1, 5.9, corner = tan(22.5), pane = 1.6);
    translate([0, -inner, 0]) clerestory(2 * inner * tan(22.5), 5.9, 8.6);
    translate([0, -inner - 0.1, 0]) slope(2 * (inner + 0.1) * tan(22.5), inner + 0.1, 8.6, 10.55, corner = tan(22.5));
  }
  translate([0, 0, 10.5]) finial(1.8);
  material("york-stone") rotate(22.5) translate([0, 0, -0.3]) cylinder(r = OCTAGON / cos(22.5) - 0.3, h = 0.35, $fn = 8);
}
// The short passage between two blocks, along y
module passage(x, y0, y1, half = 2.15) {
  for (s = [-1, 1]) {
    material(WHITE) box([x + s * half - 0.2, y0, -0.5], [x + s * half + 0.2, y1, PARAPET]);
    translate([x + s * half, (y0 + y1) / 2, 0]) rotate(s > 0 ? 90 : -90) slope(y1 - y0, half, PARAPET + 0.05, 5.3, corner = 0);
  }
  material("york-stone") box([x - half, y0, -0.3], [x + half, y1, 0.05]);
}

// What grows inside, only as shapes
module tree_inside(x, y, h, r) translate([x, y, 0]) {
  material("bark") cylinder(r1 = 0.22, r2 = 0.12, h = h * 0.75, $fn = 6);
  material("climbing-leaves") for (k = [0, 1]) translate([cos(k * 180 + x * 40) * r * 0.35, sin(k * 180 + x * 40) * r * 0.35, h * (0.74 + 0.12 * k)]) scale([1, 1, 0.75]) sphere(r * 0.75, $fn = 6);
}
module planting(p, tall) translate([p[0], p[1], 0]) for (i = [-1, 1], y = [-p[3] + 4 : 5 : p[3] - 4]) let (k = abs((y * 7.7 + i * 3.1) % 3)) {
  tree_inside(i * p[2] * 0.3, y * 0.78, tall - 1 - k * 1.2, 2.1);
  material("climbing-leaves") translate([i * p[2] * 0.72, y + 1.5, 0]) scale([p[2] * 0.13 + 0.4, 2, 1.9 + k * 0.5]) sphere(1, $fn = 6);
}

glasshouse(CENTRE, 8, 8.35, 12.2, 19.2);
glasshouse(NORTH, 2.65, 5.75, 8.8, 12.75);
glasshouse(SOUTH, 2.65, 5.75, 8.8, 12.1);
planting(CENTRE, 10.5);
planting(NORTH, 7.5);
planting(SOUTH, 7.5);

// the walls of the middle block: four bays each side of a passage at the ends, and seven each side of the great entrances
translate([CENTRE[0], CENTRE[1], 0]) {
  X = CENTRE[2];
  Y = CENTRE[3];
  for (s = [0, 180]) rotate(s) {
    wall_run([X, 6.1], [X, Y], 7);
    wall_run([X, -Y], [X, -6.1], 7);
    wall_run([-X, -Y], [-2.2, -Y], 5);
    wall_run([2.2, -Y], [X, -Y], 5);
    for (x = [-X, X]) translate([x, Y, 0]) corner_pier();
    porch_of_honour(X, X + 4.9, 6.1);
  }
}
for (p = [[NORTH, 0], [SOUTH, 180]]) translate([p[0][0], p[0][1], 0]) rotate(p[1]) {
  X = p[0][2];
  Y = p[0][3];
  wall_run([X, -Y], [X, Y], 9);
  wall_run([-X, Y], [-X, -Y], 9);
  wall_run([X, Y], [2.3, Y], 2);
  wall_run([-2.3, Y], [-X, Y], 2);
  wall_run([-X, -Y], [-2.2, -Y], 2);
  wall_run([2.2, -Y], [X, -Y], 2);
  for (x = [-X, X], y = [-Y, Y]) translate([x, y, 0]) corner_pier(y > 0 ? 6.3 : 6.0);
  end_porch(Y, Y + 2.3);
}
for (o = OCTAGONS) translate([o[0], o[1], 0]) octagon_house();
passage(0.3, 32.8, 35.6);
passage(0.4, 50.8, 53.5);
passage(-0.5, -34.9, -31.8);
passage(-0.5, -53.4, -50.1);

// Steps down the grass bank from both ends. Where the bank is and how high are from the laser, and the steps from a photograph
module flight(from, to, down, wide = 4.2) {
  n = 7;
  material("weathered-concrete") {
    for (i = [0 : n - 1]) let (d = (to - from) / n) translate([-wide / 2, from + i * d, -down - 0.6]) cube([wide, d + 0.02, down + 0.63 - (i + 1) * down / n]);
    for (s = [-1, 1]) hull() {
      translate([s * (wide / 2 + 0.25) - 0.25, from - 0.3, -down - 0.6]) cube([0.5, 0.2, down + 0.75]);
      translate([s * (wide / 2 + 0.25) - 0.25, to + 0.1, -down - 0.6]) cube([0.5, 0.2, 0.9]);
    }
  }
}
translate([NORTH[0], 0, 0]) flight(98.9, 103.3, 1.38);
material("weathered-concrete") box([NORTH[0] - 2.1, 97.4, -0.6], [NORTH[0] + 2.1, 98.95, 0.03]);
translate([SOUTH[0], 0, 0]) rotate(180) flight(97.7, 102.9, 1.38);
