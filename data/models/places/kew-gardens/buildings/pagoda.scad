// The Great Pagoda. Lengths are in metres, and zero is the paving at its foot, 7.2 m above sea level.
// William Chambers printed its sizes in 1763, in feet: an octagon 49 across, then ten storeys, the lowest 26 across and 18 high,
// and each one after it a foot less both ways. The laser survey has every roof within half a metre of where that puts it.

use <openheritage-1.scad>

FT = 0.3048;
STOREYS = 10;
function across(n) = (27 - n) * FT;                    // from flat to flat of storey n, which counts from 1
function high(n) = (19 - n) * FT;
function foot(n) = n == 1 ? 0 : foot(n - 1) + high(n - 1);
EAVE = [8.35, 5.3, 5.0, 4.68, 4.5, 4.25, 4.05, 3.9, 3.72, 3.6];  // middle to eave, from the survey and a photograph of 2022
RAIL = [0, 4.45, 4.15, 3.95, 3.75, 3.6, 3.45, 3.3, 3.2, 3.1];    // middle to the railing of storey n

PORTICO = 7.47;    // 49 feet across
COLUMN = 3.75;
DRAGONS = true;
WINDOWS_TURN = 0;  // windows are on every other side, and niches on the rest

module octagon(half) { circle(r = half / cos(22.5), $fn = 8); }
module faces() { for (k = [0 : 7]) rotate(k * 45) children(); }
// Everything octagonal is turned so that its sides face along x and y
module prism(half, z0, z1, top) { rotate(22.5) translate([0, 0, z0]) linear_extrude(z1 - z0, scale = (top == undef ? half : top) / half) octagon(half); }

// A wall of one side, in which x runs along it and minus y points out
module side(half) { translate([half, 0, 0]) rotate(90) children(); }

module dragon(s, wings = false) {
  // points along x, away from the building, with its tail up
  scale(s) {
    material("dark-green-paint") {
      hull() { translate([-0.15, 0, 0.16]) sphere(0.14, $fn = wings ? 7 : 5); translate([0.2, 0, 0.2]) sphere(0.16, $fn = wings ? 7 : 5); }
      hull() { translate([0.2, 0, 0.22]) sphere(0.13, $fn = wings ? 6 : 5); translate([0.47, 0, 0.4]) sphere(0.08, $fn = wings ? 6 : 5); }
      hull() { translate([0.47, 0, 0.42]) sphere(0.1, $fn = wings ? 6 : 5); translate([0.72, 0, 0.36]) sphere(0.055, $fn = wings ? 6 : 5); }
      hull() { translate([-0.15, 0, 0.16]) sphere(0.1, $fn = wings ? 6 : 5); translate([-0.5, 0, 0.14]) sphere(0.055, $fn = 5); }
      hull() { translate([-0.5, 0, 0.14]) sphere(0.055, $fn = 5); translate([-0.68, 0, 0.42]) sphere(0.03, $fn = 5); }
      if (wings) for (y = [-0.16, 0.16], x = [-0.12, 0.26]) hull() { translate([x, y * 0.6, 0.16]) sphere(0.06, $fn = 5); translate([x + 0.06, y * 1.3, -0.04]) sphere(0.05, $fn = 5); }
    }
    for (m = [0, 1]) mirror([0, m, 0]) translate([0.0, 0.12, 0.26]) rotate([58, 0, 0]) if (!wings) {
      material("gilding") linear_extrude(0.03) polygon([[0.16, 0], [0.12, 0.3], [-0.2, 0.5], [-0.42, 0.42], [-0.16, 0]]);
      material("deep-blue-paint") translate([0, 0, -0.02]) linear_extrude(0.07) polygon([[0.04, 0.08], [0.0, 0.25], [-0.2, 0.37], [-0.28, 0.33], [-0.1, 0.08]]);
    }
    material("gilding") {
      if (wings) for (m = [0, 1]) mirror([0, m, 0]) translate([0.02, 0.08, 0.28]) rotate([68, 0, -12]) linear_extrude(0.03)
        polygon([[0.16, 0], [0.3, 0.5], [0.12, 0.95], [-0.02, 0.62], [-0.16, 0.86], [-0.2, 0.52], [-0.38, 0.6], [-0.3, 0.25], [-0.1, 0]]);
      for (x = [-0.4 : wings ? 0.17 : 0.35 : 0.4]) translate([x, 0, x > 0.25 ? 0.42 : 0.28]) rotate([90, 0, 0]) linear_extrude(0.05, center = true) polygon([[-0.1, -0.08], [0.1, -0.08], [-0.05, 0.17]]);
      translate([0.5, 0, 0.5]) rotate([0, -35, 0]) cube([0.22, 0.2, 0.06], center = true);
      hull() { translate([0.28, 0, 0.12]) sphere(0.11, $fn = wings ? 6 : 5); translate([-0.1, 0, 0.06]) sphere(0.1, $fn = wings ? 6 : 5); }
      translate([0.7, 0, 0.3]) cube([0.16, 0.1, 0.05], center = true);
    }
  }
}

