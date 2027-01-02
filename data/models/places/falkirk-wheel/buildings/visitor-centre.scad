use <openheritage-1.scad>

// The axes are the wheel's, and zero is near the foot of the glass front.
// Heights and the curve of the crest are from the laser survey of 2021.

FRONT = -2.55;  // where the roof begins
FOOT = 0.5;  // height of the lower edge of the roof, which then climbs at 45 degrees
// The crest: [along, how far back from the front]
CREST = [[-24.5, 0.1], [-22, 2.05], [-18, 5.05], [-14, 7.25], [-10, 8.85], [-6, 10.25], [-2, 11.15], [2, 11.85], [6, 12.35],
  [10, 12.85], [14, 13], [18, 13.05], [22, 12.9], [26, 12.6], [30, 12.2], [34, 11.6], [38, 10.65], [42, 9.5], [46, 7.9],
  [50, 5.85], [54, 3.15], [57.5, 0.1]];
LEAN = 2;  // how steeply the timber wall comes down behind
S = sqrt(2);

module on_roof() translate([0, 0, FOOT]) rotate([0, -45, 0]) children();  // x then climbs the slope

module slope(inset = 0) polygon(concat([for (c = CREST) [max(c[1] * S - inset, 0), c[0] + (c[0] < 18 ? inset : -inset)]], [[0, 57.5 - inset], [0, -24.5 + inset]]));

part("hall") translate([FRONT, 0, 0]) {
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
      union() { translate([0.3, -30]) square([22, 48]); translate([0.3, 17]) square([12.4, 13]); translate([0.3, 29]) square([8.4, 30]); }
    }
    material("lead") intersection() {
      translate([0, 0, 0.1]) linear_extrude(0.2) slope(0.5);
      union() {
        for (y = [-22:2:58]) translate([0, y - 0.04, 0]) cube([20, 0.08, 1]);
        for (x = [0.3:1.9:19]) translate([x - 0.04, -26, 0]) cube([0.08, 86, 1]);
      }
    }
  }
  material("grey-paint") translate([-0.15, -24.3, -0.5]) cube([0.3, 81.5, FOOT + 0.5]);
  // the two porches
  for (y = [17, 38]) {
    material("grey-paint") translate([-1, y, 2.9]) cube([5, 5, 0.25]);
    material("glass-wall") translate([-0.7, y + 0.25, -0.5]) cube([4, 4.5, 3.45]);
  }
}

part("offices") {
  material("white-render") difference() {
    union() {
      translate([8.5, 21.8, -0.5]) cube([11.4, 11.1, 6.4]);
      translate([19.7, 23.2, -0.5]) cube([7.25, 29.9, 8.35]);
      translate([19.7, 53, -0.5]) cube([7.25, 12, 5]);
    }
    translate([20, 23.5, 7.45]) cube([6.65, 29.3, 1]);
    translate([20, 53.3, 4.05]) cube([6.65, 11.4, 1]);
  }
  material("weathered-lead") {
    translate([20, 23.5, 7.3]) cube([6.65, 29.3, 0.17]);
    translate([20, 53.3, 3.9]) cube([6.65, 11.4, 0.17]);
    translate([8.6, 22, 5.8]) cube([11, 10.7, 0.15]);
  }
  material("window-glass") {
    for (y = [25:3.4:50]) for (z = [1.2, 4.9]) translate([26.9, y, z]) cube([0.1, 2.6, 1.3]);
    for (y = [54.6:3.4:62]) translate([26.9, y, 1.4]) cube([0.1, 2.6, 1.3]);
    for (y = [35:3.4:50]) translate([19.65, y, 4.9]) cube([0.1, 2.6, 1.3]);
  }
}
