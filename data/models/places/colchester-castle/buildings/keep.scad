// Colchester Castle, the keep. Lengths are in metres, and zero is the ground at the point in the building file.
// x runs east and y north along the walls (the building file turns it by 4.17 degrees).
// Plan and heights from the Environment Agency laser points of 2022, read off in the keep's own axes.
// What the walls are and how many bays and windows each side has: RCHME Essex vol. 3 (1922), pp. 50-54.

use <openheritage-1.scad>

// ---- Plan, from the laser points (where the wall faces start) ----
W = 0.5;            // west face
E = 35.0;           // east face
S = 0.2;            // south face: between the laser points (0.0) and the survey's 1 m heights (0.5)
N = 48.2;           // north face. RCHME gives 110 by 151 1/2 ft outside, which is 33.5 by 46.2 m above the plinth
BASE = -1.6;        // the ground falls to about -1.1 m on the south and north sides
WALL_TOP = 13.0;    // the tops of the walls and the flat roof between them, 13.0 to 13.1 m in the survey

SW_TURRET = [-4.0, 1.9, 4.0, 15.5];    // staircase turret
SW_TOP = 14.3;         // 14.3 to 14.6 m on its western part in the survey, a little above the wall top as in commons-178892878
SW_SOUTH = [1.0, -1.8, 5.5, 2.5];      // the tall mass beside the doorway (commons-178892878), top 15.6 to 16.6
SW_SOUTH_TOP = 13.8;   // the survey has 15.6 to 16.6 here, but that is a small tree growing on the wall beside it
DRUM = [0.5, 6.3];  // centre of the round 18th-century top on it
DRUM_R = 3.0;       // laser points above 18.8 m span about 6 m
DRUM_TOP = 18.6;
DOME_H = 2.8;       // the highest point is 21.4 m, under the weathervane

NW_TURRET = [-1.5, 41.5, 5.0, 50.5];   // ruined, about 14.3 with stubs to 15.5
NE_TURRET = [29.5, 43.0, 37.2, 51.2];  // about 14.2, with an 18th-century roofed room on it to 16.7
NE_ROOM = [31.0, 45.0, 36.0, 50.0];

SE_BLOCK = [22.0, S, 35.0, 16.3];      // the chapel block, walls to 15.0 under a tiled roof to 17.1
SE_SOUTH = [28.5, -1.0, 37.0, 4.0];     // the turret on the south side of the apse, flat top 14.6 to 15.2
APSE_C = [36.2, 10.0];                 // the apse projects to 42.7 m and spans 3.7 to 16.3 m
APSE_R = 6.4;
SE_EAVES = 15.0;
SE_RIDGE = 17.1;

SOUTH_ROOF = [4.5, 0.0, 22.0, 8.0];    // tiled roof whose eaves sit on the south wall (commons-163502150), ridge 15.1 at y = 4
LANTERN = [10.0, 22.0, 22.0, 38.0];    // glass roof over the main hall, to 15.2

PLINTH = 2.1;       // top of the battered plinth, with a chamfered course of Barnack stone. About 3 m of rough sloping
BATTER = 1.0;       // rubble shows above the grass in commons-163502150, standing out by about a metre at its foot
UPPER = 6.5;        // where the upper storey's quoins of Roman brick begin, and the course of brick on edge

// Windows and the doorway. Sizes are read from photographs, with the wall's height as the ruler
UP_SILL = 8.0;  UP_W = 1.6;  UP_H = 2.9;     // the round-headed windows of the upper storey
LOW_SILL = 4.5; LOW_W = 1.0; LOW_H = 1.5;    // the smaller ones of the lower storey
SLIT_W = 0.6;                                // narrow loops on the north and west
DOOR_X = 6.6; DOOR_SILL = 1.4; DOOR_W = 2.0; DOOR_H = 3.3;   // the Norman doorway, with three orders round it

WALLS = "stained-rubble";         // septaria, Roman brick and ragstone, pale honey-buff in photographs
QUOIN_LOW = "ashlar";              // Barnack and Caen stone in the lower storey
QUOIN_UP = "old-red-brick";        // Roman brick above
ROOF = "clay-tile";                // orange-red in photographs
PLINTH_STONE = "rubble";          // the battered foot, of rougher, greyer rubble and flint

// ---- Pieces ----
module block(r, top) translate([r[0], r[1], BASE]) cube([r[2] - r[0], r[3] - r[1], top - BASE]);

