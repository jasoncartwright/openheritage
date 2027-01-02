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
SW_TOP = 14.2;         // 14.3 to 14.6 m on its western part in the survey, a little above the wall top as in commons-178892878
SW_SOUTH = [1.0, -1.8, 5.5, 2.5];      // the tall mass beside the doorway (commons-178892878), top 15.6 to 16.6
SW_SOUTH_TOP = 13.8;   // the survey has 15.6 to 16.6 here, but that is a small tree growing on the wall beside it
DRUM = [0.5, 6.3];  // centre of the round 18th-century top on it
DRUM_R = 3.0;       // laser points above 18.8 m span about 6 m
DRUM_TOP = 19.4;    // the survey has the edge of the dome at 19.5 m
DOME_H = 1.9;       // the highest point is 21.4 m, under the weathervane
SW_ROOF = [-3.8, 9.4, 2.2, 15.3];      // tiled lean-to against its north side, from 15.3 m down to 12.8 (commons-28352432)

NW_TURRET = [-1.8, 41.3, 4.5, 50.5];   // ruined. Its west and north sides stand 2 to 3 m above the walls: 15.0 to 16.4 in the survey
NW_BACK = [2.2, 45.2];                 // its inner corner, south-east of this, is level with the flat roof
NW_TOP = 15.1;
NE_TURRET = [29.5, 43.0, 37.2, 51.2];  // about 13, with an 18th-century roofed room on it to 17.0
NE_TOP = 12.9;
NE_ROOM = [30.4, 43.4, 35.8, 49.8];

SE_BLOCK = [22.0, S, 35.0, 16.3];      // the chapel block, walls to 15.0 under a tiled roof to 17.1
SE_SOUTH = [28.5, -1.9, 36.5, 4.0];     // the turret on the south side of the apse. Its front is one flat face (commons-163502150)
SE_SOUTH_TOP = 14.5;                   // eaves, under a hipped roof whose ridge is 16.7 m at x = 32.4
APSE_C = [36.2, 10.0];                 // the apse projects to 42.7 m and spans 3.7 to 16.3 m
APSE_R = 6.4;
SE_EAVES = 14.6;
SE_RIDGE = 17.1;

SOUTH_ROOF = [4.5, 0.0, 22.0, 8.0];    // tiled roof whose eaves sit on the south wall (commons-163502150), ridge 15.1 at y = 4
LANTERN = [10.0, 22.0, 22.0, 38.0];    // glass roof over the main hall, to 15.2

PLINTH = 2.1;       // top of the battered plinth, with a chamfered course of Barnack stone. About 3 m of rough sloping
BATTER = 1.0;       // rubble shows above the grass in commons-163502150, standing out by about a metre at its foot
UPPER = 6.5;        // where the upper storey's quoins of Roman brick begin, and the course of brick on edge

// Windows and the doorway. Sizes are read from photographs, with the wall's height as the ruler
UP_SILL = 8.0;  UP_W = 1.6;  UP_H = 2.9;     // the round-headed windows of the upper storey
LOW_SILL = 4.5; LOW_W = 1.0; LOW_H = 1.5;    // the smaller ones of the lower storey
DOOR_X = 6.6; DOOR_SILL = 1.4; DOOR_W = 2.0; DOOR_H = 3.3;   // the Norman doorway, with three orders round it

WALLS = "septaria-and-brick";     // septaria with broken courses of Roman brick all through it
QUOIN_LOW = "ashlar";              // Barnack and Caen stone in the lower storey
QUOIN_UP = "old-red-brick";        // Roman brick above
ROOF = "clay-tile";                // orange-red in photographs
PLINTH_STONE = "granite-rubble";          // the battered foot is greyer flint rubble, under a pale course of stone (own photographs, 2 January 2027)

// ---- Pieces ----
module block(r, top) translate([r[0], r[1], BASE]) cube([r[2] - r[0], r[3] - r[1], top - BASE]);

