// The Victoria Memorial: pedestal, pylon, platform, steps, two basins and their fountains. Its sculptures have files of their own.
// -y looks down The Mall. Zero is the platform round the pedestal. Heights and the plan are from the laser surveys of 2018 and
// 2020, and the trim is from photographs.
use <openheritage-1.scad>

stone = "marble";
platform = 15.3;    // radius
basin = 24.7;       // radius of the water
water = -2.25;
ground = -1.95;     // the paving outside
parapet = 1;        // top of the walls round the platform
podium = 4.78;      // where the marble groups stand

module quarter() for (x = [0, 1], y = [0, 1]) mirror([x, 0, 0]) mirror([0, y, 0]) children();
module ends() for (y = [0, 1]) mirror([0, y, 0]) children();
module sides() for (x = [0, 1]) mirror([x, 0, 0]) children();
module up(from, to) translate([0, 0, from]) linear_extrude(to - from) children();

// Between the basins the steps fill a gap that widens outwards
module gap(more = 0) ends() polygon([[-6.4 - more, 0], [-6.4 - more, 15.6], [-10.1 - more, 24.4], [-10.3 - more, 27], [10.3 + more, 27],
  [10.1 + more, 24.4], [6.4 + more, 15.6], [6.4 + more, 0]]);

// Four rounded sides with square corners between them
module clover(out) union() {
  for (a = [0:90:270]) rotate(a) translate([0, 1.7]) circle(3.3 + out, $fn = 56);
  square((3.7 + out) * 2, center = true);
}

translate([-0.1, 0.3, 0]) {
  // Platform and steps
  material("paving") {
    up(-3.4, 0) circle(platform - 0.4, $fn = 90);
    for (i = [0:7]) up(-3.4, -0.02 - i * 0.16) intersection() { circle(16.6 + i * 0.6, $fn = 90); gap(); }
    for (i = [0:3]) up(-3.4, -1.3 - i * 0.15) intersection() { circle(24 + i * 0.5, $fn = 90); gap(0.2); }
    up(-3.4, ground) difference() { circle(26.4, $fn = 90); circle(basin, $fn = 90); }
    for (i = [0:2]) up(-0.2, 0.2 + i * 0.2) offset(1.7 - i * 0.55) clover(0.9);
  }

  // Basins
  sides() {
    material("still-water") up(-3, water) difference() { circle(basin + 0.1, $fn = 90); circle(platform - 0.5, $fn = 60); translate([-30, -30]) square([30, 60]); gap(); }
    material(stone) {
      up(-3.4, ground + 0.45) difference() { circle(25.4, $fn = 90); circle(basin, $fn = 90); translate([-30, -30]) square([30, 60]); gap(); }
      up(ground + 0.4, ground + 0.6) difference() { circle(25.5, $fn = 90); circle(basin - 0.15, $fn = 90); translate([-30, -30]) square([30, 60]); gap(); }
      // The wall round the platform, then along the steps to the lions. [from, to, how far it stands out]
      for (z = [[-3.4, parapet - 0.3, 0], [-2.6, -1.75, 0.18], [parapet - 0.32, parapet - 0.14, 0.14], [parapet - 0.15, parapet, 0.22]]) up(z[0], z[1]) {
        difference() {
          circle(platform + z[2], $fn = 90);
          circle(platform - 0.65 - (z[0] > 0 ? z[2] : 0), $fn = 90);
          translate([-30, -30]) square([30, 60]);
          gap(0.35);
        }
        ends() {
          hull() { translate([6.75, 14]) circle(0.55 + z[2], $fn = 18); translate([6.6, 15.8]) circle(0.38 + z[2], $fn = 18); }
          hull() { translate([6.6, 15.8]) circle(0.38 + z[2], $fn = 18); translate([8.9, 21.2]) circle(0.38 + z[2], $fn = 18); }
        }
      }
      // Pedestals of the lions
      ends() translate([9.55, 22.5, 0]) rotate(-23) for (z = [[-3.4, 0.75, 0], [-3.4, -1.2, 0.16], [0.55, 0.72, 0.1], [0.7, 0.95, 0.2]])
        box([-0.95 - z[2], -2.05 - z[2], z[0]], [0.95 + z[2], 2.05 + z[2], z[1]]);
      // Panels of the wall, whose carvings are in victoria-memorial-reliefs
      for (a = [-46, -28, 28, 46]) rotate(a) for (y = [-2.4, 2.4]) translate([sqrt(platform * platform - y * y), y, 0]) box([-0.1, -0.12, -1.8], [0.13, 0.12, 0.7]);
    }
    fountain();
  }

  // Pedestal
  material(stone) {
    for (z = [[0.5, 1.15, 0.6], [1.15, 1.4, 0.45], [1.4, 1.65, 0.25], [1.65, 3.95, 0], [3.95, 4.15, 0.14], [4.15, 4.4, 0.3], [4.4, 4.6, 0.5], [4.6, podium, 0.38]]) up(z[0], z[1]) clover(z[2]);
    // A ship's prow with a figurehead at each corner
    quarter() translate([3.6, 3.6, 0]) rotate(45) {
      hull() { box([-0.6, -0.95, 1.5], [0.1, 0.95, 2.9]); box([0.9, -0.1, 1.5], [1.15, 0.1, 2.1]); box([1.2, -0.06, 2.7], [1.45, 0.06, 2.95]); }
      bar([1.35, 0, 2.8], [1.1, 0, 3.5], 0.2);
      bar([1.1, 0, 3.45], [0.6, 0, 3.7], 0.22);
      for (s = [-1, 1]) {
        bar([0.5, s * 0.75, 1.7], [0.45, s * 0.62, 2.55], 0.34);
        translate([0.5, s * 0.66, 2.85]) sphere(0.19, $fn = 10);
        bar([0.45, s * 0.62, 2.5], [1, s * 0.25, 2.65], 0.14);
      }
    }
    // Drums under the Queen and the mother
    for (d = [[-2.85, 6.72], [2.85, 6.1]]) translate([0, d[0], 0]) {
      turned([[2, podium - 0.05], [2, podium + 0.2], [1.85, podium + 0.35], [1.75, d[1] - 0.45], [1.9, d[1] - 0.3], [1.9, d[1]], [0, d[1]]], sides = 40);
      box([-1.9, d[0] > 0 ? -1.6 : 0, podium - 0.05], [1.9, d[0] > 0 ? 0 : 1.6, d[1] - 0.5]);
    }
  }
  pylon();
}