module plinth(r) {
  material(PLINTH_STONE) hull() {
    translate([r[0] - BATTER, r[1] - BATTER, BASE]) cube([r[2] - r[0] + 2 * BATTER, r[3] - r[1] + 2 * BATTER, 0.01]);
    translate([r[0], r[1], PLINTH]) cube([r[2] - r[0], r[3] - r[1], 0.01]);
  }
  material(QUOIN_LOW) translate([r[0] - 0.08, r[1] - 0.08, PLINTH]) cube([r[2] - r[0] + 0.16, r[3] - r[1] + 0.16, 0.3]);
}

// Stones up a corner: sx and sy are +1 or -1, the way the corner points
module quoin(x, y, sx, sy, top) {
  at = [sx > 0 ? x - 0.6 : x - 0.03, sy > 0 ? y - 0.6 : y - 0.03];
  material(QUOIN_LOW) translate([at[0], at[1], PLINTH]) cube([0.63, 0.63, UPPER - PLINTH]);
  material(QUOIN_UP) translate([at[0], at[1], UPPER]) cube([0.63, 0.63, top - UPPER]);
}
module quoins(r, top) {
  quoin(r[0], r[1], -1, -1, top); quoin(r[2], r[1], 1, -1, top);
  quoin(r[2], r[3], 1, 1, top);   quoin(r[0], r[3], -1, 1, top);
}

// A flat pilaster buttress on a wall, standing in a stand()
module pilaster_buttress(along, width = 2.4, top = WALL_TOP, out = 0.45) {
  material(WALLS) translate([along - width / 2, -out, BASE]) cube([width, out + 0.1, top - BASE]);
  for (side = [-1, 1]) material("faded-brick") translate([along + side * (width / 2 - 0.25) - 0.25, -out - 0.03, UPPER]) cube([0.5, 0.5, top - UPPER]);
}

module brick_course(from, to) stand(from, to) material(QUOIN_UP) translate([0, -0.03, UPPER]) cube([norm(to - from), 0.1, 0.25]);

module apse(top) {
  intersection() {
    translate([APSE_C[0], APSE_C[1], BASE]) cylinder(r = APSE_R, h = top - BASE, $fn = 36);
    translate([E - 0.1, APSE_C[1] - APSE_R - 1, BASE - 1]) cube([APSE_R + 10, 2 * APSE_R + 2, top - BASE + 2]);
  }
  translate([E - 0.1, APSE_C[1] - APSE_R, BASE]) cube([APSE_C[0] - E + 0.1, 2 * APSE_R, top - BASE]);
}

// A round-headed window on the apse, at an angle from due east
module apse_window(angle, sill, w, h) translate([APSE_C[0], APSE_C[1], 0]) rotate(angle) translate([APSE_R, 0, sill]) rotate(90)
  opening("round", w, h, depth = 0.5, fill = "louvres", sides = QUOIN_UP);

module up_window(x) translate([x, 0, UP_SILL]) opening("round", UP_W, UP_H, depth = 0.5, fill = "louvres", sides = QUOIN_UP);
module low_window(x, w = LOW_W, h = LOW_H) translate([x, 0, LOW_SILL]) opening("round", w, h, depth = 0.5, fill = "louvres", sides = QUOIN_LOW);
module slit(x, sill, h = 1.8) translate([x, 0, sill]) opening("round", SLIT_W, h, depth = 0.6, fill = "shadow", sides = QUOIN_UP);

