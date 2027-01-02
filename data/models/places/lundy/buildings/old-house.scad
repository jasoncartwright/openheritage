use <openheritage-1.scad>

// x is east and y is north, along the house. Measured on the 2024 laser survey. Every opening is read from photographs.
W = "granite-rubble";
T = "pale-granite";
X = [-4.45, 2.55];
Y = [-9.9, 9.6];
EAVES = 7.55;
RIDGE = 9.25;
MID = (X[0] + X[1]) / 2;

// The small square windows upstairs and by the door, and the tall ones towards the ends.
module small() sash_window(0.85, 1.05, panes = [3, 1], sides = T, sill = T, lintel = T);
module tall() sash_window(0.95, 1.95, panes = [3, 2], sides = T, sill = T, lintel = T);

openings() {
  union() {
    house([X[0], Y[0] + 0.3], [X[1], Y[1] - 0.3], EAVES, RIDGE, W, "slate", along = "y", overhang = 0.03, base = -1.5);
    stand([X[0], Y[0]], [X[1], Y[0]]) translate([3.5, 0, 0]) gable(7, EAVES, RIDGE, W, coping = T, up = 0.16, thick = 0.45, foot = -1.5);
    stand([X[1], Y[1]], [X[0], Y[1]]) translate([3.5, 0, 0]) gable(7, EAVES, RIDGE, W, coping = T, up = 0.16, thick = 0.45, foot = -1.5);
  }
  // Towards the sea.
  for (y = [-7.2, -3, 0.8, 5.4]) translate([X[1], y, 5]) rotate(90) small();
  for (y = [-7.2, 5.4]) translate([X[1], y, 1.75]) rotate(90) tall();
  for (y = [-3, 0.8]) translate([X[1], y, 1.9]) rotate(90) small();
  translate([X[1], -1.3, 0.75]) rotate(90) opening("flat", 0.95, 2.2, fill = "pale-sage-paint", sides = T, depth = 0.25);
  // Towards the courtyard.
  for (y = [6.3, 1.7, -2.1, -6.7]) translate([X[0], y, 5.05]) rotate(-90) small();
  for (y = [6.3, 1.7, -2.1]) translate([X[0], y, 1.95]) rotate(-90) small();
  translate([X[0], -6.7, 1.9]) rotate(-90) tall();
  translate([X[0], -0.2, 1]) rotate(-90) opening("flat", 0.95, 2.1, fill = "pale-sage-paint", sides = T, depth = 0.25);
  // The south gable, with the cellar door at its foot.
  translate([-2.25, Y[0], 5.3]) small();
  translate([-2.25, Y[0], 2.05]) tall();
  translate([-2.25, Y[0], -0.1]) opening("flat", 1, 1.05, fill = "grey-boards", sides = T, depth = 0.2);
}
// The band under the eaves and the coping over it.
for (x = X) {
  out = x > 0 ? 1 : -1;
  material(T) box([min(x, x + out * 0.07), Y[0], 6.72], [max(x, x + out * 0.07), Y[1], 6.9]);
  material(T) box([min(x, x + out * 0.1), Y[0], EAVES - 0.1], [max(x, x + out * 0.1), Y[1], EAVES + 0.05]);
}
material(T) box([X[0], Y[0] - 0.07, 6.72], [X[1], Y[0], 6.9]);
for (y = [Y[0] + 0.45, Y[1] - 0.45]) translate([MID, y, 9]) chimney_stack([1.35, 0.8], 1.55, stone = W, trim = T, cap = "slab", bands = [1.15], pots = 0);

// The low curved wall on the side towards the sea, and the ground it holds.
translate([3.3, -0.5, 0]) {
  material("granite-rubble") rotate(-95) rotate_extrude(angle = 185, $fn = 48) translate([3.85, -1]) square([0.42, 2.2]);
  material("lichened-stone") rotate(-95) rotate_extrude(angle = 185, $fn = 48) translate([3.8, 1.2]) square([0.52, 0.12]);
}