// The open railing, with the crossed bars of a Chinese fret
module fret(length, h = 0.95, t = 0.055) {
  n = max(3, round(length / 0.85));
  w = length / n;
  module flat(x0, z0, x1, z1) { translate([x0 - t / 2, z0 - t / 2]) square([x1 - x0 + t, z1 - z0 + t]); }
  translate([0, t / 2, 0]) rotate([90, 0, 0]) linear_extrude(t) {
    for (z = [0.1, h]) flat(-length / 2, z, length / 2, z);
    for (i = [0 : n]) flat(-length / 2 + i * w, 0, -length / 2 + i * w, h);
    for (i = [0 : n - 1]) let (x = -length / 2 + i * w, m = i % 2 ? 0.66 : 0.4) {
      flat(x, m, x + w, m);
      flat(x + w / 2, i % 2 ? 0.1 : 0.4, x + w / 2, i % 2 ? 0.66 : h);
    }
  }
}

// The brick body, with a niche or a window on each side
module body(n) {
  half = across(n) / 2;
  z = foot(n);
  h = high(n);
  w = 1.5 * across(n) / across(2);
  top = min(3.15, h * 0.66);
  openings() {
    material("dark-brown-brick") prism(half, z - (n == 1 ? 0.5 : 0.6), z + h - 0.1);
    for (k = [0 : 7]) rotate(k * 45 + WINDOWS_TURN) side(half) translate([0, 0, z]) {
      if (n == 1) {
        if (k % 2) opening("round", 1.5, 3.3, depth = 0.35, fill = "dark-brick", sides = "dark-brick");
        else opening("round", 1.25, 3.3, depth = 0.3, fill = "dark-red-paint", sides = "dark-brown-brick");
      } else if (n == 10) {
        if (k % 2) translate([0, 0, 0.1]) opening("flat", 1.0, 1.55, depth = 0.25, fill = "dark-brick", sides = "dark-brick");
        else translate([0, 0, 0.1]) opening("flat", 1.0, 1.55, depth = 0.15, fill = "window-glass", sides = "warm-cream-paint");
      } else if (k % 2) opening("round", w, top, depth = 0.35, fill = "dark-brick", sides = "dark-brick");
      else opening("round", w * 0.85, top * 0.97, depth = 0.22, fill = "window-glass", sides = "dark-brown-brick");
    }
  }
  // frames of the windows
  if (n > 1) for (k = [0, 2, 4, 6]) rotate(k * 45 + WINDOWS_TURN) side(half - 0.17) translate([0, 0, z]) material("warm-cream-paint") {
    ww = n == 10 ? 1.0 : w * 0.85;
    hh = n == 10 ? 1.65 : top * 0.97;
    rotate([90, 0, 0]) linear_extrude(0.06) difference() {
      if (n == 10) translate([-ww / 2, 0]) square([ww, hh]); else arch("round", ww, hh);
      if (n == 10) translate([-ww / 2 + 0.1, 0]) square([ww - 0.2, hh - 0.1]); else offset(delta = -0.1) arch("round", ww, hh);
    }
    spring = n == 10 ? hh * 0.55 : hh - ww / 2;
    translate([-ww / 2, -0.06, spring - 0.05]) cube([ww, 0.06, 0.09]);
    translate([-0.03, -0.06, 0]) cube([0.06, 0.06, n == 10 ? hh : hh - 0.05]);
    if (n < 10) for (t = [45, -45]) translate([0, -0.03, spring]) rotate([0, t, 0]) translate([-0.02, -0.03, 0]) cube([0.04, 0.06, ww / 2 - 0.05]);
  }
  // the door has a light over it
  if (n == 1) for (k = [0, 2, 4, 6]) rotate(k * 45 + WINDOWS_TURN) side(half - 0.24) material("warm-cream-paint") translate([-0.62, -0.06, 2.45]) cube([1.24, 0.06, 0.16]);
}