// ---- The keep ----
part("keep") {
openings() {
  union() {
    material(WALLS) {
      block([W, S, E, N], WALL_TOP);
      block(SW_TURRET, SW_TOP);
      block(SW_SOUTH, SW_SOUTH_TOP);
      block(NW_TURRET, 14.3);
      block(NE_TURRET, 14.2);
      block(SE_BLOCK, WALL_TOP + 0.3);   // at wall height in front; only the roof rises behind (commons-163502150)
      block(SE_SOUTH, 15.1);
      block([28.0, -2.0, 31.5, -0.9], 14.6);   // a broad pilaster at its west corner, in the laser points
      apse(SE_EAVES);
      // broken stubs on the north-west turret, from the survey and the view from the north
      translate([-1.5, 43.0, 14]) cube([2.6, 2.5, 1.5]);
      translate([2.8, 47.6, 14]) cube([2.2, 2.9, 1.3]);
    }
  }
  // South front, west to east (photographs commons-163502150, commons-31876377, commons-178892878)
  stand([W, S], [E, S]) {
    // the Norman doorway: three moulded orders stepping in, with a label over them (RCHME)
    translate([DOOR_X, 0, DOOR_SILL]) opening("round", DOOR_W + 1.5, DOOR_H + 0.75, depth = 0.35, sides = "caen-stone", ring = "caen-stone", ring_width = 0.3, proud = 0.15);
    translate([DOOR_X, 0, DOOR_SILL]) opening("round", DOOR_W + 1.0, DOOR_H + 0.5, depth = 0.7, sides = "caen-stone");
    translate([DOOR_X, 0, DOOR_SILL]) opening("round", DOOR_W + 0.5, DOOR_H + 0.25, depth = 1.05, sides = "caen-stone");
    translate([DOOR_X, 0, DOOR_SILL]) opening("round", DOOR_W, DOOR_H, depth = 3.5, sides = QUOIN_LOW, fill = "shadow");
    // placed along the wall from where the photographer of commons-163502150 stood
    for (x = [10.1, 18.1, 25.6]) up_window(x);
    low_window(10.6);
    low_window(25.7, 1.2, 1.7);
  }
  stand([SE_SOUTH[0], SE_SOUTH[1]], [SE_SOUTH[2], SE_SOUTH[1]]) translate([32.4 - SE_SOUTH[0], 0, 0]) up_window(0);  // the tall block beside the apse
  // East face, north of the apse: four windows above and three below (RCHME)
  stand([E, 16.3], [E, 43.0]) {
    for (y = [4, 10, 16, 22]) up_window(y);
    for (y = [6, 14, 22]) low_window(y);
  }
  apse_window(-40, UP_SILL, 1.3, 2.6);
  apse_window(35, UP_SILL, 1.3, 2.6);
  apse_window(35, LOW_SILL, 1.1, 1.7);
  apse_window(-75, UP_SILL + 0.5, 0.45, 1.6);
  // North face, east to west: five narrow windows above and three below, seen small from outside
  stand([E, N], [W, N]) {
    for (x = [8, 12, 18, 22, 27]) slit(x, 8.5, 2.0);
    for (x = [9, 17, 26]) slit(x, 3.5);
  }
  // West face, north to south: three pairs above and three single ones below
  stand([W, 41.5], [W, 14.5]) {
    for (y = [4.5, 12.5, 20.5]) { slit(y - 1, 8.5, 2.0); slit(y + 1, 8.5, 2.0); }
    for (y = [5.5, 13.5, 21.5]) slit(y, 3.5);
  }
  // A small window in the round top of the south-west turret
  translate([DRUM[0], DRUM[1] - DRUM_R, 15.6]) opening("round", 0.6, 1.0, depth = 0.4, fill = "shadow", sides = QUOIN_UP);
}

// The battered plinth round everything, and the corner stones
plinth([W, S, E, N]); plinth(SW_TURRET); plinth(SW_SOUTH); plinth(NW_TURRET); plinth(NE_TURRET); plinth(SE_BLOCK); plinth(SE_SOUTH);
material(PLINTH_STONE) intersection() {
  translate([APSE_C[0], APSE_C[1], BASE]) cylinder(r1 = APSE_R + BATTER, r2 = APSE_R, h = PLINTH - BASE, $fn = 36);
  translate([E, APSE_C[1] - APSE_R - 2, BASE]) cube([APSE_R + 3, 2 * APSE_R + 4, PLINTH - BASE]);
}
// The pale freestone at the foot of the turret beside the doorway (commons-163502150, commons-178892878)
material("caen-stone") translate([SW_SOUTH[0] - 0.04, SW_SOUTH[1] - 0.04, PLINTH]) cube([SW_SOUTH[2] - SW_SOUTH[0] + 0.08, 0.3, 4.2]);
material("caen-stone") translate([SW_TURRET[0] - 0.04, SW_TURRET[1] - 0.04, PLINTH]) cube([SW_SOUTH[0] - SW_TURRET[0] + 0.08, 0.3, 3.6]);
quoins(SW_TURRET, SW_TOP); quoins(SW_SOUTH, SW_SOUTH_TOP); quoins(NW_TURRET, 14.3); quoins(NE_TURRET, 14.2); quoins(SE_SOUTH, 15.1);

// Pilaster buttresses: two bays on the north, three on the east and west (RCHME), and five round the apse
stand([E, N], [W, N]) pilaster_buttress(17);
stand([W, N], [W, S]) for (y = [15.5, 28]) pilaster_buttress(y);
stand([E, S], [E, N]) for (y = [24.5, 34.5]) pilaster_buttress(y);
for (a = [-60, -20, 20, 60]) translate([APSE_C[0], APSE_C[1], 0]) rotate(a) translate([APSE_R - 0.1, -0.9, BASE]) {
  material(WALLS) cube([0.45, 1.8, SE_EAVES - BASE]);
  material(QUOIN_UP) translate([0.1, 0.55, UPPER]) cube([0.4, 0.7, SE_EAVES - UPPER]);
}

// The course of Roman brick on edge near the foot of the upper storey, on the east and north faces
// The course of Roman brick on edge that the inventory records on the east and north faces doesn't stand out in photographs, so it is left out
}


