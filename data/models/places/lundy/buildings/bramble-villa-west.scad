use <openheritage-1.scad>

// Half of a wooden house shaped like an H. The other half is the other villa. Measured on the 2024 laser survey, with the
// windows from commons-21920989 and commons-21920997. Both halves are drawn as one wing and half of the link, whose
// plain end is at y = 0. x is towards the sea.
B = "silvered-timber";
R = "slate";
S = "cream-paint";
EAST = false;

module window(wide = 1.05) casement_window(wide, 1.35, lights = 2, panes = [1, 1], frame = S, sides = S, sill = S);

// Drawn for the western villa, whose wing is towards minus y.
module villa() {
  openings() {
    union() {
      material(B) box([-5.6, -8.5, 0.9], [4.8, -3.1, 3.85]);
      material(B) box([-3.6, -3.2, 0.9], [2.4, 0, 3.85]);
      material("concrete") box([-5.65, -8.55, -1], [4.85, -3.05, 1.05]);
      material("concrete") box([-3.65, -3.2, -1], [2.45, 0, 1.05]);
    }
    for (x = [-4.6, -1.2, 2.4]) translate([x, -8.5, 1.9]) window(x < -4 ? 0.9 : 1.05);
    translate([4.8, -5.7, 1.9]) rotate(90) window();
    translate([3.6, -3.1, 1.9]) rotate(180) window();
    translate([2.4, -1.6, 1.15]) rotate(90) opening("flat", 0.9, 2.1, fill = "grey-boards", sides = B, depth = 0.1);
    translate([-5.6, -5.7, 1.9]) rotate(-90) window();
  }
  // The hipped roof of the wing, whose ridge ends in a little gable at each end.
  material(R) {
    hull() {
      box([-6.2, -9.1, 3.62], [5.4, -2.5, 3.72]);
      box([-3.9, -6.55, 5.05], [3.1, -5.05, 5.12]);
    }
    hull() {
      box([-3.95, -7, 4.75], [3.15, -4.6, 4.85]);
      box([-4.1, -5.81, 5.72], [3.3, -5.79, 5.8]);
    }
    // The roof of the link runs on into the slope of the wing.
    hull() {
      box([-4.3, -3.6, 3.62], [3.1, 0, 3.72]);
      box([-0.61, -5.6, 5.85], [-0.59, 0, 5.93]);
    }
  }
  material("dark-timber") for (x = [-4.02, 3.2]) translate([x, -5.8, 4.9]) rotate([90, 0, 90])
    translate([0, 0, -0.02]) linear_extrude(0.06) polygon([[-0.95, 0], [0.95, 0], [0, 0.76]]);
  material("aluminium") translate([1, -5.4, 5.3]) {
    cylinder(d = 0.28, h = 1, $fn = 12);
    translate([0, 0, 1]) cylinder(d = 0.4, h = 0.15, $fn = 12);
  }
  // The rail of the porch between the wings.
  material("timber") {
    for (z = [1.3, 2.05]) box([2.5, -2.95, z], [4.6, -2.88, z + 0.07]);
    for (x = [2.6 : 0.2 : 4.6]) box([x - 0.02, -2.93, 1], [x + 0.02, -2.89, 2.1]);
    box([2.4, -3.1, 0.95], [4.7, 0, 1.08]);
  }
}
if (EAST) mirror([0, 1, 0]) villa(); else villa();
