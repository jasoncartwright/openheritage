// The Jewel Tower. x runs along its south side from the south-west corner and y runs north. Zero is the lawn, 2.9 m above the sea.
// The dry moat is 1.6 m lower, so the walls go down to its floor.
use <openheritage-1.scad>

WALL = "limestone-rubble";
FOOT = "ragstone";
TRIM = "portland-stone";    // the window frames of 1718 to 1719
BRICK = "dark-brown-brick";
GLASS = "leaded-panes";

// Plan from OpenStreetMap, heights from the laser survey
LONG = 12.16;
WING = 6.32;      // how deep the east end of it is
DEEP = 10.7;
SIDE = 7.64;      // how wide the rest is
NORTH = 12.9;     // the far side of the stair tower
MOAT = -1.9;
ROOF = 13.4;
TOP = 14;
STAIR = [5.2, 10.7];   // the middle of the stair tower
STAIR_TOP = 16.3;

PLAN = [[0, 0], [LONG, 0], [LONG, WING], [SIDE, WING], [SIDE, 11.6], [6.4, NORTH], [4.2, NORTH], [2.8, 11.8], [2.8, DEEP], [0, DEEP]];

// A window with a round head in a frame of white stone
module light(width, height, lights = 1) {
  opening("round", width, height, depth = 0.35, fill = GLASS, sides = TRIM, ring = TRIM, ring_width = 0.3, proud = 0.05, sill = TRIM);
}
// the three great windows over the court have flatter heads
module great() opening("segmental", 1.7, 2.3, depth = 0.4, fill = GLASS, sides = TRIM, ring = TRIM, ring_width = 0.32, proud = 0.05, sill = TRIM, rise = 0.55);
module bars(width, height) material("white-paint") { for (x = [-0.28, 0.28]) box([x * width - 0.03, 0.28, 0], [x * width + 0.03, 0.34, height * 0.9]); for (z = [0.33, 0.62]) box([-width / 2, 0.28, z * height], [width / 2, 0.34, z * height + 0.05]); }

openings() {
  union() {
    material(WALL) linear_extrude(ROOF + 0.05) polygon(PLAN);
    material(FOOT) translate([0, 0, MOAT]) linear_extrude(0.4 - MOAT) offset(delta = 0.22) polygon(PLAN);
  }
  // east end of the south range
  stand([LONG, 0], [LONG, WING]) translate([3.3, 0, 0]) { translate([0, 0, 4.9]) light(0.85, 1.75); translate([0, 0, 9.4]) light(0.85, 1.75); }
  // the narrow side that looks on to the court
  stand([LONG, WING], [SIDE, WING]) translate([2.9, 0, 0]) { translate([0, 0, 1.9]) light(0.55, 1.6); translate([0, 0, 5.4]) light(0.55, 1.6); translate([0, 0, 9.2]) light(0.55, 1.6); }
  // the court: three tall windows over each other, and the door
  stand([SIDE, WING], [SIDE, NORTH]) {
    translate([1.55, 0, 1.4]) great(); translate([1.55, 0, 5.2]) great(); translate([1.55, 0, 9]) great();
    translate([4.75, 0, 0]) opening("round", 1, 2.15, depth = 0.5, fill = "dark-timber", sides = TRIM, ring = TRIM, ring_width = 0.3);
  }
  // the long south side over the moat
  stand([0, 0], [LONG, 0]) {
    translate([3.1, 0, 1.3]) light(0.7, 1.5); translate([6.9, 0, 1.3]) light(0.85, 1.75);
    for (x = [3.2, 4.3, 5.4]) translate([x, 0, 5.3]) light(x > 5 ? 0.55 : 0.4, 1.4);
    translate([4.4, 0, 9.6]) light(0.55, 1.5);
  }
  // north
  stand([2.8, DEEP], [0, DEEP]) translate([1.5, 0, 0]) { translate([0, 0, 5.3]) light(0.6, 1.5); translate([0, 0, 9.3]) light(0.6, 1.6); }
  stand([6.4, NORTH], [4.2, NORTH]) for (z = [3.9, 8, 11.8]) translate([1.1, 0, z]) opening("flat", 0.3, 0.9, depth = 0.3, fill = "shadow", sides = TRIM, ring = TRIM, ring_width = 0.25);
}
stand([SIDE, WING], [SIDE, NORTH]) for (z = [1.4, 5.2, 9]) translate([1.55, 0, z]) bars(1.7, 2.3);