// ---- Broken tops ----
// The north and west walls and the north-west and north-east turrets were left ragged after 1683
// (commons-150405523, commons-28352432, commons-178892878). The south front was made good in the 18th century.
// Which stones stand higher is made up; the heights stay within the survey's 13.0 to 14 m
function rough(i) = 0.15 + 0.75 * abs(sin(i * 137.5) * cos(i * 61.0));
module crest(from, to, thick, top, step = 1.3) {
  n = floor(norm(to - from) / step);
  seed = from[0] * 3 + from[1] * 7;
  tops = [for (i = [0:n]) [i * norm(to - from) / n, top + rough(i + seed) * (i == 0 || i == n ? 0.3 : 1)]];
  ruined_wall(from, to, thick, tops, base = top - 0.3);
}
part("keep") material(WALLS) {
  crest([E - 6, N], [W + 5, N], 2.5, WALL_TOP);
  crest([W, N - 7], [W, 16], 2.5, WALL_TOP);
  crest([NW_TURRET[2], NW_TURRET[3]], [NW_TURRET[0], NW_TURRET[3]], 1.5, 14.3, 1.1);
  crest([NW_TURRET[0], NW_TURRET[3]], [NW_TURRET[0], NW_TURRET[1]], 1.5, 14.3, 1.1);
  crest([NE_TURRET[2], NE_TURRET[3]], [NE_TURRET[0], NE_TURRET[3]], 1.0, 14.2, 1.1);
  crest([NE_TURRET[2], NE_TURRET[1]], [NE_TURRET[2], NE_TURRET[3]], 1.0, 14.2, 1.1);
  crest([SW_TURRET[0], SW_TURRET[3]], [SW_TURRET[0], SW_TURRET[1]], 1.2, SW_TOP, 1.0);
}

// ---- Roofs ----
// The flat roof between the walls, and the glass roof over the main hall
part("roof") {
material("weathered-lead") translate([W + 3, S + 3, WALL_TOP - 0.1]) cube([E - W - 6, N - S - 6, 0.12]);
house([LANTERN[0], LANTERN[1]], [LANTERN[2], LANTERN[3]], WALL_TOP + 0.5, 15.2, walls = "weathered-lead", roof = "window-glass", along = "y", hip = 4, overhang = 0.1, base = WALL_TOP - 0.1);
}
// The tiled roof behind the south wall, hipped at its west end
part("keep") {
house([SOUTH_ROOF[0], SOUTH_ROOF[1]], [SOUTH_ROOF[2], SOUTH_ROOF[3]], WALL_TOP + 0.4, 15.1, walls = WALLS, roof = ROOF, along = "x", hip = 2, overhang = 0.2, base = WALL_TOP - 0.2);
// The chapel block's hipped roof, and the half cone over the apse
house([SE_BLOCK[0], S - 0.3], [APSE_C[0], 16.7], WALL_TOP + 0.6, SE_RIDGE, walls = WALLS, roof = ROOF, along = "x", hip = 3, overhang = 0.3, base = WALL_TOP);  // ridge at y = 8.2, as in the survey
material(ROOF) intersection() {
  translate([APSE_C[0], APSE_C[1], SE_EAVES - 0.05]) cylinder(r1 = APSE_R + 0.3, r2 = 0.2, h = (SE_RIDGE - SE_EAVES) * (APSE_R + 0.3) / 6.4, $fn = 36);
  translate([APSE_C[0], APSE_C[1] - APSE_R - 1, SE_EAVES - 1]) cube([APSE_R + 2, 2 * APSE_R + 2, 5]);
}
house([SE_SOUTH[0], SE_SOUTH[1]], [SE_SOUTH[2], SE_SOUTH[3] + 2], 15.1, 16.9, walls = WALLS, roof = ROOF, along = "x", hip = 1.8, overhang = 0.3, base = 14.9);
}

