use <openheritage-1.scad>

// The axes are the wheel's, and zero is at the foot of the glass front.
// Heights and the curve of the crest are from the laser survey of 2021.

FOOT = 1.5;  // height of the lower edge of the roof, which then climbs at 45 degrees
// The crest: [along, how far back from the front]
CREST = [[-24.5, 0.3], [-21, 1.7], [-16, 4], [-10, 6.5], [-4, 8.5], [2, 10], [8, 10.95], [14, 11.5], [20, 11.7], [26, 11.4],
  [32, 10.7], [38, 9.4], [44, 7.6], [50, 5.4], [55, 3], [59, 0.3]];
LEAN = 2.4;  // how steeply the timber wall comes down behind
S = sqrt(2);

module on_roof() translate([0, 0, FOOT]) rotate([0, -45, 0]) children();  // x then climbs the slope

module slope(inset = 0) polygon(concat([for (c = CREST) [max(c[1] * S - inset, 0), c[0] + (c[0] < 18 ? inset : -inset)]], [[0, 59 - inset], [0, -24.5 + inset]]));

part("hall") {
  material("silvered-timber") hull() for (c = CREST) {
    translate([c[1], c[0], FOOT + c[1]]) cube(0.01);
    translate([c[1] + (FOOT + c[1]) / LEAN, c[0], -0.5]) cube(0.01);
    translate([0, c[0], -0.5]) cube(0.01);
    translate([0, c[0], FOOT]) cube(0.01);
  }
  // the pale metal of the rim and of the upper part of the roof
  material("white-paint") on_roof() translate([0, 0, -0.1]) linear_extrude(0.28) slope();
  // the glass, which comes further up at the end beside the wheel
  on_roof() {
    material("window-glass") translate([0, 0, 0.1]) linear_extrude(0.12) intersection() {
      slope(1);
      union() { translate([0.3, -30]) square([20, 48]); translate([0.3, 17]) square([11, 13]); translate([0.3, 29]) square([7, 30]); }
    }
    material("lead") intersection() {
      translate([0, 0, 0.1]) linear_extrude(0.2) slope(0.5);
      union() {
        for (y = [-22:2:58]) translate([0, y - 0.04, 0]) cube([18, 0.08, 1]);
        for (x = [0.3:1.9:17]) translate([x - 0.04, -26, 0]) cube([0.08, 86, 1]);
      }
    }
  }
  material("grey-paint") translate([-0.15, -24.3, -0.5]) cube([0.3, 83, FOOT + 0.5]);
  // the two porches
  for (y = [17, 38]) {
    material("grey-paint") translate([-1.8, y, 2.9]) cube([6, 5, 0.25]);
    material("glass-wall") translate([-1.5, y + 0.25, -0.5]) cube([5, 4.5, 3.45]);
  }
}

part("offices") {
  material("white-render") {
    translate([8, 24.8, -0.5]) cube([14.5, 8.7, 6.2]);
    translate([22, 24, -0.5]) cube([8.1, 30, 8.4]);
    translate([22, 53.9, -0.5]) cube([8.1, 11.8, 5]);
  }
  material("weathered-lead") {
    translate([22.3, 24.3, 7.75]) cube([7.5, 29.3, 0.2]);
    translate([22.3, 54.2, 4.4]) cube([7.5, 11.2, 0.15]);
    translate([8.1, 25, 5.6]) cube([13.8, 8.3, 0.15]);
  }
  material("window-glass") {
    for (y = [26:3.4:50]) for (z = [1.2, 4.9]) translate([30.05, y, z]) cube([0.1, 2.6, 1.3]);
    for (y = [55.5:3.4:63]) translate([30.05, y, 1.4]) cube([0.1, 2.6, 1.3]);
    for (y = [36:3.4:50]) translate([21.95, y, 4.9]) cube([0.1, 2.6, 1.3]);
  }
}
