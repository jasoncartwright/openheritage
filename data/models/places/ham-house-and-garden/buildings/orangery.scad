// The orangery of Ham House. Lengths are in metres, and zero is the grass behind it, at its middle.
// x runs along it from west to east, and the long front of doors faces minus y, into the kitchen garden.
// The plan, roof and chimneys are from the laser points. The doors, windows, cornice and quoins follow the words of its
// entry in the National Heritage List, because no photograph of ours shows it. Their sizes are a guess.

use <openheritage-1.scad>

HALF = 21.2;                  // half its length
FRONT = -3.2;  BACK = 2.95;
LOW = -0.85;                  // the gravel in front
EAVES = 3.8;  RIDGE = 6.75;
WING = [1.9, 7.3];  OUT = 6.3;  WING_RIDGE = 5.9;     // the wing behind
BRICK = "old-red-brick";  TILE = "weathered-clay-tile";

BAYS = [for (i = [0 : 10]) -17.5 + i * 3.5];
module light(high) mullioned_window(1.35, high, lights = 2, transoms = [high * 0.6], stone = "white-paint", glass = "leaded-panes", bar = 0.09, depth = 0.1, lintel = "brick-lintel");

openings() {
  union() {
    translate([0, 0, 0]) house([-HALF, FRONT], [HALF, BACK], EAVES, RIDGE, walls = BRICK, roof = TILE, hip = 3.1, overhang = 0.4, base = LOW - 0.5);
    house([WING[0], 0], [WING[1], OUT], EAVES, WING_RIDGE, walls = BRICK, roof = TILE, along = "y", hip = 1.6, overhang = 0.4);
  }
  // six double doors with windows between them
  for (i = [0 : 10]) stand([-HALF, FRONT], [HALF, FRONT]) translate([BAYS[i] + HALF, 0, 0])
    if (i % 2 == 0) translate([0, 0, LOW + 0.05]) casement_window(1.75, 3.5, lights = 2, panes = [2, 4], lintel = "brick-lintel"); else translate([0, 0, LOW + 1.25]) light(2.3);
  stand([HALF, BACK], [-HALF, BACK]) for (x = [3, 7, 11, 27, 32, 37]) translate([x, 0, 1.1]) light(1.8);
  stand([WING[1], OUT], [WING[0], OUT]) for (x = [1.4, 4]) translate([x, 0, 1.1]) light(1.8);
}
cornice([[-HALF, FRONT], [HALF, FRONT], [HALF, BACK], [WING[1], BACK], [WING[1], OUT], [WING[0], OUT], [WING[0], BACK], [-HALF, BACK]], EAVES - 0.02, out = 0.3, high = 0.34, stone = "warm-cream-paint", closed = true);
for (c = [[WING[0], OUT, 270], [WING[1], OUT, 180]]) translate([c[0], c[1], 0]) rotate(c[2]) corner_stones(EAVES - 0.4, stone = "warm-cream-paint");
for (c = [[5, 0, 3.4], [-16.2, 0, 2.6]]) translate([c[0], c[1], 5.8]) chimney_stack([1.3, 0.8], c[2] - 0.3, stone = BRICK);
