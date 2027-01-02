// The planted bed by the south door, and the steps beside it. Zero is the same as the gravestones'

use <openheritage-1.scad>

// Low walls of random rubble round a planted bed, under big bevelled slabs. From the survey and
// Commons 38353460, whose camera was worked out from the church. The front wall is in two heights, and its corner is round
WALL = [[-4.5, -15.3, 1.45], [-15.2, -15.3, 1.2], [-16.1, -16.0, 1.2], [-16.4, -17.0, 1.2], [-16.45, -20.1, 1.2], [-16.35, -20.75, 1.2], [-16.0, -21.2, 1.2], [-15.5, -21.4, 1.2], [-14.25, -21.5, 1.2]];
HIGH = [[-14.3, -21.5, 1.68], [-12.9, -21.6, 1.74]];
// Stones of all sizes on the outer face of a wall `long` and `high`. Their corners are a grid that is shaken about
module rubble_face(long, high, seed) let (w = 0.15, h = 0.19, n = ceil(long / w), m = ceil(high / h)) {
  for (j = [-1 : m], i = [-1 : ceil(n / 2)]) let (k = 2 * i + (j % 2 == 0 ? 0 : 1), c = [for (v = [[k, j], [k + 1, j], [k + 2, j], [k + 2, j + 1], [k + 1, j + 1], [k, j + 1]]) corner(v, w, h, seed)], tone = floor(rands(0, 7, 1, seed + 91 * i + 17 * j)[0]))
    material(["brown-granite", "brown-granite", "dark-sandstone", "weathered-sandstone", "brown-granite", "dark-sandstone", "rail"][tone]) slab(0.02, 0.012 + 0.003 * tone) intersection() { square([long, high]); offset(r = 0.018, $fn = 8) offset(delta = -0.031) polygon(c); }
}
function corner(v, w, h, seed) = let (r = rands(-1, 1, 2, seed + 400 + 53 * v[0] + 7 * v[1])) [w * (v[0] + 0.36 * r[0]), h * (v[1] + 0.36 * r[1])];
module low_wall(line, half = 0.18) for (i = [0 : len(line) - 2]) let (a = line[i], b = line[i + 1]) {
  material("weathered-stone") hull() for (p = [a, b]) translate([p[0], p[1], 0]) cylinder(r = half, h = p[2], $fn = 12);
  stand([a[0], a[1]], [b[0], b[1]]) translate([0, -half, 0.3]) rubble_face(norm([b[0] - a[0], b[1] - a[1]]), min(a[2], b[2]) - 0.3, 31 * i + round(100 * a[2]));
  material("lichened-stone") hull() for (p = [a, b]) translate([p[0], p[1], p[2]]) { cylinder(r = half + 0.1, h = 0.1, $fn = 12); cylinder(r = half * 0.55, h = 0.23, $fn = 12); }
}
low_wall(WALL); low_wall(HIGH);
material("bare-earth") translate([0, 0, -0.3]) linear_extrude(1.45) polygon([for (i = [1 : 8]) [WALL[i][0], WALL[i][1]], [-12.6, -21.5], [-12.6, -15.3]]);
// the paving at the foot of the wall
material("paving") { hull() { box([-17.3, -24.6, -0.4], [-17.2, -21.3, 0.5]); box([-14.45, -24.6, -0.4], [-14.35, -21.6, 0.68]); } hull() { box([-17.3, -21.4, -0.4], [-16.2, -21.3, 0.5]); box([-17.3, -14.6, -0.4], [-16.2, -14.5, 0.46]); } hull() { box([-16.4, -15.2, -0.4], [-16.3, -13.9, 0.47]); box([-12.6, -15.2, -0.4], [-12.5, -13.9, 0.55]); } }
// five steps, each of three slabs
for (i = [1 : 5]) {
  material("granite") box([-14.75 + 0.33 * i, -23.6, -0.3], [-12.1, -21.65, 0.67 + 0.16 * i]);
  for (y = [0 : 2]) material("carved-grey-stone") box([-14.79 + 0.33 * i, -23.6 + 0.65 * y + 0.004, 0.67 + 0.16 * i], [i < 5 ? -14.38 + 0.33 * i : -12.1, -22.954 + 0.65 * y, 0.72 + 0.16 * i]);
}
// the stone post at the corner
translate([-17.85, -18, 0]) { material("tawny-stone") cylinder(r = 0.22, h = 1.35, $fn = 20); material("lichened-stone") { translate([0, 0, 1.35]) cylinder(r = 0.27, h = 0.09, $fn = 20); translate([0, 0, 1.44]) cylinder(r1 = 0.25, r2 = 0.07, h = 0.17, $fn = 20); } material("black-iron") translate([0, 0, 1.66]) sphere(0.06, $fn = 12); }
