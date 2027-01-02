use <openheritage-1.scad>

// x is east and y is north, from the middle of the wheel's axle. Every place and size is from the laser survey of 2021.

WATER = -0.34;

module deck(x1, x2, y1, y2, top, thick = 0.6) translate([x1, y1, top - thick]) cube([x2 - x1, y2 - y1, thick]);

part("jetty") {
  material("concrete") hull() {
    deck(-70.5, -70, -6.9, 1, 0.03, 1);
    deck(-18.4, -17.9, -5.2, 2.9, 0.03, 1);
  }
  // the edge, and the floating deck along the south side
  material("dark-timber") hull() {
    translate([-70.3, 1, -0.35]) cube([0.1, 0.12, 0.3]);
    translate([-18, 2.9, -0.35]) cube([0.1, 0.12, 0.3]);
  }
  material("grey-boards") hull() {
    deck(-57, -56.5, -10.9, -8.2, 0.3);
    deck(-33.5, -33, -10, -7.4, 0.3);
  }
}

// Each finger of the marina, as [from, to, middle]
FINGERS = [[-60.5, -49.3, 48], [-64.5, -52.8, 40.2], [-70.5, -51.8, 32.6], [-71, -51.5, 24.6], [-71, -57.3, 16.9], [-71, -56.9, 9.2]];

// The walkway that they start from, which is where OpenStreetMap has it
WALK = [[-70.2, -0.2], [-71.1, 23.6], [-71.4, 34.7], [-67.7, 39.2], [-61, 47.2], [-54.5, 55], [-49, 57]];

part("fingers") {
  material("grey-boards") for (i = [0:len(WALK) - 2]) hull() for (p = [WALK[i], WALK[i + 1]])
    translate([p[0], p[1], -0.13]) cylinder(r = 0.85, h = 0.28, $fn = 12);
  for (f = FINGERS) {
    material("grey-boards") deck(f[0], f[1], f[2] - 0.85, f[2] + 0.85, 0.17, 0.25);
    material("black-iron") for (q = [-0.8, 0.72]) deck(f[0], f[1], f[2] + q, f[2] + q + 0.08, 0.12, 0.4);
    // the white posts that they end in
    material("white-paint") translate([f[1] - 0.2, f[2], -0.3]) cylinder(r = 0.1, h = 1.1, $fn = 8);
  }
  material("grey-boards") {
    deck(-49, -43, 55, 58.2, 0.15, 0.5);
    deck(4.6, 6, 50, 68, 0.12, 0.5);
  }
}

// A boat along x with its bow at the right. `cabin` is how far its roof is above the water.
module boat(long, wide, cabin, hull_colour, cabin_colour, top, sides = 5) {
  module plan(grow = 0) polygon([[-long / 2, -wide / 2 - grow], [long / 2 - 2, -wide / 2 - grow], [long / 2, -0.15], [long / 2, 0.15],
    [long / 2 - 2, wide / 2 + grow], [-long / 2, wide / 2 + grow]]);
  translate([0, 0, WATER]) {
    material(hull_colour) translate([0, 0, -0.3]) linear_extrude(1.05) plan();
    material(cabin_colour) {
      translate([0, 0, 0.72]) linear_extrude(0.1) plan(0.05);
      translate([-long / 2 + 1.2, -wide / 2 + 0.25, 0.75]) cube([long - 4.2, wide - 0.5, cabin - 0.85]);
    }
    material("window-glass") for (q = [-1, 1], i = [0:sides - 1]) let (w = (long - 5) / sides)
      translate([-long / 2 + 1.6 + i * w, q * (wide / 2 - 0.25) - 0.03, 0.75 + (cabin - 0.75) * 0.35]) cube([w * 0.6, 0.06, (cabin - 0.75) * 0.4]);
    material(top) translate([-long / 2 + 1.1, -wide / 2 + 0.15, cabin - 0.12]) cube([long - 4, wide - 0.3, 0.12]);
  }
}

part("boats") {
  translate([-58.6, 3.1, 0]) rotate(2) boat(19, 3.2, 2.5, "red-paint", "white-paint", "fresh-white-paint", 9);
  translate([-59.5, 30.6, 0]) rotate(1) boat(15, 2, 1.6, "dark-blue-paint", "dark-blue-paint", "grey-paint", 5);
  translate([10.4, 32.6, 0]) rotate(92) boat(19, 3.6, 2.6, "red-paint", "white-paint", "fresh-white-paint", 9);
}
