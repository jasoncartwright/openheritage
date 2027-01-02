use <openheritage-1.scad>

// Nearly square, with a roof like a pyramid that ends in one chimney. Measured on the 2024 laser survey.
W = "granite-rubble";
T = "pale-granite";
A = [-4.7, -4.6];
B = [3.5, 3.5];
EAVES = 6.45;

module big(high) sash_window(1.1, high, panes = [4, 2], sides = T, sill = T, lintel = T);

openings() {
  house(A, B, EAVES, 9.75, W, "slate", hip = 4, overhang = 0.15, base = -1.5);
  // The south front.
  translate([-2.5, A[1], 4.95]) casement_window(0.65, 0.85, lights = 2, panes = [1, 2], sides = T, sill = T, lintel = T);
  translate([-2.7, A[1], 1.65]) casement_window(1.05, 1.15, lights = 2, panes = [2, 3], sides = T, sill = T, lintel = T);
  translate([0.55, A[1], 4.35]) big(1.85);
  translate([0.55, A[1], 0.7]) big(2.15);
  // The side towards the courtyard.
  translate([B[0], -0.4, 4.35]) rotate(90) big(1.85);
  translate([B[0], -0.4, 0.9]) rotate(90) big(1.95);
  // No photograph shows the north side, so its door and window are guesses.
  translate([1.2, B[1], 0.45]) rotate(180) opening("flat", 0.95, 2.1, fill = "pale-sage-paint", sides = T, depth = 0.25);
  translate([-1.6, B[1], 4.9]) rotate(180) casement_window(0.9, 0.95, lights = 2, panes = [1, 2], sides = T, sill = T, lintel = T);
}
translate([-0.6, -0.55, 9.4]) chimney_stack([1.3, 1], 1.5, stone = W, trim = T, cap = "slab", bands = [1.1], pots = 0);
for (x = [A[0], B[0]], y = [A[1], B[1]]) translate([x, y, 0]) rotate(x < 0 ? (y < 0 ? 0 : -90) : (y < 0 ? 90 : 180))
  corner_stones(EAVES - 0.1, T, long = 0.75, short = 0.4, course = 0.4);
material("black-iron") translate([A[0] + 0.35, A[1] - 0.08, 0.3]) cylinder(d = 0.09, h = EAVES - 0.3, $fn = 8);
// The low wall that shuts the south side of the courtyard, as far as the Old House.
material("granite-rubble") box([B[0], -4.5, -1.2], [5.35, -4.05, 1.5]);
