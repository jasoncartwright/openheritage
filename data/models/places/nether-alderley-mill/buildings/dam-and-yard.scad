// The yard at the south end of Nether Alderley Mill, and the bank from it to the dam. Lengths are in metres.
// It has the same zero and the same turn as mill.scad, and heights below are counted from the path on the dam, as there.
// The path on the dam and its wall are in pond-wall.scad, and the walls beside the green are in green-walls.scad.

use <openheritage-1.scad>

DAM = 6.4;
SOUTH = 8.0;   // the south wall of the mill
NORTH = 20.35; // its north wall
YARD = -1.42;  // the front of the yard, from the laser survey. It rises to BACK at the kerb
BACK = -1.12;
WALL = -1.3;   // the top of its brick wall, from two photographs that agree to about 15 cm
DEEP = -7;
RED = -3.1;    // where the pale brick ends and the red begins, from a photograph

translate([0, 0, DAM]) {
  // The yard is the top of an old kiln, 7.75 m by 5.78 m in the building report
  material("worn-tarmac") translate([0, SOUTH + 0.1, 0]) rotate([90, 0, 0]) linear_extrude(SOUTH - 0.3)
    polygon([[1.4, DEEP], [6.98, DEEP], [6.98, BACK], [1.4, YARD]]);
  // Its front is pale brick over red, and the red spreads out at the foot
  material("faded-brick") box([1.2, 0.1, RED], [1.55, SOUTH, WALL]);
  material("old-red-brick") translate([0, SOUTH, 0]) rotate([90, 0, 0]) linear_extrude(SOUTH - 0.1)
    polygon([[0.72, DEEP], [1.55, DEEP], [1.55, RED], [1.2, RED], [0.95, -4.4]]);
  material("lichened-coping") box([1.12, 0.02, WALL], [1.6, SOUTH, WALL + 0.12]);
  // A blocked arch and a rainwater pipe. Two photographs put the pipe 1.7 m apart, so it stands between
  stand([1.2, SOUTH], [1.2, 0]) {
    translate([SOUTH - 6.2, 0, -4.15]) {
      material("old-red-brick") slab(0.1, 0.035) arch("segmental", 1.2, 2.0, 0.22);
      material("dark-brown-brick") slab(0.1, 0.045) difference() { arch("segmental", 1.4, 2.1, 0.24); translate([0, -0.01]) arch("segmental", 1.2, 2.0, 0.22); }
    }
    material("black-iron") {
      slab(0.05, 0.14) translate([SOUTH - 3.75, -4.4]) square([0.1, 2.75]);
      slab(0.05, 0.24) translate([SOUTH - 3.84, -1.85]) square([0.28, 0.3]);
    }
  }
  // Its south face, which the building report describes as plain brick
  material("old-red-brick") box([1.2, 0.1, DEEP], [6.98, 0.42, WALL]);
  material("lichened-coping") box([1.15, 0.05, WALL], [6.98, 0.47, WALL + 0.12]);
  translate([0, 0, WALL + 0.12]) railings([[1.38, 0.4], [1.38, SOUTH - 0.3]], height = 0.95, heads = "none", gap = 0.15);

  // Steps to the door, and up to the dam
  material("worn-flags") {
    box([5.1, SOUTH - 1.0, -2], [6.9, SOUTH + 0.1, -0.84]);
    box([4.9, SOUTH - 1.35, -2], [6.9, SOUTH - 0.9, -1.1]);
    for (i = [0:7]) box([7.0 + i * 0.32, SOUTH - 1.5, DEEP], [9.8, SOUTH - 0.05, -1.15 + i * 0.19]);
  }
  railings([[6.85, SOUTH - 1.5, -1.1], [9.5, SOUTH - 1.5, 0.3]], height = 0.95, heads = "none", gap = 1.1, post = 1.1);

  // A low kerb of red brick holds the grass back from the yard
  material("old-red-brick") box([6.98, 0.1, DEEP], [7.2, SOUTH - 1.6, BACK + 0.36]);

  // The bank from the kerb up to the path, at the survey's heights
  material("short-grass") translate([0, SOUTH - 1.5, 0]) rotate([90, 0, 0]) linear_extrude(SOUTH - 1.4)
    polygon([[7.1, DEEP], [9.9, DEEP], [9.9, 0.2], [8.9, -0.2], [7.9, -0.55], [7.1, -0.8]]);
}
