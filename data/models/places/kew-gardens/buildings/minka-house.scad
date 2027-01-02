// The Minka House. Lengths are in metres, and zero is the ground under the middle of the ridge, 4.9 m above sea level.
// y runs along the ridge, nearly north, and x is east. Every roof is from the laser points. The east side is from a
// photograph, whose camera was worked out from those roofs. No photograph shows the other three sides, so their walls
// are plain and their posts are a guess.

use <openheritage-1.scad>

MUD = "ochre-limewash";
POST = "dark-timber";
BARK = "grey-boards";

RIDGE = 7.75;             // the top of the thatch. The bundles on it reach 8.05
EAVE = 3.72;
SPAN = 4.55;              // from the ridge to the edge of the thatch
ENDS = [-8.2, 7.1];       // the two ends of the thatch
WALL = 4.2;               // from the ridge to the main walls
WALLS = [-7.75, 6.7];
// Lower roofs: [from, to]
NORTH = [[-6.55, -0.2], [6.1, 8.65]];
DOOR_ROOF = [[4, -7.7], [5.8, -1.7]];
WEST_ROOF = [[-5.9, -6.2], [-4, -1.2]];

// The thatch, thick and a little rounded at its edges
material("dark-thatch") translate([0, ENDS[1], 0]) rotate([90, 0, 0]) linear_extrude(ENDS[1] - ENDS[0])
  polygon([[-SPAN, EAVE], [-SPAN + 0.25, EAVE - 0.22], [-SPAN + 0.75, EAVE + 0.05], [0, RIDGE - 0.75], [SPAN - 0.75, EAVE + 0.05], [SPAN - 0.25, EAVE - 0.22], [SPAN, EAVE],
           [SPAN - 0.02, EAVE + 0.16], [2.4, 5.86], [0.45, RIDGE - 0.08], [0, RIDGE], [-0.45, RIDGE - 0.08], [-2.4, 5.86], [-SPAN + 0.02, EAVE + 0.16]]);
// Poles laid along the ridge, held down by crossed timbers
material("silvered-timber") {
  for (k = [[0, 0.1], [0.2, 0.04], [0.38, -0.1], [0.55, -0.26], [0.7, -0.42]], s = [-1, 1]) if (k[0] > 0 || s > 0)
    translate([s * k[0], ENDS[0] - 0.12, RIDGE + k[1]]) rotate([-90, 0, 0]) cylinder(r = 0.09, h = ENDS[1] - ENDS[0] + 0.24, $fn = 6);
  for (i = [0 : 7]) let (y = -7.3 + i * 1.95, lean = [0, 0, 0.55, -0.45, 0.45, 0.25, 0.2, 0][i]) for (s = [-1, 1])
    bar([-s * 0.12, y - s * lean * 0.3, RIDGE + 0.3], [s * 0.95, y + s * lean, RIDGE - 0.5], 0.14);
}

// The main walls, and the gables under the thatch
material(MUD) {
  box([-WALL, WALLS[0], -0.5], [WALL, WALLS[1], EAVE + 0.3]);
  translate([0, WALLS[1], 0]) rotate([90, 0, 0]) linear_extrude(WALLS[1] - WALLS[0]) polygon([[-WALL, EAVE - 0.1], [WALL, EAVE - 0.1], [0, RIDGE - 0.5]]);
}
module post(x, y, z0 = -0.5, z1 = EAVE, w = 0.18) material(POST) box([x - w / 2, y - w / 2, z0], [x + w / 2, y + w / 2, z1]);
P = 0.05;                 // how far a post stands out of the plaster
for (y = [-7.66, -4.35, -1.45, 0.35, 2.3, 4.3, 6.61]) for (s = [-1, 1]) post(s * (WALL - 0.09 + P), y);
for (x = [-2.1, 0, 2.1], y = [WALLS[0] + 0.09 - P, WALLS[1] - 0.09 + P]) post(x, y, -0.5, RIDGE - 0.9 - abs(x) * 0.95);
material(POST) {
  for (s = [-1, 1]) {
    box([s * WALL - 0.04, WALLS[0], EAVE - 0.25], [s * WALL + 0.04, WALLS[1], EAVE]);
    box([s * WALL - 0.04, -1.45, 2.3], [s * WALL + 0.04, WALLS[1], 2.45]);
  }
  for (y = WALLS) { box([-WALL, y - 0.04, EAVE - 0.2], [WALL, y + 0.04, EAVE]); box([-WALL, y - 0.04, 2.3], [WALL, y + 0.04, 2.45]); }
}
// The ends of the long beams, under the edge of the thatch
material("weathered-log") for (s = [-1, 1]) box([s * 3.95 - 0.13, ENDS[0] + 0.12, EAVE - 0.3], [s * 3.95 + 0.13, ENDS[1] - 0.15, EAVE - 0.05]);

