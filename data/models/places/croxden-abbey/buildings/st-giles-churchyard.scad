// The churchyard of St Giles' Church, Croxden. Lengths are in metres, and zero, x and y are as in st-giles-church.scad.
//
// The walls, the war memorial and the first four stones are from the laser survey. The other graves are from photographs of the
// south and the north sides, worked out from where the photographers stood, so they can be a few metres out.

use <openheritage-1.scad>

// [x, y, height of the grass]
WEST = [[-8.1, -20, -0.46], [-6.6, -11, -0.55], [-5, 0, -0.43], [-3, 12, -0.21], [-1.2, 22, -0.08], [0.5, 31, 0.26]];
NORTH = [[0.5, 32, 0.15], [8, 33.3, 0.53], [9, 37, 0.68], [15, 35.9, 0.88], [28.5, 34.6, 0.63], [27.3, 18, 0.43], [25.3, 3, 0.06]];

module churchyard_wall(path, high) for (i = [0 : len(path) - 2]) let (a = path[i], b = path[i + 1], d = [b[0] - a[0], b[1] - a[1]], long = norm(d))
  translate([a[0], a[1], 0]) rotate(atan2(d[1], d[0])) rotate([90, 0, 0]) {
    material("brown-rubble") linear_extrude(0.4, center = true) polygon([[-0.1, a[2] - 0.5], [long + 0.1, b[2] - 0.5], [long + 0.1, b[2] + high], [-0.1, a[2] + high]]);
    material("stained-grey-stone") linear_extrude(0.52, center = true) polygon([[-0.1, a[2] + high], [long + 0.1, b[2] + high], [long + 0.1, b[2] + high + 0.14], [-0.1, a[2] + high + 0.14]]);
  }
churchyard_wall(WEST, 0.95);
churchyard_wall(NORTH, 0.8);

// A headstone with a round or a shouldered top. They face east and west
module headstone(p, high, seed) let (r = rands(0, 1, 4, seed), w = 0.5 + r[0] * 0.22)
  translate([p[0], p[1], p[2]]) rotate([r[1] * 8 - 4, 0, 90 + r[2] * 10 - 5]) material(r[3] > 0.6 ? "dark-sandstone" : "lichened-sandstone")
    translate([0, 0.05, 0]) rotate([90, 0, 0]) linear_extrude(0.1) union() {
      translate([-w / 2, -0.35]) square([w, high + 0.35 - w * 0.3]);
      translate([0, high - w * 0.3]) scale([r[0] > 0.5 ? 1 : 0.72, 0.6]) circle(w / 2, $fn = 14);
    }

MEASURED = [[2.4, -14.3, -0.45, 1.4], [2.6, -20.1, -0.6, 1.1], [2.9, -32.4, -0.78, 1.1], [6, -24.2, -0.75, 1]];
SOUTH_SIDE = [[-0.6, -17.2, -0.56, 1], [-0.9, -19.6, -0.51, 1], [1.9, -23, -0.65, 1.2], [2.3, -23.4, -0.64, 1.2], [4.1, -24.8, -0.68, 0.7],
  [12, -17.8, -0.48, 0.8], [11.4, -10.9, -0.3, 0.8], [12.1, -11.4, -0.33, 1.1], [8.2, -12.5, -0.41, 0.8]];
NORTH_SIDE = [[19.1, 8.2, 0.27], [17.7, 8.1, 0.22], [15.3, 8.3, 0.14], [14.6, 8.3, 0.13], [9.1, 8.2, 0.02], [6, 8.4, 0.02], [2.6, 8.1, 0.02],
  [23.2, 9.5, 0.28], [23.9, 10.3, 0.25], [24.2, 11.6, 0.29]];
for (i = [0 : 3]) headstone(MEASURED[i], MEASURED[i][3], 11 + i);
for (i = [0 : 8]) headstone(SOUTH_SIDE[i], SOUTH_SIDE[i][3], 31 + i);
for (i = [0 : 9]) headstone(NORTH_SIDE[i], 0.7, 51 + i);

// Crosses under the copper beech
for (p = [[14, -15.5, -0.4], [14.6, -16.2, -0.41], [14.3, -11.7, -0.33], [15, -12.3, -0.37], [12.8, -11.8, -0.33]]) translate(p) material("lichened-sandstone") {
  translate([-0.25, -0.25, -0.3]) cube([0.5, 0.5, 0.5]);
  translate([-0.05, -0.07, 0.2]) cube([0.1, 0.14, 0.95]);
  translate([-0.05, -0.27, 0.75]) cube([0.1, 0.54, 0.14]);
}

// Graves with a low kerb round them
for (p = [[4.3, -12.3, -0.29], [7.2, -11.6, -0.34], [7.3, -14.3, -0.47], [-2, -13, -0.42]]) translate([p[0], p[1], p[2] - 0.3]) material("lichened-sandstone") difference() {
  translate([-1, -0.5, 0]) cube([2, 1, 0.55]);
  translate([-0.86, -0.36, 0.42]) cube([1.72, 0.72, 1]);
}

// The war memorial: a tall, thin shaft with eight sides on a square block
translate([2, -17.3, -0.55]) {
  material("stained-grey-stone") {
    translate([-0.7, -0.7, -0.3]) cube([1.4, 1.4, 0.45]);
    translate([-0.53, -0.53, 0]) cube([1.06, 1.06, 1.1]);
  }
  material("lichened-sandstone") {
    translate([0, 0, 1.1]) cylinder(r1 = 0.24, r2 = 0.17, h = 0.25, $fn = 8);
    translate([0, 0, 1.1]) rotate(22.5) cylinder(r1 = 0.17, r2 = 0.13, h = 3.1, $fn = 8);
    translate([-0.15, -0.12, 4.15]) cube([0.3, 0.24, 0.62]);
  }
  material("black-iron") translate([0, 0, 4.7]) cylinder(r = 0.02, h = 0.3, $fn = 6);
}