module plinth(r) {
  material(PLINTH_STONE) hull() {
    translate([r[0] - BATTER, r[1] - BATTER, BASE]) cube([r[2] - r[0] + 2 * BATTER, r[3] - r[1] + 2 * BATTER, 0.01]);
    translate([r[0], r[1], PLINTH]) cube([r[2] - r[0], r[3] - r[1], 0.01]);
  }
  material(QUOIN_LOW) translate([r[0] - 0.06, r[1] - 0.06, PLINTH - 0.25]) cube([r[2] - r[0] + 0.12, r[3] - r[1] + 0.12, 0.3]);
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
  for (side = [-1, 1]) material(QUOIN_UP) translate([along + side * (width / 2 - 0.25) - 0.25, -out - 0.03, UPPER]) cube([0.5, 0.5, top - UPPER]);
}

module apse(top) {
  intersection() {
    translate([APSE_C[0], APSE_C[1], BASE]) cylinder(r = APSE_R, h = top - BASE, $fn = 36);
    translate([E - 0.1, APSE_C[1] - APSE_R - 1, BASE - 1]) cube([APSE_R + 10, 2 * APSE_R + 2, top - BASE + 2]);
  }
  translate([E - 0.1, APSE_C[1] - APSE_R, BASE]) cube([APSE_C[0] - E + 0.1, 2 * APSE_R, top - BASE]);
}

// A round-headed window on the apse, at an angle from due east
module apse_window(angle, sill, w, h) translate([APSE_C[0], APSE_C[1], 0]) rotate(angle) translate([APSE_R, 0, sill]) rotate(90)
  casement_window(w, h, lights = 2, panes = [1, 4], kind = "round", depth = 0.5, frame = "grey-paint", sides = QUOIN_UP);

// glazed in the 1930s with grey frames of two lights (commons-163502150, commons-906072)
module up_window(x) translate([x, 0, UP_SILL]) casement_window(UP_W, UP_H, lights = 2, panes = [1, 4], kind = "round", depth = 0.5, frame = "grey-paint", sides = QUOIN_UP);
module low_window(x, w = LOW_W, h = LOW_H) translate([x, 0, LOW_SILL]) casement_window(w, h, lights = 2, panes = [1, 3], kind = "round", depth = 0.5, frame = "grey-paint", sides = QUOIN_LOW);
// Narrow loops with pale stone edges, as in commons-150405523 and commons-112707240
module slit(x, sill, h = 1.6, w = 0.35) translate([x, 0, sill]) opening("round", w, h, depth = 0.5, fill = "shadow", sides = "caen-stone", ring = "caen-stone", ring_width = 0.15, proud = 0.02);

