use <openheritage-1.scad>

// The Ordnance Survey's pillar on the summit. Its shape is from photographs, and its size is the usual one for such a pillar.
FOOT = 0.61;
TOP = 0.4;
HIGH = 1.2;

// the rough foot that holds it to the rock
material("concrete") hull() {
  translate([0, 0, -0.6]) linear_extrude(0.1) square(1, center = true);
  translate([0.03, 0, 0.07]) linear_extrude(0.02) polygon([[-0.42, -0.36], [-0.3, -0.45], [0.38, -0.42], [0.45, -0.1], [0.42, 0.38], [0.1, 0.44], [-0.38, 0.4]]);
}
material("concrete") {
  translate([0, 0, 0.05]) linear_extrude(HIGH - 0.05, scale = TOP / FOOT) square(FOOT, center = true);
}
// the plate with its number, low down on one side, and the metal fitting on top for the surveyor's instrument
material("bronze") {
  translate([0, -FOOT / 2 + 0.03, 0.27]) rotate([-5, 0, 0]) box([-0.045, -0.02, 0], [0.045, 0.05, 0.17]);
  translate([0, 0, HIGH - 0.01]) cylinder(r = 0.09, h = 0.025, $fn = 16);
}
