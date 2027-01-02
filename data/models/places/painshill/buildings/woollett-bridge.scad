use <openheritage-1.scad>

// The Woollett Bridge: two timber trusses with the path between them. x runs along it, towards the north east.
// Zero is the path on the banks, 17.3 m above the sea. The lake is 0.8 m lower.
// The places of the tall posts, the slope of the top timbers and the deck are from the laser survey of 2023. The rest is from
// photographs.
WATER = -0.8;
BAY = 2.45;                // from one post to the next. There are six
SIDE = 1.13;               // from the middle to each truss
TOP = 1.29;                // the top timber between the two tall posts
END = 0.07;                // and where it meets the bank
THICK = 0.13;
WHITE = "fresh-white-paint";

function deck(x) = 0.17 - 0.14 * pow(x / (3 * BAY), 2);
function top(x) = abs(x) < BAY ? TOP : TOP - (TOP - END) * (abs(x) - BAY) / (2 * BAY);

// A timber in the plane of a truss between two points, [x, z], each at the middle of its end
module timber(a, b, deep, thick = THICK) hull() for (p = [a, b]) translate([p[0], 0, p[1]]) rotate([0, -atan2(b[1] - a[1], b[0] - a[0]), 0]) cube([0.01, thick, deep], center = true);
module ends() for (s = [-1, 1]) scale([s, 1, 1]) children();

material("silvered-timber") for (i = [-49 : 49]) let (x = i * 0.15) translate([x, 0, deck(x)]) box([-0.069, -SIDE + 0.05, -0.05], [0.069, SIDE - 0.05, 0]);

for (side = [-1, 1]) scale([1, side, 1]) translate([0, -SIDE, 0]) {
  material(WHITE) {
    // The beam beside the deck
    for (i = [-3 : 2]) timber([i * BAY, deck(i * BAY) - 0.12], [(i + 1) * BAY, deck((i + 1) * BAY) - 0.12], 0.27);
    timber([-BAY, TOP - 0.07], [BAY, TOP - 0.07], 0.14);
    ends() {
      timber([BAY, TOP - 0.07], [3 * BAY, END - 0.07], 0.14);
      // A second timber lies under the lower half of the slope
      timber([2 * BAY, top(2 * BAY) - 0.2], [3 * BAY - 0.25, END - 0.14], 0.14, THICK - 0.03);
      // Braces: from the foot of the tall post out to the short one and in to the top of the middle one
      timber([BAY + 0.06, deck(BAY) + 0.1], [2 * BAY - 0.05, top(2 * BAY) - 0.19], 0.11, THICK - 0.03);
      timber([BAY - 0.06, deck(BAY) + 0.1], [0.05, TOP - 0.2], 0.13, THICK - 0.03);
      // The tall and the short posts
      box([BAY - 0.08, -0.085, -0.3], [BAY + 0.08, 0.085, TOP + 0.1]);
      box([BAY - 0.095, -0.1, TOP + 0.08], [BAY + 0.095, 0.1, TOP + 0.13]);
      box([2 * BAY - 0.07, -0.08, -0.3], [2 * BAY + 0.07, 0.08, top(2 * BAY) - 0.04]);
      // Ends of the timbers that carry the deck
      for (x = [BAY, 2 * BAY]) box([x - 0.1, -0.13, -0.33], [x + 0.1, 0.13, -0.2] + [0, 0, deck(x) - 0.1]);
      box([3 * BAY - 0.3, -0.1, -0.42], [3 * BAY - 0.08, 0.13, -0.2]);
    }
    box([-0.08, -0.085, -0.3], [0.08, 0.085, TOP + 0.1]);
    box([-0.095, -0.1, TOP + 0.08], [0.095, 0.1, TOP + 0.13]);
    box([-0.1, -0.13, -0.27], [0.1, 0.13, -0.05]);
  }
  // Iron straps on the outside of each post
  material("black-iron") for (i = [-2 : 2]) let (x = i * BAY, h = abs(i) == 2 ? top(x) - 0.06 : 0.66) box([x - 0.025, -0.1, -0.12], [x + 0.025, -0.07, h]);
}
// Timbers across, under the deck
material("timber") for (i = [-2 : 2]) let (x = i * BAY) box([x - 0.08, -SIDE, -0.3], [x + 0.08, SIDE, deck(x) - 0.04]);

// Brick walls at both ends, with a wider foot at the water. A band of brick crosses the path where the deck begins.
ends() material("old-red-brick") {
  hull() {  // it goes down into the bank
    box([3 * BAY - 0.12, -1.38, -2.2], [3 * BAY + 0.4, 1.38, -0.03]);
    box([3 * BAY + 1.3, -1.38, -2.2], [3 * BAY + 1.4, 1.38, -0.45]);
  }
  box([3 * BAY - 0.3, -1.5, -2.2], [3 * BAY + 0.8, 1.5, -0.5]);
  box([3 * BAY - 0.03, -1.3, -0.2], [3 * BAY + 0.32, 1.3, 0.035]);
}
ends() material("black-iron") box([3 * BAY + 0.2, -1.25, 0], [3 * BAY + 0.3, 1.25, 0.04]);
// A path of points [x, z] on the bank, which ends just under the ground
module ramp(points, half, deep = 0.15) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) let (w = p[2] == undef ? half : p[2])
  translate([p[0], 0, p[1]]) box([-0.005, -w, -deep], [0.005, w, 0]);
material("gravel") {
  ramp([[-7.65, 0.03], [-8.8, 0.02], [-9.8, -0.02, 1], [-10.8, -0.14, 0.9]], 1.05);
  ramp([[7.65, 0.03], [8.5, 0.07], [9.5, 0.13, 1], [10.6, 0.14, 0.9]], 1.05);
}
// The turf comes out as far as the third number of each point
module shoulder(points, half, drop) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) translate([p[0], 0, p[1]]) {
  box([-0.005, -half, -0.1], [0.005, half, -0.05]);
  box([-0.005, -half - p[2], -drop - 0.5], [0.005, half + p[2], -drop]);
}
material("rough-turf") {
  shoulder([[-7.8, 0.02, 0.35], [-9.4, 0, 1]], 1.1, 0.25);
  shoulder([[7.8, 0.04, 0.35], [9, 0.1, 1]], 1.1, 0.25);
}