// A low roof of bark in overlapping rows, from `high` beside the house down to `low` at its edge.
// `grow` is how far each side of its plan comes out from the house: [west, south, east, north]
module bark_roof(from, to, grow, high, low, rows = 8) material(BARK) for (k = [0 : rows - 1]) let (r = (rows - 1 - k) / rows)
  box([from[0] + grow[0] * r, from[1] + grow[1] * r, low + (high - low) * k / rows - 0.05], [to[0] - grow[2] * r, to[1] - grow[3] * r, low + (high - low) * (k + 1) / rows]);

// The low rooms round the north end
module north_rooms(grow_w, grow_e, grow_n, in, z0, z1) {
  box([NORTH[0][0] + in + grow_w, NORTH[0][1] + 0.3, z0], [0, NORTH[1][1] - in - grow_n, z1]);
  box([0, 1.6, z0], [NORTH[1][0] - in - grow_e, NORTH[1][1] - in - grow_n, z1]);
}
material(MUD) north_rooms(0, 0, 0, 0.42, -0.5, 2.72);
material(BARK) for (k = [0 : 7]) let (r = (7 - k) / 8, z = 2.66 + 0.085 * k) {
  box([NORTH[0][0] + 2.3 * (k / 8), NORTH[0][1], z - 0.05], [0, NORTH[1][1] - 1.95 * (k / 8), z + 0.085]);
  box([0, 1.3, z - 0.05], [NORTH[1][0] - 1.9 * (k / 8), NORTH[1][1] - 1.95 * (k / 8), z + 0.085]);
}
for (y = [0.19, 2.8, 5.5, 8.14]) post(NORTH[0][0] + 0.46, y, z1 = 2.72);
for (y = [1.69, 4.9, 8.14]) post(NORTH[1][0] - 0.46, y, z1 = 2.72);
for (x = [-3, 0, 3]) post(x, 8.19, z1 = 2.72);

// The low room on the west side
material(MUD) box([WEST_ROOF[0][0] + 0.35, WEST_ROOF[0][1] + 0.3, -0.5], [-4, WEST_ROOF[1][1] - 0.3, 2.9]);
bark_roof(WEST_ROOF[0], WEST_ROOF[1], [0, 0, 0, 0], 2.9, 2.85, 1);
material(BARK) for (k = [1 : 6]) box([WEST_ROOF[0][0] + k * 0.24, WEST_ROOF[0][1], 2.8 + k * 0.08], [-4, WEST_ROOF[1][1], 2.9 + k * 0.08]);
for (y = [-5.81, -1.59]) post(WEST_ROOF[0][0] + 0.39, y, z1 = 2.85);

// The entrance on the east side: a low roof over a closed room and an open porch
material(BARK) for (k = [0 : 7]) box([4, DOOR_ROOF[0][1], 2.72 + k * 0.075], [DOOR_ROOF[1][0] - k * 0.19, DOOR_ROOF[1][1], 2.82 + k * 0.075]);
material(POST) {
  box([5.5, DOOR_ROOF[0][1] + 0.1, 2.58], [5.62, DOOR_ROOF[1][1] - 0.1, 2.74]);
  for (y = [-7.1, -5.2, -3.4, -1.95]) box([4.1, y - 0.06, 2.62], [5.6, y + 0.06, 2.76]);
}
material(MUD) box([4, -7.1, -0.5], [5.55, -5.25, 2.75]);
post(5.5, -7.1, z1 = 2.7);
post(5.5, -5.22, z1 = 2.7);
// The doorway, with its dark frame and a sliding door pushed back
material("shadow") box([4, -4.22, 0.12], [4.23, -2.48, 1.95]);
material(POST) {
  for (y = [-4.3, -2.4]) box([4, y - 0.09, 0], [4.3, y + 0.09, 2.75]);
  box([4, -4.3, 1.95], [4.29, -2.4, 2.08]);
  box([4.2, -4.2, 0.1], [4.27, -3.85, 1.95]);
}
// A ramp up to the door, with a rail on its left
material("buff-gravel") translate([0, -2.45, 0]) rotate([90, 0, 0]) linear_extrude(1.85) polygon([[4.1, -0.4], [4.1, 0.14], [5.2, 0.14], [7, -0.05], [7, -0.4]]);
material("timber") {
  for (x = [4.55, 5.9]) box([x - 0.05, -4.3, -0.3], [x + 0.05, -4.2, 1.05]);
  for (z = [0.5, 0.97]) box([4.5, -4.29, z], [5.95, -4.21, z + 0.08]);
}
