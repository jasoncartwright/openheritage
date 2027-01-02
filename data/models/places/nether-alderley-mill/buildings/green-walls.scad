// The stone walls that hold back the banks on both sides of the green. Lengths are in metres.
// It has the same zero and the same turn as mill.scad, and heights below are counted from the path on the dam, as there.

use <openheritage-1.scad>

DAM = 6.4;
// Each point is [x, y, foot, top], where the survey's points and the photographs agree to about half a metre
NORTH = [[6.75, 20.3, -3.5, -1.7], [5.9, 22.8, -3.5, -1.9], [4.5, 25.5, -3.6, -2.15], [3.1, 28.1, -3.7, -2.25], [2.1, 29.9, -3.7, -2.25], [1.0, 32.2, -3.6, -2.1]];
SOUTH = [[1.3, 0.25, -4.5, -2.95], [-2.6, -2.4, -4.7, -3.05]];
THICK = 0.45;

// A wall from one point to the next. `up` and `down` move its top and its foot
module run(a, b, thick, up = 0, down = -1.2, from_top = false) {
  long = norm([b[0] - a[0], b[1] - a[1]]);
  translate([a[0], a[1], 0]) rotate([90, 0, atan2(b[1] - a[1], b[0] - a[0])]) translate([0, 0, -thick / 2]) linear_extrude(thick)
    polygon([[-0.08, (from_top ? a[3] : a[2]) + down], [long + 0.08, (from_top ? b[3] : b[2]) + down], [long + 0.08, b[3] + up], [-0.08, a[3] + up]]);
}

translate([0, 0, DAM]) {
  for (wall = [NORTH, SOUTH], i = [0:len(wall) - 2]) material("grey-sandstone") run(wall[i], wall[i + 1], THICK);

  // A fence of split pales along the top, which shrubs half hide. They are in two photographs
  material("silvered-timber") for (i = [0:len(NORTH) - 2]) let (a = NORTH[i], b = NORTH[i + 1], long = norm([b[0] - a[0], b[1] - a[1]]), count = floor(long / 0.16)) {
    for (k = [0:count - 1]) let (p = a + (b - a) * k / count) translate([p[0] + 0.35, p[1] + 0.2, p[3] - 0.3]) box([-0.025, -0.025, 0], [0.025, 0.025, 1.2 + 0.08 * (k * 7 % 3)]);
    for (z = [0.2, 0.75]) bar([a[0] + 0.38, a[1] + 0.2, a[3] + z], [b[0] + 0.38, b[1] + 0.2, b[3] + z], 0.05);
  }
}
