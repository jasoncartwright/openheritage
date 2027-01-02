use <openheritage-1.scad>

// Two old stores end to end along the west wall of the courtyard, on a terrace above its lawn. x is east, out of the
// front. The laser survey gives the sizes, and four photographs of 2025 give the front.
W = "granite-rubble";
T = "pale-granite";
F = "white-paint";
FLOOR = 0.95; // the top of the terrace

module shutters(wide, high) casement_window(wide, high, lights = 2, panes = [2, 4], frame = F, sides = T, sill = T, lintel = T);
module store(back, front, south, north, eaves, ridge) {
  house([back, south], [front, north], eaves, ridge, W, "slate", along = "y", overhang = 0.05, base = -1);
  material("clay-tile") bar([(back + front) / 2, south, ridge + 0.08], [(back + front) / 2, north, ridge + 0.08], 0.15);
}
module coped(back, front, y, eaves, ridge) translate([(back + front) / 2, y, 0]) gable(front - back, eaves, ridge, W, coping = T, up = 0.24, thick = 0.38);

openings() {
  union() {
    store(-3, 1.2, -3.7, 0.4, 3.2, 4.42);
    store(-3, 0.6, 0.4, 4, 3.0, 4.05);
    coped(-3, 1.2, -3.7, 3.2, 4.42);
    coped(-3, 1.2, 0.05, 3.2, 4.42);
    coped(-3, 0.6, 3.65, 3, 4.05);
  }
  translate([1.2, -2.1, FLOOR + 0.95]) rotate(90) shutters(1.1, 1.15);
  translate([1.2, -0.45, FLOOR + 0.1]) rotate(90) opening("flat", 0.8, 1.9, fill = "pale-sage-paint", sides = T, depth = 0.15);
  translate([0.6, 2, FLOOR + 0.8]) rotate(90) shutters(0.9, 1.15);
}
material(T) box([1.14, -0.95, FLOOR + 2], [1.23, 0.05, FLOOR + 2.2]); // the stone over the door
material("black-iron") {
  for (w = [[1.27, -3.7, 0.4, 3.13], [0.67, 0.45, 4, 2.93]]) bar([w[0], w[1], w[3]], [w[0], w[2], w[3]], 0.09);
  for (w = [[1.27, -3.55], [0.67, 0.55]]) translate([w[0], w[1], FLOOR]) cylinder(d = 0.09, h = 2.1, $fn = 8);
}
// The terrace, which is paved, and the wall in front of it.
material("granite-courses") box([0.3, -4.6, 0], [2.3, 7.5, FLOOR]);
material(W) box([2.2, -4.7, -0.8], [2.65, 7.5, FLOOR + 0.04]);
