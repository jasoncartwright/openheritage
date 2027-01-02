// The yard at the south end of Nether Alderley Mill, and the dam behind it. Lengths are in metres.
// It has the same zero and the same turn as mill.scad, and heights below are counted from the path on the dam, as there.

use <openheritage-1.scad>

DAM = 6.4;
SOUTH = 8.0;   // the south wall of the mill
NORTH = 20.35; // its north wall
YARD = -1.47;  // the yard, from the laser survey
WALL = -1.3;   // the top of its brick wall, from two photographs that agree to about 15 cm
DEEP = -7;

translate([0, 0, DAM]) {
  // The yard is the flat top of an old kiln, 7.75 m by 5.78 m in the building report. Its front leans back a little, which is not drawn
  material("worn-tarmac") box([1.4, 0.4, DEEP], [6.98, SOUTH + 0.1, YARD]);
  material("old-red-brick") box([1.2, 0.3, DEEP], [1.55, SOUTH, WALL]);
  material("lichened-coping") box([1.15, 0.25, WALL], [1.6, SOUTH, WALL + 0.12]);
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

  // The top of the dam, sloping to the pond, with the path along it
  material("bare-earth") translate([0, NORTH + 3.5, 0]) rotate([90, 0, 0]) linear_extrude(NORTH + 4 - SOUTH)
    polygon([[9.4, DEEP], [14, DEEP], [14, -0.9], [11.6, 0.18], [9.4, 0.24]]);
  material("gravel") box([9.9, SOUTH - 1.2, -0.5], [11.2, NORTH + 3.5, 0.27]);

  // The stone wall of the dam north of the mill. Shrubs hide how far it goes
  material("stained-grey-stone") box([6.7, NORTH - 0.1, DEEP], [7.2, NORTH + 6, -1.5]);
  material("bare-earth") translate([0, NORTH + 3.5, 0]) rotate([90, 0, 0]) linear_extrude(3.55)
    polygon([[7.0, DEEP], [9.5, DEEP], [9.5, 0.24], [8.4, 0.05], [7.0, -1.6]]);
}
