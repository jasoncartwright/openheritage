use <openheritage-1.scad>

// Two ranges side by side under separate roofs. Measured on the 2024 laser survey, with the openings from photographs.
W = "white-render";
R = "slate";
X = [-5.05, 4.75];

module window() sash_window(0.95, 1.5, panes = [2, 2], sides = W, sill = "white-paint");

openings() {
  union() {
    house([X[0], -5.05], [X[1], 0.3], 3.15, 4.86, W, R, overhang = 0.12, base = -0.8);
    // The back range rises to its own low ridge and then falls a long way to the north.
    material(W) stand([X[0], 0], [X[0], -1]) slab(X[1] - X[0]) polygon([[-4, -0.8], [0.1, -0.8], [0.1, 3.55], [-0.9, 3.95], [-4, 2.35]]);
    material(R) stand([X[0], 0], [X[0], -1]) slab(X[1] - X[0] + 0.1, 0.1)
      polygon([[0, 3.58], [-0.9, 3.95], [-4.15, 2.27], [-4.15, 2.37], [-0.9, 4.06], [0, 3.69]]);
    lean_to([4.7, -1], [6.7, 3], 1.95, 3, W, R, up = "-x", base = -0.8);
  }
  for (x = [-2.6, 2.8]) translate([x, -5.05, 1.25]) window();
  translate([0.2, -5.05, 0.3]) opening("flat", 0.8, 2.05, fill = "pale-sage-paint", sides = W, depth = 0.25);
  // The back and the western end.
  translate([2.2, 4, 1.15]) rotate(180) casement_window(0.6, 0.8, lights = 1, panes = [2, 2], sides = W, sill = W);
  translate([-0.6, 4, 1]) rotate(180) casement_window(1, 0.95, lights = 2, panes = [1, 2], sides = W, sill = W);
  translate([X[0], 1.7, 1.2]) rotate(-90) casement_window(0.7, 0.95, lights = 1, panes = [2, 2], sides = W, sill = W);
}
translate([X[0] + 0.4, -2.2, 4.5]) chimney_stack([0.72, 0.85], 1.45, stone = W, trim = W, cap = "slab", pots = 1, pot_height = 0.3, clay = "yellow-brick");
translate([X[1] - 0.4, -2.2, 4.5]) chimney_stack([0.72, 0.85], 1.25, stone = W, trim = "slate", cap = "slab", pots = 0);
