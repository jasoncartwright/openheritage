use <openheritage-1.scad>

// Two cottages in one long low range with a flat roof, built against the wall of a field. The laser survey gives the
// outline and the height. commons-170505023 shows its pale walls and its row of windows from far off.
W = "render";
P = [[-3.1, -12.6], [1.55, -12.6], [1.55, -2.9], [2.5, -2.9], [2.5, 5.3], [1.6, 5.3], [1.6, 11.9], [-2.6, 11.9], [-2.6, 6], [-3.1, 6]];

module window(wide = 1.3) casement_window(wide, 1.05, lights = 2, panes = [1, 1], sides = "white-paint", sill = "white-paint");
module way() opening("flat", 0.9, 2.05, fill = "grey-paint", sides = "white-paint", depth = 0.15);

openings() {
  material(W) translate([0, 0, -1]) linear_extrude(4.4) polygon(P);
  for (y = [-11, -8.2, -5.6]) translate([1.55, y, 1.9]) rotate(90) window();
  for (y = [-1.4, 1, 3.9]) translate([2.5, y, 1.8]) rotate(90) window();
  for (y = [7.6, 10.2]) translate([1.6, y, 1.6]) rotate(90) window();
  translate([2, -2.9, 1]) way();
  translate([2.05, 5.3, 0.9]) rotate(180) way();
}
material("weathered-lead") translate([0, 0, 3.4]) linear_extrude(0.2) offset(delta = 0.18) polygon(P);
material("white-paint") translate([0, 0, 3.32]) linear_extrude(0.2) offset(delta = 0.2) polygon(P);
