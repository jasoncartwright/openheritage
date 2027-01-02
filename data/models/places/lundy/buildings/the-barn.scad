use <openheritage-1.scad>

// A granite barn, with a half-round house on its east where horses walked in a circle to turn machinery. Measured on the
// 2024 laser survey. Only its southern end shows clearly in an open photograph.
W = "granite-rubble";
T = "pale-granite";
X = [-5, 0.55];
Y = [-13.7, 1.6];
MID = (X[0] + X[1]) / 2;

openings() {
  union() {
    house([X[0], Y[0] + 0.3], [X[1], Y[1] - 0.3], 5.98, 7.78, W, "slate", along = "y", overhang = 0.06, base = -1);
    stand([X[0], Y[0]], [X[1], Y[0]]) translate([2.775, 0, 0]) gable(5.55, 5.98, 7.78, W, coping = T, up = 0.15, thick = 0.4, foot = -1);
    stand([X[1], Y[1]], [X[0], Y[1]]) translate([2.775, 0, 0]) gable(5.55, 5.98, 7.78, W, coping = T, up = 0.15, thick = 0.4, foot = -1);
    // The half-round house, whose ridge runs out from the barn and falls away in facets.
    intersection() {
      material(W) translate([0.4, -7, -1]) linear_extrude(4.55) union() {
        box2([0, -3.9], [3, 3.9]);
        translate([3, 0]) circle(r = 3.9, $fn = 16);
      }
      material(W) box([0.4, -12, -1], [8, -2, 4]);
    }
    material("slate") hull() {
      translate([0.4, -7, 3.42]) linear_extrude(0.1) union() { box2([0, -4.05], [3, 4.05]); translate([3, 0]) circle(r = 4.05, $fn = 16); }
      box([0.5, -7.03, 5.15], [3.4, -6.97, 5.25]);
    }
  }
  translate([MID, Y[0], 5.1]) opening("flat", 0.7, 1.3, fill = "grey-boards", sides = T, depth = 0.25);
  translate([MID + 1.2, Y[0], 1.6]) opening("flat", 1.05, 2.1, fill = "larch-boards", sides = T, depth = 0.2);
  translate([2.4, -10.9, 1.35]) casement_window(0.7, 1.2, lights = 1, panes = [2, 3], sides = T, sill = T);
  // Nothing open shows the other sides. These openings are guesses.
  for (y = [-10.5, -5, -1]) translate([X[0], y, 2.5]) rotate(-90) casement_window(0.9, 1.1, lights = 2, panes = [1, 3], sides = T, sill = T);
  translate([X[1], -0.9, 1]) rotate(90) opening("flat", 1, 2.1, fill = "grey-boards", sides = T, depth = 0.2);
}
translate([-2.35, Y[1] - 0.5, 7.4]) chimney_stack([0.9, 0.7], 1.75, stone = "granite-courses", trim = T, cap = "slab", pots = 0);

// The low buildings behind: a sloping roof against the lane wall, and a wide nearly flat one.
lean_to([-4.9, Y[1]], [0.5, 8.6], 3.65, 5.15, W, "weathered-lead", up = "-x", base = -0.5);
material(W) box([-5.4, Y[1], -0.5], [-4.9, 15.2, 5.6]);
openings() {
  lean_to([-4.9, 8.6], [5.1, 15.1], 5.3, 4.95, W, "weathered-lead", up = "y", base = -0.5);
  translate([5.1, 11.6, 1.3]) rotate(90) opening("flat", 2.4, 2.4, fill = "grey-boards", sides = T, depth = 0.2);
}
openings() {
  lean_to([0.5, 5.2], [5.1, 8.6], 3.6, 4.4, W, "weathered-lead", up = "y", base = -0.5);
  translate([3.2, 5.2, 1]) opening("flat", 0.95, 2.05, fill = "grey-boards", sides = T, depth = 0.15);
  translate([1.4, 5.2, 1.9]) casement_window(0.9, 0.9, lights = 2, panes = [1, 2], sides = T, sill = T);
}
module box2(a, b) translate(a) square(b - a);