module fountain() {
  x = 17.3;   // face of the fountain
  material(stone) {
    box([14.6, -4.1, -3.4], [x - 0.35, 4.1, parapet - 0.3]);
    for (z = [[-3.4, -1.1, 0.12], [0.55, 0.75, 0.1], [0.73, parapet, 0.25]]) box([14.5, -4.1 - z[2], z[0]], [x - 0.35 + z[2], 4.1 + z[2], z[1]]);
    // Middle bay under a low curved pediment
    difference() {
      box([15, -2.35, -3.4], [x, 2.35, parapet - 0.2]);
      box([x - 0.25, -1.65, -1.15], [x + 1, 1.65, 0.5]);
    }
    for (b = [[3.05, 0.95, 0.32, 0.1], [2.85, 0.95, 0, 0.3]]) translate([14.7, 0, 0]) rotate([90, 0, 90]) linear_extrude(x - 14.7 + b[3]) intersection() {
      difference() { translate([0, -2.98]) circle(5.0 - b[2] * 0.6, $fn = 60); if (b[2] == 0) translate([0, -2.98]) circle(4.72, $fn = 60); }
      translate([-b[0], 0.72]) square([b[0] * 2, 2]);
    }
    for (y = [-3.55, -2.75, 2.75, 3.55]) translate([x - 0.35, y, -1.1]) {
      cylinder(r = 0.3, h = 1.65, $fn = 14);
      cylinder(r = 0.37, h = 0.22, $fn = 14);
      translate([0, 0, 1.5]) cylinder(r = 0.37, h = 0.16, $fn = 14);
    }
    // Three steps for the water to fall down
    for (i = [0:2]) translate([x - 0.5, 0, -3.2]) linear_extrude(2 - i * 0.33) scale([0.55 + i * 0.13, 1.03 + i * 0.1]) circle(3.6, $fn = 44);
  }
  material("dark-bronze") {
    box([x - 0.3, -1.66, -1.16], [x - 0.2, 1.66, 0.51]);
  }
  material("white-water") for (y = [-1.2:0.4:1.2]) box([x - 0.12, y - 0.07, -1.25], [x - 0.08, y + 0.07, -0.85]);
}

