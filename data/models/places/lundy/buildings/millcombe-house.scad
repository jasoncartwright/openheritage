use <openheritage-1.scad>

// Zero is under the middle of the house and its front faces minus y, down the valley. Measured on the 2024 laser survey.
W = "white-render";
L = "weathered-lead";
FRONT = [[-9.5, -4.4], [9.4, 1.35]];
BACK = [[-7.5, 1.2], [6.6, 7.3]];
TOP = 7.85;
OUTLINE = [[-9.5,-4.4],[-3.1,-4.4],[-3.1,-4.6],[3.1,-4.6],[3.1,-4.4],[9.4,-4.4],[9.4,1.35],[6.6,1.35],[6.6,7.3],[-7.5,7.3],[-7.5,1.35],[-9.5,1.35]];

module sash() sash_window(1.05, 1.6, panes = [3, 2], sides = W, sill = W);
module low() sash_window(1.05, 1.9, panes = [3, 2], sides = W, sill = W);
module narrow(high) sash_window(0.55, high, panes = [1, 2], sides = W, sill = W);
// A window that was only ever a panel in the wall.
module blind(wide, high) opening("flat", wide, high, fill = W, sides = W, sill = W, ring_width = 0.08, depth = 0.1);

openings() {
  material(W) translate([0, 0, -1]) linear_extrude(TOP + 1) difference() {
    polygon(OUTLINE);
    offset(delta = -0.42) polygon(OUTLINE);
  }
  for (x = [-6.1, 6.1]) {
    translate([x, -4.4, 4.15]) sash();
    translate([x, -4.4, 0.95]) low();
  }
  for (x = [-1.85, 1.85]) {
    translate([x, -4.6, 4.15]) narrow(1.6);
    translate([x, -4.6, 0.95]) narrow(1.9);
  }
  translate([0, -4.6, 4.05]) blind(1.05, 1.75);
  translate([0, -4.6, 0.2]) opening("flat", 1, 2.25, fill = "deep-blue-paint", sides = W, depth = 0.25);
  // The ends.
  for (s = [-1, 1]) translate([s < 0 ? -9.5 : 9.4, -1.5, 0]) rotate(s * 90) {
    translate([0, 0, 4.05]) blind(1.05, 1.75);
    translate([0, 0, 0.95]) low();
  }
  // The back.
  for (x = [-4.9, 4.1]) translate([x, 7.3, 0]) rotate(180) {
    translate([0, 0, 4.15]) sash();
    translate([0, 0, 0.95]) low();
  }
  for (x = [-1.65, 0.85]) translate([x, 7.3, 4.15]) rotate(180) narrow(1.6);
  translate([-0.4, 7.3, 4.05]) rotate(180) blind(1.05, 1.75);
  translate([-0.4, 7.3, 0.3]) rotate(180) opening("flat", 0.95, 2.1, fill = "deep-blue-paint", sides = W, depth = 0.2);
}
// The roof falls inwards from the front and from the back to a gutter.
material(L) {
  translate([FRONT[0][0] + 0.3, 0, 0]) rotate([90, 0, 90]) linear_extrude(18.3)
    polygon([[-4.1, 7.5], [1.05, 6.6], [1.05, 6.4], [-4.1, 7.3]]);
  translate([BACK[0][0] + 0.3, 0, 0]) rotate([90, 0, 90]) linear_extrude(13.5)
    polygon([[1, 6.6], [7, 7.45], [7, 7.25], [1, 6.4]]);
  // Behind the pediment.
  hull() {
    box([-3.1, -4.3, 7.4], [3.1, -4.2, 7.9]);
    box([-0.05, -4.3, 8.7], [0.05, -4.2, 8.75]);
    box([-0.05, -0.9, 7], [0.05, -0.8, 7.05]);
  }
}
// The band under the parapet, and the lip along its top.
cornice(OUTLINE, 6.75, out = 0.1, high = 0.22, stone = W, kind = "plain", closed = true);
cornice(OUTLINE, TOP + 0.05, out = 0.16, high = 0.2, stone = W, kind = "plain", closed = true);
translate([0, -4.6, TOP]) pediment(6.3, 0.98, stone = W, out = 0.16, deep = 0.45);
// The hood over the door, on two brackets.
material(W) {
  box([-0.85, -5.05, 2.95], [0.85, -4.6, 3.1]);
  box([-0.7, -4.95, 2.85], [0.7, -4.6, 2.95]);
  for (x = [-0.72, 0.72]) box([x - 0.08, -4.9, 2.5], [x + 0.08, -4.6, 2.9]);
  for (x = [-0.66, 0.66]) box([x - 0.12, -4.68, 0.2], [x + 0.12, -4.6, 2.5]);
}
material("paving") box([-1.1, -5.9, -0.3], [1.1, -4.6, 0.25]);
for (c = [[-3.5, -1, 1.15], [2.6, -1.3, 1.15], [-1.5, 3.9, 1.5]]) translate([c[0], c[1], 6.6])
  chimney_stack([c[2], 0.65], 2.7, stone = W, trim = W, cap = "slab", bands = [2.25], pots = c[2] > 1.3 ? 4 : 3, pot_height = 0.7, clay = "yellow-brick");
material("window-glass") translate([0.9, 3.6, 7.05]) rotate([8, 0, 0]) cube([1.2, 0.9, 0.16]);

// The screens at the two sides of the lawn, each with a gate and a pier, and the low wall along the edge.
for (s = [-1, 1]) scale([s, 1, 1]) {
  openings() {
    material("white-render") {
      box([9.3, -3.75, -0.5], [10.9, -3.45, 2.35]);
      box([10.6, -7, -0.5], [10.9, -3.45, 2.35]);
    }
    translate([10.9, -5.2, 0]) rotate(90) opening("flat", 1, 2.1, sides = "white-render", depth = 0.5);
  }
  material("white-render") {
    box([10.55, -7, 2.35], [10.95, -3.4, 2.45]);
    box([10.2, -8, -0.5], [11.3, -7, 2.5]);
    box([10.1, -8.1, 2.5], [11.4, -6.9, 2.62]);
    translate([10.75, -6.9, 2.62]) rotate([90, 0, 0]) linear_extrude(1.2) polygon([[-0.65, 0], [0.65, 0], [0, 0.35]]);
  }
  material("black-iron") {
    for (y = [-5.65 : 0.13 : -4.75]) translate([10.75, y, 0.1]) cylinder(d = 0.03, h = 1.95, $fn = 5);
    for (z = [0.2, 1.1, 2]) box([10.73, -5.7, z], [10.77, -4.7, z + 0.04]);
  }
  material("granite-rubble") box([10.55, -13.3, -0.8], [11, -8, 0.5]);
  material("pale-granite") box([10.5, -13.35, 0.5], [11.05, -8, 0.64]);
}
material("granite-rubble") box([-11, -13.3, -1.2], [11, -12.85, 0.5]);
material("pale-granite") box([-11.05, -13.35, 0.5], [11.05, -12.8, 0.64]);
material("pale-granite") translate([2, -9.3, 0]) {
  cylinder(d1 = 0.42, d2 = 0.3, h = 1.1, $fn = 12);
  translate([0, 0, 1.1]) cylinder(d = 0.55, h = 0.1, $fn = 12);
}
