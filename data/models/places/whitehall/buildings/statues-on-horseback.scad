use <openheritage-1.scad>

// x runs east and y north on the map's own grid. Zero is the foot of Earl Roberts. The places are from OpenStreetMap, and the
// heights of the ground and the statues from the laser survey of 2020. The same horse and rider stand for all four.
module limb(points) for (k = [0 : len(points) - 2]) hull() for (p = [points[k], points[k + 1]]) translate([p[0], p[1], p[2]]) sphere(r = p[3], $fn = 9);
// A horse that walks towards minus y, with its rider. It is about 2.9 metres to the top of the hat
module rider() material("dark-bronze") {
  box([-0.42, -1.25, -0.1], [0.42, 1.25, 0.04]);
  hull() { translate([0, -0.55, 1.25]) scale([0.75, 1, 1]) sphere(r = 0.42, $fn = 12); translate([0, 0.62, 1.28]) scale([0.8, 1, 1]) sphere(r = 0.42, $fn = 12); }
  hull() { translate([0, -0.75, 1.4]) scale([0.6, 1, 1]) sphere(r = 0.33, $fn = 10); translate([0, -1.12, 2.02]) scale([0.55, 1, 1]) sphere(r = 0.19, $fn = 10); }
  hull() { translate([0, -1.15, 2.05]) scale([0.65, 1, 1]) sphere(r = 0.18, $fn = 9); translate([0, -1.5, 1.72]) scale([0.65, 1, 1]) sphere(r = 0.11, $fn = 9); }
  for (s = [-1, 1]) hull() { translate([s * 0.07, -1.08, 2.18]) sphere(r = 0.04, $fn = 6); translate([s * 0.07, -1.06, 2.32]) sphere(r = 0.015, $fn = 5); }
  limb([[-0.2, -0.75, 1.1, 0.17], [-0.2, -0.85, 0.65, 0.09], [-0.2, -0.78, 0.15, 0.07], [-0.2, -0.85, 0.06, 0.09]]);
  limb([[0.2, -0.75, 1.1, 0.17], [0.2, -1.12, 0.82, 0.09], [0.2, -1.02, 0.42, 0.07], [0.2, -1.1, 0.34, 0.08]]);
  limb([[-0.2, 0.75, 1.15, 0.22], [-0.2, 0.95, 0.65, 0.1], [-0.2, 0.9, 0.15, 0.07], [-0.2, 0.84, 0.06, 0.09]]);
  limb([[0.2, 0.72, 1.15, 0.22], [0.2, 0.72, 0.65, 0.1], [0.2, 0.55, 0.15, 0.07], [0.2, 0.48, 0.06, 0.09]]);
  limb([[0, 1.02, 1.5, 0.09], [0, 1.2, 1.2, 0.1], [0, 1.2, 0.6, 0.05]]);
  for (s = [-1, 1]) { limb([[s * 0.18, 0.05, 1.72, 0.14], [s * 0.4, -0.25, 1.42, 0.12], [s * 0.4, -0.12, 0.92, 0.08], [s * 0.42, -0.28, 0.85, 0.07]]); limb([[s * 0.26, 0.08, 2.28, 0.1], [s * 0.34, -0.02, 1.98, 0.08], [s * 0.1, -0.36, 1.88, 0.065]]); }
  hull() { translate([0, 0.1, 1.75]) scale([1.1, 0.8, 0.8]) sphere(r = 0.22, $fn = 10); translate([0, 0.06, 2.28]) scale([1.25, 0.75, 0.7]) sphere(r = 0.23, $fn = 10); }
  translate([0, 0.02, 2.6]) scale([0.9, 1, 1.2]) sphere(r = 0.13, $fn = 10);
  translate([0, 0.02, 2.72]) scale([1.3, 1.5, 0.8]) sphere(r = 0.13, $fn = 10);
}
module plinth(high, stone = "portland-stone", wide = 1.5, long = 3) material(stone) {
  box([-wide / 2 - 0.5, -long / 2 - 0.5, -0.5], [wide / 2 + 0.5, long / 2 + 0.5, 0.35]);
  hull() { box([-wide / 2 - 0.2, -long / 2 - 0.2, 0.35], [wide / 2 + 0.2, long / 2 + 0.2, 0.45]); box([-wide / 2, -long / 2, 0.85], [wide / 2, long / 2, 0.9]); }
  box([-wide / 2, -long / 2, 0.8], [wide / 2, long / 2, high - 0.3]);
  box([-wide / 2 - 0.15, -long / 2 - 0.15, high - 0.3], [wide / 2 + 0.15, long / 2 + 0.15, high - 0.1]);
}
// [where, height of the ground, the way he faces, height of the stone, size]. He faces north with 180
module statue(at, turned, high, size, stone = "portland-stone") translate(at) rotate([0, 0, turned]) { plinth(high, stone); translate([0, 0, high - 0.02]) scale(size) rider(); }
part("roberts") statue([-33, -25, 0], -77.5, 3, 0.95);
part("wolseley") statue([-43.9, 22.8, -0.05], -77.5, 3, 0.95);
part("haig") statue([45.2, -52, 0.55], 174, 3.8, 1.25);
part("cambridge") statue([18.8, 52.2, 0.25], 10, 3.9, 1.2, "pale-granite");