// ---- The keep ----
part("keep") {
openings() {
  union() {
    material(WALLS) {
      block([W, S, E, N], WALL_TOP);
      block([SW_TURRET[0], SW_TURRET[1], SW_TURRET[2], SW_ROOF[1]], SW_TOP);
      block(SW_TURRET, 12.6);
      block(SW_SOUTH, SW_SOUTH_TOP);
      block(NW_TURRET, WALL_TOP);
      block([NW_TURRET[0], NW_TURRET[1], NW_BACK[0], NW_TURRET[3]], NW_TOP);
      block([NW_TURRET[0], NW_BACK[1], NW_TURRET[2], NW_TURRET[3]], NW_TOP);
      block(NE_TURRET, NE_TOP);
      block(SE_BLOCK, WALL_TOP + 0.3);   // at wall height in front; only the roof rises behind (commons-163502150)
      block(SE_SOUTH, SE_SOUTH_TOP);
      apse(SE_EAVES);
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
    low_window(10.6, 1.4);
    low_window(25.7, 1.2, 1.7);
  }
  stand([SE_SOUTH[0], SE_SOUTH[1]], [SE_SOUTH[2], SE_SOUTH[1]]) translate([32.7 - SE_SOUTH[0], 0, 0]) up_window(0);  // the tall block beside the apse
  // East face, north of the apse: narrow loops, like those on the north and west (RCHME). Where they are is worked out from
  // commons-112707240, apart from the northernmost, which a tree hides. The southernmost upper one is blocked
  stand([E, 0], [E, 43.0]) {
    // a small door at the top of the plinth, reached by a timber stair
    translate([29.5, 0, PLINTH - 0.2]) opening("round", 1.1, 2.2, depth = 0.4, fill = "door", sides = QUOIN_LOW);
    for (y = [30.0, 36.2, 39.5]) slit(y, 9.2, 1.5);
    for (z = [6.5, 8.8]) slit(27.6, z, 0.6, 0.25);
    for (y = [20.5, 36.8]) slit(y, 4.5, 1.2);
  }
  apse_window(0, UP_SILL, 1.6, 2.6);     // one above the other on its axis, in an own photograph from the east
  apse_window(0, LOW_SILL, 1.5, 1.9);
  apse_window(-75, UP_SILL + 0.5, 0.45, 1.6);
  // North face: five narrow loops above and three below (RCHME), one upper and one lower of them east of the buttress. Where
  // they are on this side and the west is worked out from commons-150405523
  stand([E, N], [W, N]) {
    for (x = [28.1, 22.0, 14.4, 11.4, 8.3]) slit(E - x, 8.6);
    for (x = [28.3, 22.1, 12.5]) slit(E - x, 4.0, 1.2);
  }
  // West face, north to south: three pairs above and three single ones below
  stand([W, 41.3], [W, 15.5]) {
    for (y = [38.6, 36.1, 29.6, 26.1, 19.6, 17.2]) slit(41.3 - y, 8.6);
    for (y = [37.3, 27.8, 18.0]) slit(41.3 - y, 4.0, 1.2);
  }
  // Loops in the west face of the north-west turret
  stand([NW_TURRET[0], NW_TURRET[3]], [NW_TURRET[0], NW_TURRET[1]]) {
    slit(4.3, 11.0, 1.5);
    for (x = [2.7, 6.2]) slit(x, 7.2, 0.6, 0.3);
  }
}

// The battered plinth round everything, and the corner stones
plinth([W, S, E, N]); plinth(SW_TURRET); plinth(SW_SOUTH); plinth(NW_TURRET); plinth(NE_TURRET); plinth(SE_BLOCK); plinth(SE_SOUTH);
material(PLINTH_STONE) intersection() {
  translate([APSE_C[0], APSE_C[1], BASE]) cylinder(r1 = APSE_R + BATTER, r2 = APSE_R, h = PLINTH - BASE, $fn = 36);
  translate([E, APSE_C[1] - APSE_R - 2, BASE]) cube([APSE_R + 3, 2 * APSE_R + 4, PLINTH - BASE]);
}
// The pale freestone at the foot of the turret beside the doorway (commons-163502150, commons-178892878)
quoins(SW_TURRET, 12.6); quoins(SW_SOUTH, SW_SOUTH_TOP); quoins([NW_TURRET[0], NW_BACK[1], NW_TURRET[2], NW_TURRET[3]], NW_TOP);
quoin(NW_TURRET[0], NW_TURRET[1], -1, -1, NW_TOP); quoins(NE_TURRET, NE_TOP); quoins(SE_SOUTH, SE_SOUTH_TOP);

// Pilaster buttresses: one on the north, which has two bays, two on the east and west, which have three, and four round the
// apse (RCHME). Where they stand is worked out from commons-150405523 and commons-112707240, and the laser points
stand([E, N], [W, N]) pilaster_buttress(E - 19.2, 3.0, out = 0.7);
stand([W, N], [W, S]) for (y = [32.2, 22.1]) pilaster_buttress(N - y, 2.6, out = 0.7);
stand([E, S], [E, N]) for (y = [24.7, 33.4]) pilaster_buttress(y - S);
for (a = [-60, -20, 20, 60]) translate([APSE_C[0], APSE_C[1], 0]) rotate(a) translate([APSE_R - 0.1, -0.9, BASE]) {
  material(WALLS) cube([0.45, 1.8, SE_EAVES - BASE]);
  material(QUOIN_UP) translate([0.1, 0.55, UPPER]) cube([0.4, 0.7, SE_EAVES - UPPER]);
}

}


// Pale freestone at the foot of the block beside the doorway (own photographs)
part("keep") material("caen-stone") translate([SW_SOUTH[0] - 0.04, SW_SOUTH[1] - 0.04, PLINTH]) cube([SW_SOUTH[2] - SW_SOUTH[0] + 0.08, 0.3, 3.2]);

// ---- Broken tops ----
// The north and west walls and the north-west turret were left ragged after 1683
// (commons-150405523, commons-28352432, commons-178892878). The south front was made good in the 18th century.
// Which stones stand higher is made up; the heights stay within the survey's 13.0 to 14 m
function rough(i) = 0.1 + 1.9 * pow(rands(0, 1, 1, i * 7 + 3)[0], 2);
// Walls: broken but mostly level, in stretches of uneven length a little up or down (own photographs).
// Turrets: ragged, with stumps standing up. Which stones stand higher is made up; heights are from the survey
module crest(from, to, thick, top, step = 1.2, amp = 0.5) {
  len = norm(to - from);
  seed = floor(from[0] * 3 + from[1] * 7);
  n = max(2, floor(len / step));
  gaps = rands(0.4, 1.6, n, seed);
  total = [for (i = [0:n]) sum_to(gaps, i)];
  hs = rands(0, 1, n + 1, seed + 1);
  tops = [for (i = [0:n]) [total[i] * len / total[n], top + amp * pow(hs[i], 2) * (i == 0 || i == n ? 0.3 : 1)]];
  ruined_wall(from, to, thick, tops, base = top - 0.3);
}
module level_top(from, to, thick, top, amp = 0.45) {
  len = norm(to - from);
  seed = floor(from[0] * 5 + from[1] * 11);
  n = max(1, floor(len / 2.5));
  w = rands(1.0, 4.0, n, seed);
  total = [for (i = [0:n]) sum_to(w, i)];
  h = rands(0, 1, n, seed + 2);
  stand(from, to) for (i = [0:n - 1]) translate([total[i] * len / total[n], 0, top - 0.05]) cube([(total[i + 1] - total[i]) * len / total[n] + 0.01, thick, 0.05 + amp * h[i]]);
}
function sum_to(v, i) = i <= 0 ? 0 : v[i - 1] + sum_to(v, i - 1);
part("keep") material(WALLS) {
  level_top([E - 6, N], [W + 5, N], 2.5, WALL_TOP + 0.2, 0.7);
  level_top([W, N - 7], [W, 16], 2.5, WALL_TOP + 0.2, 0.7);
  crest([NW_TURRET[2], NW_TURRET[3]], [NW_TURRET[0], NW_TURRET[3]], 1.8, NW_TOP, 1.0, 1.0);
  crest([NW_TURRET[0], NW_TURRET[3]], [NW_TURRET[0], NW_TURRET[1]], 1.8, NW_TOP, 1.0, 1.0);
  crest([NW_TURRET[2], NW_BACK[1]], [NW_TURRET[2], NW_TURRET[3]], 1.5, NW_TOP, 1.0, 0.8);
  crest([SW_TURRET[0], SW_ROOF[1]], [SW_TURRET[0], SW_TURRET[1]], 1.2, SW_TOP, 1.0, 1.2);
  // the broken top of the block beside the doorway, with a small tree growing on it (commons-163502150, commons-178892878)
  crest([SW_SOUTH[0], SW_SOUTH[1]], [SW_SOUTH[2], SW_SOUTH[1]], 1.5, SW_SOUTH_TOP, 0.9, 1.2);
  crest([SW_TURRET[0], SW_TURRET[1]], [SW_SOUTH[0], SW_TURRET[1]], 1.5, SW_TOP, 0.9, 1.2);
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
  translate([APSE_C[0], APSE_C[1], SE_EAVES - 0.05]) cylinder(r1 = APSE_R + 0.6, r2 = 0.2, h = (SE_RIDGE - SE_EAVES) * (APSE_R + 0.6) / 6.4, $fn = 36);   // eaves standing out over the wall (commons-906072)
  translate([APSE_C[0], APSE_C[1] - APSE_R - 1, SE_EAVES - 1]) cube([APSE_R + 2, 2 * APSE_R + 2, 5]);
}
house([SE_SOUTH[0], SE_SOUTH[1]], [SE_SOUTH[2], 9.0], SE_SOUTH_TOP, 16.8, walls = WALLS, roof = ROOF, along = "y", hip = 4, overhang = 0.3, base = SE_SOUTH_TOP - 0.2);
// The lean-to on the south-west turret, north of its round top
lean_to([SW_ROOF[0], SW_ROOF[1]], [SW_ROOF[2], SW_ROOF[3]], 12.8, 15.3, walls = WALLS, roof = ROOF, up = "-y", base = 12.4);
// A flagpole behind the turret beside the apse
material("white-paint") translate([30.3, 5.7, 15.0]) cylinder(r1 = 0.07, r2 = 0.04, h = 7.5, $fn = 8);
}