// The roof over storey n. Under it, steps come out one by one, each with a thin pale edge
module roof(n) {
  top = foot(n) + high(n);
  inner = across(n) / 2 - 0.05;
  eave = EAVE[n - 1];
  rise = n == 1 ? 1.75 : min(1.1, 0.24 * high(n) + 0.02);
  edge = top - rise;
  under = n == 1 ? 0 : 0.85 * high(n) / high(2) + 0.12;
  steps = 6;
  for (i = [0 : steps - 1]) if (n > 1) let (o = inner + 0.15 + (eave - 0.12 - inner - 0.15) * (i + 1) / steps, z = edge - under + under * i / steps) {
    material("dark-green-paint") prism(o, z, z + under / steps + 0.01);
    material("warm-cream-paint") prism(o + 0.02, z + 0.01, z + 0.58 * under / steps);
  }
  // the slates curve, steeper towards the top
  material("dark-slate") {
    mid = n == 1 ? (eave + RAIL[1]) / 2 : 0;
    if (n == 1) {
      prism(eave, edge - 0.1, edge);
      prism(eave, edge, edge + 0.62, 6.4);
      prism(6.4, edge + 0.61, edge + 1.17, 5.35);
      prism(5.35, edge + 1.16, top, 4.45);
    } else if (n < 10) {
      prism(eave, edge, edge + 0.1);
      prism(eave, edge + 0.09, top - 0.03, RAIL[n]);
    } else {
      // The last roof, from the survey: 0.5 m up it is 2.7 from the middle, and then it sweeps up to the spire
      prism(eave, 40.9, 41.0);
      prism(eave, 40.99, 41.4, 2.7);
      prism(2.7, 41.39, 42.45, 1.5);
    }
  }
  if (n == 10) {
    material("carriage-maroon") { prism(1.52, 42.42, 43.1, 0.95); prism(0.95, 43.09, 43.9, 0.58); prism(0.58, 43.89, 44.5, 0.42); }
  }
  // a purple strip down each hip of the lowest roof
  if (n == 1) faces() rotate(22.5) material("carriage-maroon") {
    c = 1 / cos(22.5);
    bar([4.45 * c, 0, top + 0.02], [5.35 * c, 0, edge + 1.18], 0.16);
    bar([5.35 * c, 0, edge + 1.18], [6.4 * c, 0, edge + 0.63], 0.16);
    bar([6.4 * c, 0, edge + 0.63], [eave * c, 0, edge + 0.02], 0.16);
  }
  if (DRAGONS) faces() rotate(22.5) translate([(eave - (n == 1 ? 0.95 : 0.3)) / cos(22.5), 0, edge + (n == 1 ? 0.33 : 0.12)]) dragon(n == 1 ? 1.45 : 1.3 - n * 0.045, n == 1);
}

module portico() {
  material("york-stone") prism(PORTICO + 0.35, -0.5, 0.06);
  side_of = 2 * PORTICO * tan(22.5) - 0.35;
  faces() for (i = [0 : 2]) translate([PORTICO - 0.05, -side_of / 2 + i * side_of / 3, 0.06]) material("warm-cream-paint") {
    cylinder(r = 0.24, h = 0.14, $fn = 10);
    translate([0, 0, 0.14]) cylinder(r1 = 0.17, r2 = 0.145, h = COLUMN - 0.36, $fn = 10);
    translate([0, 0, COLUMN - 0.24]) cylinder(r = 0.2, h = 0.12, $fn = 10);
  }
  material("warm-cream-paint") difference() { prism(PORTICO + 0.12, COLUMN - 0.08, COLUMN + 0.12); prism(PORTICO - 0.2, COLUMN - 0.2, COLUMN + 0.3); }
}

// The gilded spire, 17 feet high, a mast with rings that grow smaller
module spire() {
  z = 44.4;
  material("gilding") {
    translate([0, 0, z]) cylinder(r1 = 0.1, r2 = 0.03, h = 5.28, $fn = 8);
    translate([0, 0, z]) cylinder(r1 = 0.5, r2 = 0.38, h = 0.16, $fn = 12);
    for (i = [0 : 13]) let (r = 0.47 - i * 0.027) translate([0, 0, z + 0.35 + i * 0.3]) difference() {
      cylinder(r = r, h = 0.06, $fn = 12);
      translate([0, 0, -0.1]) cylinder(r = r - 0.06, h = 0.3, $fn = 12);
    }
    for (k = [0 : 3]) rotate(k * 90) bar([0.45, 0, z + 0.3], [0.12, 0, z + 4.4], 0.05);
    translate([0, 0, z + 4.5]) sphere(0.14, $fn = 8);
  }
}

portico();
for (n = [1 : STOREYS]) {
  body(n);
  roof(n);
  if (n > 1) faces() side(RAIL[n - 1]) translate([0, 0, foot(n) - 0.02]) material("pale-pink-render") fret(2 * RAIL[n - 1] * tan(22.5));
}
spire();
