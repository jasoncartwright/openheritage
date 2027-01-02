use <openheritage-1.scad>

// A hut of corrugated iron. Measured on the 2024 laser survey, with its windows from commons-21921151.
B = "deep-blue-paint";
D = "deep-blue-paint";
R = "tarmac";  // dark weathered iron

// The ridges of the iron, along a wall that runs between two points.
module ribs(from, to, low, high, step = 0.16) let (long = norm(to - from)) stand(from, to)
  material(D) for (x = [step / 2 : step : long - 0.02]) translate([x - 0.022, -0.022, low]) cube([0.044, 0.03, high - low]);

openings() {
  union() {
    house([-3.55, -2.6], [0.55, 3.9], 3.35, 4.56, B, R, along = "y", overhang = 0.14, base = 0.75);
    lean_to([-4.9, -5.55], [-0.25, -2.6], 2.88, 3.34, B, R, up = "y", base = 0.75);
    lean_to([0.55, -0.65], [2.05, 1.35], 3.45, 3.75, B, R, up = "-x", base = 0.75);
    material("granite-rubble") {
      box([-4.95, -5.6, -1], [-0.2, -2.6, 0.5]);
      box([-3.6, -2.65, -1], [0.6, 3.95, 0.5]);
      box([0.5, -0.7, -1], [2.1, 1.4, 0.5]);
    }
    material("old-red-brick") {
      box([-4.95, -5.6, 0.5], [-0.2, -2.6, 0.77]);
      box([-3.6, -2.65, 0.5], [0.6, 3.95, 0.77]);
      box([0.5, -0.7, 0.5], [2.1, 1.4, 0.77]);
    }
  }
  translate([-2.05, -5.55, 2.05]) casement_window(0.95, 0.75, lights = 1, panes = [1, 1], transom = 0.5, sides = "white-paint", sill = "white-paint");
  translate([-4.2, -5.55, 2.2]) casement_window(0.42, 0.6, lights = 1, panes = [1, 1], transom = 0.36, sides = "white-paint", sill = "white-paint");
  // No open photograph shows these two sides. The door and windows here are guesses.
  translate([1.3, -0.65, 0.95]) opening("flat", 0.8, 2, fill = "deep-blue-paint", sides = "white-paint", ring = "white-paint", ring_width = 0.06, depth = 0.06);
  translate([0.55, 2.6, 1.9]) rotate(90) casement_window(0.9, 0.9, lights = 2, panes = [1, 1], sides = "white-paint", sill = "white-paint");
}
ribs([-4.9, -5.55], [-0.25, -5.55], 0.78, 1.95);
for (p = [[-4.9, -4.5], [-3.9, -2.6], [-1.5, -0.25]]) ribs([p[0], -5.55], [p[1], -5.55], 1.95, 2.9);
ribs([-0.25, -5.55], [-0.25, -2.6], 0.78, 2.9);
ribs([0.55, -2.6], [0.55, -0.65], 0.78, 3.3);
ribs([0.55, 1.35], [0.55, 3.9], 0.78, 1.8);
ribs([2.05, -0.65], [2.05, 1.35], 0.78, 3.3);
ribs([-4.9, -2.6], [-4.9, -5.55], 0.78, 2.88);
ribs([-3.55, 3.9], [-3.55, -2.6], 0.78, 3.3);
ribs([0.55, 3.9], [-3.55, 3.9], 0.78, 3.3);
// The same ridges on the two gables, each as tall as the gable is there.
for (x = [-3.4 : 0.16 : 0.5]) for (side = [[-2.63, 3.35], [3.9, 3.35]])
  material(D) translate([x - 0.022, side[0], side[1]]) cube([0.044, 0.04, max(0.05, 1.05 - abs(x + 1.5) * 0.56)]);
// The ridges on the roofs, which run down the slopes.
material("grey-paint") {
  for (y = [-2.5 : 0.3 : 3.9]) for (e = [-3.6, 0.6]) bar([-1.5, y, 4.68], [e, y, 3.42], 0.05);
  for (x = [-4.8 : 0.3 : -0.3]) bar([x, -5.55, 2.95], [x, -2.65, 3.41], 0.05);
}
// The plain board along the edge of the gable.
stand([-3.55, -2.6], [0.55, -2.6]) translate([2.05, 0, 0]) bargeboards(4.1, 3.35, 4.56, out = 0.14, boards = B, deep = 0.18);
stand([0.55, 3.9], [-3.55, 3.9]) translate([2.05, 0, 0]) bargeboards(4.1, 3.35, 4.56, out = 0.14, boards = B, deep = 0.18);