module niche() {
  // Arch over a shell, on panelled piers
  translate([0, -1.9, 0]) {
    for (s = [-1, 1]) {
      box([s * 1.28 - 0.2, -0.2, 6.3], [s * 1.28 + 0.2, 0.1, 10.1]);
      box([s * 1.28 - 0.28, -0.26, 10.05], [s * 1.28 + 0.28, 0.1, 10.35]);
    }
    translate([0, 0.1, 10.35]) rotate([90, 0, 0]) {
      for (r = [[1.48, 1.3, 0.26], [1.3, 1.1, 0.18]]) linear_extrude(r[2]) intersection() {
        difference() { circle(r[0], $fn = 40); circle(r[1], $fn = 40); }
        translate([-2, 0]) square([4, 2]);
      }
      for (a = [10:20:170]) bar([0.12 * cos(a), 0.12 * sin(a), -0.72], [0.98 * cos(a), 0.98 * sin(a), -0.12], 0.13);
    }
    
  }
}

module eagle() translate([0, -1.95, 14.1]) {
  translate([0, -0.1, 0.42]) scale([0.2, 0.2, 0.34]) sphere(1, $fn = 10);
  translate([0, -0.24, 0.78]) sphere(0.12, $fn = 8);
  for (s = [-1, 1], i = [0:5]) bar([s * (0.12 + i * 0.1), 0, 0.62 - i * 0.03], [s * (0.5 + i * 0.24), 0.06, 0.08 + i * 0.05], 0.15);
}

module shield() translate([0, -1.8, 11.9]) {
  scale([0.42, 0.1, 0.6]) sphere(1, $fn = 14);
  for (s = [-1, 1]) { bar([s * 0.45, 0, 0.5], [s * 0.5, 0, -0.45], 0.14); bar([s * 0.5, 0, -0.45], [0, 0, -0.8], 0.14); }
  translate([0, 0, 0.72]) scale([0.3, 0.12, 0.18]) sphere(1, $fn = 10);
}

module pylon() {
  material(stone) {
    box([-2.35, -2.35, podium - 0.05], [2.35, 2.35, 6.3]);
    box([-2.45, -2.45, 6.2], [2.45, 2.45, 6.42]);
    difference() {
      hull() { box([-1.95, -1.95, 6.4], [1.95, 1.95, 6.45]); box([-1.72, -1.72, 12.85], [1.72, 1.72, 12.9]); }
      // Niches behind the Queen and the mother
      for (a = [0, 180]) rotate(a) translate([0, -2.05, 0]) scale([1, 0.85, 1]) {
        translate([0, 0, 6]) cylinder(r = 1.1, h = 4.36, $fn = 32);
        translate([0, 0, 10.35]) sphere(1.1, $fn = 32);
      }
    }
    quarter() hull() { box([1.3, 1.3, 6.4], [2.08, 2.08, 6.45]); box([1.25, 1.25, 12.85], [1.82, 1.82, 12.9]); }
    for (z = [[12.9, 13.1, 1.95], [13.1, 13.45, 1.85], [13.45, 13.65, 2.05], [13.65, 13.85, 2.3], [13.85, 14, 2.4]]) box([-z[2], -z[2], z[0]], [z[2], z[2], z[1]]);
    for (i = [-6:6], a = [0:90:270]) rotate(a) box([i * 0.3 - 0.07, -2.17, 13.42], [i * 0.3 + 0.07, -1.9, 13.6]);
    for (a = [0, 180]) rotate(a) { niche(); eagle(); }
    for (a = [90, 270]) rotate(a) { shield(); eagle(); }
  }
  material("green-lead") {
    box([-1.85, -1.85, 13.95], [1.85, 1.85, 14.5]);
    box([-1.6, -1.6, 14.45], [1.6, 1.6, 14.95]);
    hull() { box([-0.95, -1.25, 14.9], [0.95, 1.25, 15]); box([-0.72, -0.95, 16], [0.72, 0.95, 16.05]); }
  }
  material("gold-leaf") {
    turned([[0.66, 15.95], [0.5, 16.15], [0.42, 16.5], [0.62, 16.85], [0.5, 16.95], [0, 16.95]], sides = 20);
    for (a = [0:30:330]) rotate(a) bar([0.45, 0, 16.2], [0.62, 0, 16.85], 0.12);
    translate([0, 0, 17.45]) sphere(0.62, $fn = 28);
  }
}
