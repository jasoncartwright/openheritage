use <openheritage-1.scad>

// The memorial on the shore, by Doug Cocker. It faces minus y, and through it you look up the loch. The ring is 3 metres high,
// from the National Trust for Scotland, and everything else is measured against it in photographs.
OUT = 1.5;
IN = 0.87;
THICK = 0.5;
STEP = 0.26;              // the lower step
FLOOR = 0.52;             // the top of the base
REST = 0.76;              // how far the flat rest of the pyramid is below the middle of the ring
MID = FLOOR + OUT - 0.02;

module base(r, h, lean = 0.3) cylinder(r1 = r + lean, r2 = r, h = h, $fn = 20);

// the round base, with a wide step cut into its front
material("carved-grey-stone") difference() {
  translate([0, 0, -0.5]) base(2.32, FLOOR + 0.47, 0.35);
  translate([-1.75, -4, STEP]) cube([3.5, 2.55, 1]);
}
material("bare-rock") {
  difference() {
    translate([0, 0, FLOOR - 0.04]) cylinder(r = 2.34, h = 0.04, $fn = 20);
    translate([-1.75, -4, 0]) cube([3.5, 2.55, 1]);
  }
  intersection() {
    translate([0, 0, STEP - 0.01]) cylinder(r = 2.42, h = 0.03, $fn = 20);
    translate([-1.74, -3, 0]) cube([3.48, 1.56, 1]);
  }
}
material("grey-green-bronze") {
  // the ring, whose opening has a flat rest at its foot
  translate([0, THICK / 2, MID]) rotate([90, 0, 0]) linear_extrude(THICK) difference() {
    circle(OUT, $fn = 72);
    difference() { circle(IN, $fn = 64); translate([-1, -REST - 1]) square([2, 1]); }
  }
  translate([-0.5, -THICK / 2 + 0.02, FLOOR - 0.1]) cube([1, THICK - 0.04, 0.16]);
  // the mountain in it
  translate([0, 0, MID - REST]) polyhedron(
    [[-0.42, -THICK / 2, -0.01], [0.42, -THICK / 2, -0.01], [0.42, THICK / 2, -0.01], [-0.42, THICK / 2, -0.01], [0, 0, 0.64]],
    [[0, 1, 2, 3], [1, 0, 4], [2, 1, 4], [3, 2, 4], [0, 3, 4]]);
}
// the joints between its stones
material("shadow") for (s = [-1, 1], z = [0.62, -0.7]) translate([s * (z > 0 ? 1.21 : 1.1), 0, MID + z]) cube([z > 0 ? 0.32 : 0.44, THICK + 0.01, 0.012], center = true);
// the low round stone in the path, with words cut round its edge
translate([0.3, -7, 0]) {
  material("bare-rock") difference() {
    union() { translate([0, 0, -0.3]) scale([1, 0.85, 1]) cylinder(r1 = 0.66, r2 = 0.62, h = 0.48, $fn = 24); translate([0, 0, 0.18]) scale([1, 0.85, 0.24]) sphere(r = 0.62, $fn = 24); }
  }
}