// The round top of the south-west turret, with its dome and weathervane
part("cupola") {
openings() {
  material(WALLS) translate([DRUM[0], DRUM[1], SW_TOP - 0.2]) cylinder(r1 = DRUM_R + 0.5, r2 = DRUM_R, h = DRUM_TOP - SW_TOP + 0.2, $fn = 32);   // wider at its foot
  // small windows on the south and north sides (commons-171640350, commons-28352432)
  for (a = [0, 180]) translate([DRUM[0], DRUM[1], 16.8]) rotate(a) translate([0, -DRUM_R - 0.15, 0])
    opening("round", 0.6, 1.1, depth = 0.6, fill = "shadow", sides = "caen-stone", ring = "caen-stone", ring_width = 0.12, proud = 0.1);
}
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
house([NE_ROOM[0], NE_ROOM[1]], [NE_ROOM[2], NE_ROOM[3]], 15.4, 17.0, walls = WALLS, roof = ROOF, along = "x", hip = 2.5, overhang = 0.3, base = 15.2);
// tiled skirts below it on the north and west, and the stump at the corner (commons-150405523)
lean_to([NE_TURRET[0], NE_ROOM[3]], [NE_TURRET[2] - 1.5, NE_TURRET[3]], NE_TOP - 0.1, 13.8, walls = WALLS, roof = ROOF, up = "-y", base = 12.5);
lean_to([NE_TURRET[0], NE_ROOM[1]], [NE_ROOM[0], NE_ROOM[3]], NE_TOP - 0.1, 13.6, walls = WALLS, roof = ROOF, up = "x", base = 12.5);
material(WALLS) block([NE_TURRET[2] - 1.5, NE_ROOM[3], NE_TURRET[2], NE_TURRET[3]], 14.2);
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
material("larch-boards") {       // honey-coloured timber in own photographs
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
    for (i = [0:10]) let(y = S - 0.1 + i * (BRIDGE_FAR - S + 0.1) / 10) translate([x - 0.07, y, deck(y)]) cube([0.14, 0.14, 1.1]);
    for (i = [0:95]) let(y = S - 0.2 + i * (BRIDGE_FAR - S + 0.2) / 96) translate([x - 0.02, y, deck(y) + 0.1]) cube([0.04, 0.05, 0.85]);   // close-set uprights
  }
}
material("concrete") for (y = [-5, -10, -15]) translate([BRIDGE_X[0] + 0.6, y, BASE]) cube([BRIDGE_X[1] - BRIDGE_X[0] - 1.2, 0.5, deck(y) - 0.25 - BASE]);   // pale piers
// a wall of flint along its west side, where the ground drops beside the keep (own photograph near the door)
material("flint") translate([BRIDGE_X[0] - 0.5, -12.0, BASE]) cube([0.5, 10.0, 1.0 - BASE - 0.4]);
// a frame of rusty steel over its far end
material("rail") {
  F = [BRIDGE_X[0] - 0.4, BRIDGE_X[1] + 0.4]; Y = [BRIDGE_FAR + 0.3, BRIDGE_FAR + 4.3]; TOP = DECK_FAR + 3.6;
  for (x = F, y = Y) translate([x - 0.08, y - 0.08, DECK_FAR - 0.6]) cube([0.16, 0.16, TOP - DECK_FAR + 0.6]);
  for (x = F) translate([x - 0.08, Y[0], TOP - 0.16]) cube([0.16, Y[1] - Y[0], 0.16]);
  for (y = Y) translate([F[0], y - 0.08, TOP - 0.16]) cube([F[1] - F[0], 0.16, 0.16]);
  for (x = F) hull() { translate([x - 0.05, Y[0], TOP - 1.4]) cube(0.1); translate([x - 0.05, (Y[0] + Y[1]) / 2, TOP - 0.1]) cube(0.1); }
  for (x = F) hull() { translate([x - 0.05, Y[1], TOP - 1.4]) cube(0.1); translate([x - 0.05, (Y[0] + Y[1]) / 2, TOP - 0.1]) cube(0.1); }
  for (y = Y, x = F) hull() { translate([x, y - 0.05, TOP - 1.2]) cube(0.1); translate([(F[0] + F[1]) / 2, y - 0.05, TOP + 0.6]) cube(0.1); }
}
}