// brick parapet on a band of pale stone
material(TRIM) difference() { translate([0, 0, ROOF - 0.35]) linear_extrude(0.3) offset(delta = 0.12) polygon(PLAN); translate([0, 0, ROOF - 0.5]) linear_extrude(1) offset(delta = -0.2) polygon(PLAN); }
material(BRICK) difference() { translate([0, 0, ROOF - 0.05]) linear_extrude(TOP - ROOF + 0.05) offset(delta = 0.03) polygon(PLAN); translate([0, 0, ROOF]) linear_extrude(3) offset(delta = -0.42) polygon(PLAN); }
material("slate") translate([0, 0, ROOF - 0.1]) linear_extrude(0.15) offset(delta = -0.4) polygon(PLAN);
material("lichened-coping") difference() { translate([0, 0, TOP]) linear_extrude(0.1) offset(delta = 0.08) polygon(PLAN); translate([0, 0, TOP - 1]) linear_extrude(3) offset(delta = -0.46) polygon(PLAN); }

// the top of the stair, in brick, and the flagpole
translate([STAIR[0], STAIR[1], 0]) {
  material(BRICK) translate([0, 0, ROOF]) rotate(22.5) cylinder(h = STAIR_TOP - ROOF, r = 2, $fn = 8);
  material("lichened-coping") translate([0, 0, STAIR_TOP]) rotate(22.5) cylinder(h = 0.15, r = 2.1, $fn = 8);
  material("lead") translate([0, 0, STAIR_TOP + 0.15]) rotate(22.5) cylinder(h = 0.35, r1 = 1.9, r2 = 0.1, $fn = 8);
  material("white-paint") { translate([1.2, -2.6, ROOF]) cylinder(h = 8.2, r1 = 0.06, r2 = 0.04, $fn = 6); translate([1.2, -2.6, ROOF + 8.2]) sphere(0.1, $fn = 6); }
}

// lead drainpipes
material("black-iron") { box([LONG - 0.5, -0.16, MOAT + 0.4], [LONG - 0.38, -0.04, ROOF - 0.8]); box([LONG - 0.6, -0.22, ROOF - 0.8], [LONG - 0.28, 0, ROOF - 0.5]); }

// broken stumps of the wall that once joined it at the corner of the court
material("ragstone") for (i = [0:8]) translate([LONG - 0.15 + 0.12 * (i % 3), WING - 0.35, -0.3 + i * 0.62]) cube([0.35, 0.45, 0.55]);

// the walls of the dry moat, from the laser survey, worn down to just above the grass
module bank(path, tops) for (i = [0:len(path) - 2]) material("ragstone") ruined_wall(path[i], path[i + 1], 0.7, tops, base = MOAT - 0.3);
bank([[29.5, -3.9], [13.8, -3], [-2.9, -3.45]], [[0, 0.75], [3, 0.95], [6, 0.7], [9, 1], [12, 0.85], [20, 0.9]]);
bank([[11.8, 4.45], [19.4, 3.9], [28.6, 3.1]], [[0, 0.25], [2, 0.45], [4, 0.2], [6, 0.4], [12, 0.2]]);
bank([[-3.1, -3.4], [-4.4, 2.3], [-5.1, 15.8]], [[0, 0.8], [3, 0.6], [8, 0.9], [14, 0.6]]);
bank([[-5.2, 16.5], [0.3, 17.6], [4.7, 16.6]], [[0, 0.5], [3, 0.7], [6, 0.4]]);
