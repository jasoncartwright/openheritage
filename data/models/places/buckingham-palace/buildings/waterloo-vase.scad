// The Waterloo Vase: a marble urn on a low stone platform. Its top is 5.5 m above the lawn in the laser survey.
// The widths are judged against its height in the photograph.
use <openheritage-1.scad>

top = 5.55;

material("weathered-stone") box([-3, -3, -0.5], [3, 3, 0.42]);
material("marble") {
  box([-1.15, -1.15, 0.42], [1.15, 1.15, 0.78]);
  box([-0.95, -0.95, 0.78], [0.95, 0.95, 1.1]);
  // The foot, the knop, the bowl, the tall sides with the battle round them, and the lip
  turned([[0.92, 1.1], [0.95, 1.2], [0.9, 1.33], [0.74, 1.38], [0.52, 1.72], [0.46, 1.92], [0.56, 1.97], [0.68, 2.08], [0.68, 2.25],
    [0.56, 2.38], [0.46, 2.42], [0.6, 2.5], [1, 2.78], [1.2, 3.1], [1.24, 3.5], [1.17, 3.58], [1.17, 3.68], [1.1, 3.72], [1.1, 4.55],
    [1.16, 4.6], [1.13, 4.95], [1.24, 5.25], [1.5, 5.42], [1.5, top], [1.38, top], [1.08, 5.3], [0.95, 4.5], [0, 4.4]], sides = 40);
  // Leaves round the foot and the bowl
  for (a = [0:15:345]) rotate(a) {
    bar([0.9, 0, 1.36], [0.5, 0, 1.76], 0.07);
    bar([0.62, 0, 2.5], [1.06, 0, 2.84], 0.09);
  }
  // Scrolls round the widest part of the bowl
  for (a = [0:30:330]) rotate(a + 7) translate([1.17, 0, 3.24]) rotate([0, 90, 0]) rotate_extrude($fn = 14) translate([0.17, 0]) circle(0.055, $fn = 5);
  // Horses and riders in low relief. Which figure is where is a guess
  for (i = [0:13]) rotate(i * 360 / 14) translate([1.08, 0, 4.02 + 0.05 * (i % 3)]) {
    scale([0.1, 0.2, 0.11]) sphere(1, $fn = 8);
    for (s = [-1, 1]) bar([0.02, s * 0.14, 0], [0.04, s * (0.2 + 0.03 * (i % 2)), -0.24], 0.05);
    bar([0.03, 0.14, 0.04], [0.05, 0.26, 0.22], 0.07);
    bar([0.02, -0.02, 0.05], [0.03, 0.02, 0.3], 0.1);
    translate([0.03, 0.03, 0.36]) sphere(0.055, $fn = 6);
  }
  // A winged figure holds up each side as a handle
  for (s = [-1, 1]) scale([s, 1, 1]) {
    bar([1.1, 0, 3.05], [1.55, 0, 3.4], 0.2);
    bar([1.55, 0, 3.38], [1.62, 0, 3.72], 0.22);
    translate([1.64, 0, 3.84]) sphere(0.13, $fn = 10);
    for (w = [-1, 1]) bar([1.5, w * 0.1, 3.45], [1.22, w * 0.3, 3.85], 0.1);
  }
}
material("dark-bronze") box([-0.4, -1.17, 0.5], [0.4, -1.14, 0.72]);