// ---- The timber stair to the door on the east side ----
part("bridge") material("grey-boards") {
  // landing in front of the door, at y = 29.5, and steps down to the north
  translate([E, 16.3 + 13.2 - 0.8, PLINTH - 0.3]) cube([1.3, 1.6, 0.12]);
  for (c = [[E + 0.05, 16.3 + 12.4], [E + 1.2, 16.3 + 12.4], [E + 1.2, 16.3 + 14.0]]) translate([c[0], c[1], GRASS]) cube([0.1, 0.1, PLINTH - GRASS + 0.75]);
  for (i = [0:8]) translate([E + 0.1, 16.3 + 14.0 + i * 0.3, PLINTH - 0.3 - (i + 1) * (PLINTH - 0.3 - GRASS) / 9]) cube([1.1, 0.3, 0.06]);
  for (x = [E + 0.05, E + 1.2]) hull() {
    translate([x, 16.3 + 14.0, PLINTH + 0.6]) cube([0.06, 0.06, 0.06]);
    translate([x, 16.3 + 16.7, GRASS + 0.9]) cube([0.06, 0.06, 0.06]);
  }
}

// ---- Low foundations in the grass in front of the south side ----
// Seen in photographs commons-163502150 and commons-31876377. The laser points show them 0.6 to 0.9 m above
// the grass (-1.1 m): an enclosure in front of the chapel end, and a long wall further out
GRASS = -1.1;
part("foundations") material("old-rubble") {
  // low broken walls of rubble, uneven along their tops (own photographs); their shape follows the laser points
  ruined_wall([29.0, -10.5], [36.0, -10.5], 0.8, [[0, GRASS + 0.6], [1.5, GRASS + 0.9], [3.2, GRASS + 0.5], [5.0, GRASS + 0.8], [7.0, GRASS + 0.4]], base = GRASS - 0.4);
  ruined_wall([36.0, -10.5], [36.0, -4.5], 0.8, [[0, GRASS + 0.4], [2.0, GRASS + 0.9], [4.0, GRASS + 0.7], [6.0, GRASS + 0.9]], base = GRASS - 0.4);
  ruined_wall([29.0, -4.5], [29.0, -10.5], 0.8, [[0, GRASS + 0.8], [2.5, GRASS + 0.5], [4.5, GRASS + 0.7], [6.0, GRASS + 0.6]], base = GRASS - 0.4);
  ruined_wall([11.0, -10.0], [29.2, -10.0], 0.8, [[0, GRASS + 0.3], [2.5, GRASS + 0.6], [5.0, GRASS + 0.4], [8.0, GRASS + 0.7], [10.5, GRASS + 0.3], [13.0, GRASS + 0.5], [16.0, GRASS + 0.6], [18.2, GRASS + 0.4]], base = GRASS - 0.4);
}
