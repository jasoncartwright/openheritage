use <openheritage-1.scad>

// A long shed of black iron, with the track on its east. Measured on the laser survey, with its doors and skylights
// from commons-124883255.
B = "black-boards";
HALF = [3.7, 11.6];
EAVES = 3.6;
RIDGE = 5.7;
openings() {
  house(-HALF, HALF, EAVES, RIDGE, B, "tarmac", along = "y", overhang = 0.1, base = -1);
  for (y = [-4, 1.5, 6.5]) translate([HALF[0], y, 0.1]) rotate(90) opening("flat", 1.1, 2.1, fill = "shadow", sides = B, depth = 0.15);
}
// The ridges of the iron on the roof, and four skylights high on the side towards the track.
SLOPE = atan2(RIDGE - EAVES, HALF[0]);
material("tarmac") for (y = [-11.5 : 0.5 : 11.5]) for (side = [-1, 1])
  bar([0, y, RIDGE + 0.1], [side * (HALF[0] + 0.05), y, EAVES + 0.07], 0.06);
material("window-glass") for (y = [-8, -3, 2, 7]) translate([1.6, y, RIDGE - 1.6 * tan(SLOPE) + 0.16]) rotate([0, SLOPE, 0]) cube([1.5, 0.9, 0.1]);