// The round top of the south-west turret, with its dome and weathervane
part("cupola") {
material(WALLS) translate([DRUM[0], DRUM[1], SW_TOP - 0.2]) cylinder(r = DRUM_R, h = DRUM_TOP - SW_TOP + 0.2, $fn = 32);
material("ashlar") translate([DRUM[0], DRUM[1], DRUM_TOP - 0.25]) cylinder(r = DRUM_R + 0.12, h = 0.25, $fn = 32);
material("red-brown-clay-tile") translate([DRUM[0], DRUM[1], DRUM_TOP]) dome(DRUM_R + 0.05, DOME_H, sides = 32, rings = 6);
material("black-iron") translate([DRUM[0], DRUM[1], DRUM_TOP + DOME_H - 0.1]) {
  cylinder(r = 0.04, h = 1.6, $fn = 6);
  translate([-0.5, -0.02, 1.2]) cube([1.0, 0.04, 0.3]);
}

}
// The little roofed room on the north-east turret
part("turret-room") {
material(WALLS) block(NE_ROOM, 15.4);
house([NE_ROOM[0], NE_ROOM[1]], [NE_ROOM[2], NE_ROOM[3]], 15.4, 16.7, walls = WALLS, roof = ROOF, along = "x", hip = 2.5, overhang = 0.3, base = 15.2);
}

// ---- The timber bridge to the doorway ----
// It runs south from the door over the Roman foundations, 3.2 m wide. Its deck is 1.3 m high at the door and
// 0.9 m at 16 m out, and its rails 1 m above that, in the laser points of 2018 and 2022 (photograph commons-163502150)
BRIDGE_X = [5.0, 8.2];
BRIDGE_FAR = -20.5;      // where it meets the path, 0.4 m above zero
DECK_NEAR = 1.3;
DECK_FAR = 0.5;
function deck(y) = DECK_NEAR + (y - S) / (BRIDGE_FAR - S) * (DECK_FAR - DECK_NEAR);
part("bridge") {
material("timber") {              // pale timber in commons-163502150
  hull() {
    translate([BRIDGE_X[0], S - 0.1, DECK_NEAR - 0.25]) cube([BRIDGE_X[1] - BRIDGE_X[0], 0.2, 0.25]);
    translate([BRIDGE_X[0], BRIDGE_FAR, DECK_FAR - 0.25]) cube([BRIDGE_X[1] - BRIDGE_X[0], 0.2, 0.25]);
  }
  for (x = BRIDGE_X) {
    hull() {
      translate([x - 0.05, S - 0.1, DECK_NEAR + 0.9]) cube([0.1, 0.1, 0.12]);
      translate([x - 0.05, BRIDGE_FAR, DECK_FAR + 0.9]) cube([0.1, 0.1, 0.12]);
    }
    hull() {
      translate([x - 0.03, S - 0.1, DECK_NEAR + 0.45]) cube([0.06, 0.1, 0.08]);
      translate([x - 0.03, BRIDGE_FAR, DECK_FAR + 0.45]) cube([0.06, 0.1, 0.08]);
    }
    for (i = [0:10]) let(y = S - 0.1 + i * (BRIDGE_FAR - S + 0.1) / 10) translate([x - 0.06, y, deck(y)]) cube([0.12, 0.12, 1.05]);
  }
}
material("timber") for (y = [-5, -10, -15]) translate([BRIDGE_X[0] + 0.4, y, BASE]) cube([BRIDGE_X[1] - BRIDGE_X[0] - 0.8, 0.5, deck(y) - 0.25 - BASE]);
}

// ---- Low foundations in the grass in front of the south side ----
// Seen in photographs commons-163502150 and commons-31876377. The laser points show them 0.6 to 0.9 m above
// the grass (-1.1 m): an enclosure in front of the chapel end, and a long wall further out
GRASS = -1.1;
part("foundations") material("old-rubble") {
  difference() {
    translate([29.0, -10.5, GRASS - 0.4]) cube([7.0, 6.0, 1.3]);
    translate([29.8, -9.7, GRASS - 0.5]) cube([5.4, 4.4, 1.5]);
  }
  translate([11.0, -10.0, GRASS - 0.4]) cube([18.2, 0.8, 1.0]);
}
