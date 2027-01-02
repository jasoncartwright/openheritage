use <openheritage-1.scad>

// A small wooden house on a ledge above the sea, which is on its east. Measured on the 2024 laser survey.
B = "black-boards";
R = "weathered-lead";
A = [-1.95, -6.3];
C = [1.9, 3.6];

module window() casement_window(0.62, 1.5, lights = 1, panes = [1, 1], transom = 0.45, sides = "white-paint", sill = "white-paint");

openings() {
  union() {
    house(A, C, 4.75, 6.05, B, R, along = "y", overhang = 0.4, base = 0.9);
    // The boards lie level, each over the one below.
    material(B) for (z = [0.9 : 0.19 : 4.5]) box([A[0] - 0.025, A[1] - 0.025, z], [C[0] + 0.025, C[1] + 0.025, z + 0.155]);
    lean_to([-4.5, -3.6], [-1.9, 7.4], 4.05, 4.5, B, R, up = "x", base = 0.9);
  }
  for (y = [-4.8, -1.2, 2.2]) translate([C[0], y, 2.85]) rotate(90) window();
  // The door is out of sight in the photographs, so its place is a guess.
  translate([-3.3, 7.4, 2.15]) rotate(180) opening("flat", 0.85, 2, fill = "dark-timber", sides = B, depth = 0.08);
}
translate([0.15, -3.1, 5.9]) chimney_stack([0.75, 0.95], 2.2, stone = "brown-brick", cap = "stepped", pots = 2, pot_height = 0.4, clay = "dark-stone");

// The dry stone wall that curves round the small garden on the edge.
WALL = [[2.3, 5.3], [3.3, 5.2], [4.2, 4.5], [4.5, 2.5], [4.5, 0], [4.45, -3], [4.5, -5.2]];
material("granite-rubble") for (i = [0 : len(WALL) - 2]) hull() for (p = [WALL[i], WALL[i + 1]])
  translate([p[0], p[1], -0.6]) cylinder(d1 = 0.75, d2 = 0.5, h = 3.1, $fn = 8);
