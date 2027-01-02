use <openheritage-1.scad>

// The old store, whose roof comes down a long way on the courtyard side, and a wing with its gable to the north.
// Measured on the 2024 laser survey. x is east along the front and y is north, towards the track.
W = "granite-rubble";
T = "pale-granite";
F = "white-paint";

module window(wide, high, lights) casement_window(wide, high, lights = lights, panes = [2, 3], frame = F, sides = T, sill = T, lintel = T);
module door() opening("flat", 0.9, 2.05, fill = "pale-sage-paint", sides = T, depth = 0.35);

openings() {
  union() {
    material(W) stand([-10.4, 0], [-10.4, -1]) slab(15.4) polygon([[-7.4, -1], [2.65, -1], [2.65, 4.45], [-3.7, 8.7], [-7.4, 6.95]]);
    material("slate") stand([-10.4, 0], [-10.4, -1]) slab(15.4, 0.05)
      polygon([[2.7, 4.42], [-3.7, 8.7], [-7.6, 6.86], [-7.6, 6.98], [-3.7, 8.83], [2.7, 4.55]]);
    house([4.9, -2.65], [10.7, 7.55], 5.45, 8, W, "slate", along = "y", overhang = 0.03, base = -1.2);
  }
  // The front.
  translate([3.5, 7.4, 3.1]) rotate(180) window(1.15, 1.25, 2);
  translate([1.5, 7.4, 3.1]) rotate(180) window(0.85, 1.25, 1);
  translate([0.1, 7.4, 1.95]) rotate(180) door();
  translate([-2.3, 7.4, 3.1]) rotate(180) window(1.35, 1.35, 2);
  translate([-5.3, 7.4, 2.2]) rotate(180) door();
  translate([-7.9, 7.4, 3.3]) rotate(180) window(1.5, 1.2, 2);
  for (x = [0.85, -2.3]) translate([x, 7.4, 5.5]) rotate(180) window(0.85, 1.15, 2);
  // The wing.
  translate([9, 7.55, 5]) rotate(180) window(0.8, 1.15, 1);
  translate([5.95, 7.55, 4.3]) rotate(180) window(0.7, 0.85, 1);
  for (y = [-0.65, 2.8, 5.5]) translate([10.7, y, 2.35]) rotate(90) sash_window(1.1, 1.5, panes = [3, 2], sides = T, sill = T, lintel = T);
}
// The edges of the gables, the red ridge and the chimney.
material("clay-tile") bar([-10.3, 3.7, 8.86], [4.9, 3.7, 8.86], 0.16);
for (y = [-2.6, 7.5]) for (x = [4.9, 10.7]) material(T) bar([x, y, 5.56], [7.8, y, 8.12], 0.22);
material(T) { bar([-10.35, 7.45, 7.02], [-10.35, 3.7, 8.86], 0.2); bar([-10.35, 3.7, 8.86], [-10.35, -2.6, 4.6], 0.2); }
translate([7.8, 7.05, 7.6]) chimney_stack([1, 0.75], 1.65, stone = W, trim = T, cap = "slab", bands = [1.2], pots = 1, clay = "clay-tile");
// The flat roof behind the wall of the courtyard.
material(W) difference() {
  box([-10.4, -9.2, -0.5], [4.7, -2.6, 4.75]);
  box([-9.95, -8.75, 4.35], [4.25, -2.5, 6]);
}
material("weathered-lead") box([-10, -8.8, 4.2], [4.3, -2.6, 4.38]);
material("lichened-stone") box([-10.45, -9.25, 4.75], [4.75, -8.7, 4.86]);
