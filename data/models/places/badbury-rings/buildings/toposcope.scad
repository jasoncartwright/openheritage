// A tapering pillar of three courses of rough stone on a concrete slab, with a round plate of engraved metal let into its top.
// Widths and courses were fitted to five photographs at once (commons-139794549, 157989089, 124893423, 174338904 and 13919323),
// and then scaled to the one laser return, 0.95 m above the grass. x is north-east and y north-west, as the corners point to
// north, south, east and west. The lines on the plate were traced from commons-114929539, flattened by its eight screws.
use <openheritage-1.scad>

SLAB = [1.05, 0.063];                            // how wide, and how high it stands
COURSES = [[0.063, 0.862], [0.345, 0.789], [0.667, 0.706], [0.95, 0.649]];  // heights of the joints, and how wide it is there
JOINT = 0.012;                                   // the gaps between the courses are set back
PLATE = 0.25;  SUNK = 0.006;                     // radius of the plate, and how far it lies below the stone
TOP = COURSES[3][0];
FACE = TOP - SUNK;
ROUGH = 0.028;                                    // how far the tooled faces stand out

// One block: a slab of stone whose outer face is broken up by slanting tool marks, with a narrow smooth margin all round.
// It is drawn on the side that faces minus y, from `from` to `to` along it, as shares of its width.
module face(low, high, from, to, seed) {
  across = round(28 * (to - from));
  up = 10;
  function spot(i, j) = let (
    z = low[0] + JOINT / 2 + (high[0] - low[0] - JOINT) * j / up,
    wide = low[1] + (high[1] - low[1]) * j / up,
    x = -wide / 2 + wide * (from + (to - from) * i / across) + (i == 0 && from > 0 ? 0.004 : i == across && to < 1 ? -0.004 : 0),
    edge = i == 0 || i == across || j == 0 || j == up,
    // slanting ridges that wander, widen and fade. Loose bumps would flicker on the side that the sun only grazes
    wander = 90 * sin(360 * x / 0.31 + 97 * seed) + 70 * sin(360 * z / 0.19 + 61 * seed + 200 * x),
    out = edge ? 0 : ROUGH * (0.5 + 0.35 * sin(360 * (x + 0.8 * z) / 0.1 + wander) + 0.15 * sin(360 * (x - 0.5 * z) / 0.17 + 43 * seed))
  ) [x, -wide / 2 - out, z];
  function at(i, j) = j * (across + 1) + i;
  middle = (across + 1) * (up + 1);
  rim = concat([for (i = [0 : across]) at(i, 0)], [for (j = [1 : up]) at(across, j)], [for (i = [across - 1 : -1 : 0]) at(i, up)], [for (j = [up - 1 : -1 : 1]) at(0, j)]);
  polyhedron(
    concat([for (j = [0 : up]) for (i = [0 : across]) spot(i, j)], [[0, -0.02, (low[0] + high[0]) / 2]]),
    concat(
      [for (j = [0 : up - 1]) for (i = [0 : across - 1]) each [[at(i, j), at(i, j + 1), at(i + 1, j)], [at(i + 1, j), at(i, j + 1), at(i + 1, j + 1)]]],
      [for (k = [0 : len(rim) - 1]) [rim[k], rim[(k + 1) % len(rim)], middle]]));
}

module core(from, to, narrower) hull() for (k = [from, to])
  translate([0, 0, k[0]]) linear_extrude(0.001) square(k[1] - 2 * narrower, center = true);

material("concrete") box([-SLAB[0] / 2, -SLAB[0] / 2, -0.5], [SLAB[0] / 2, SLAB[0] / 2, SLAB[1]]);
material("brown-concrete") core(COURSES[0], [TOP - 0.02, COURSES[3][1]], 0.012);

// The bottom course has two stones to the south-east and north-west, and the middle one to the other two sides.
material("carved-grey-stone") difference() {
  for (c = [0 : 2], side = [0 : 3]) rotate(90 * side) {
    halves = c == 0 && side % 2 == 0 || c == 1 && side % 2 == 1;
    for (part = halves ? [[0, 0.5], [0.5, 1]] : [[0, 1]])
      face(COURSES[c], COURSES[c + 1], part[0], part[1], 1 + side + 4 * c + 20 * part[0]);
  }
  translate([0, 0, FACE - 0.03]) cylinder(r = PLATE + 0.006, h = 0.1, $fn = 64);
}
// the worn top, with the hollow for the plate
material("pale-granite") difference() {
  core([TOP - 0.03, COURSES[3][1] + 0.005], [TOP + 0.001, COURSES[3][1] - 0.006], 0);
  translate([0, 0, FACE - 0.05]) cylinder(r = PLATE + 0.006, h = 0.1, $fn = 64);
}

// The plate. Turns are clockwise from the screw nearest west-south-west, as in the flattened photograph.
module toward(turn) rotate(160 - turn) children();
module ring(radius, wide, from = 0, to = 360) linear_extrude(0.0012) difference() {
  polygon([for (a = [from : 6 : to]) (radius + wide / 2) * [cos(a), sin(a)], if (to - from < 360) for (a = [to : -6 : from]) (radius - wide / 2) * [cos(a), sin(a)]]);
  if (to - from >= 360) circle(radius - wide / 2, $fn = 60);
}
// A line of writing, as slanting strokes: [turn, where it begins, where it ends], as shares of the plate
WRITING = [
  [14, 0.34, 0.66], [35, 0.38, 0.72], [60, 0.3, 0.6], [67, 0.24, 0.68], [81, 0.3, 0.66], [88, 0.34, 0.6], [94, 0.3, 0.64], [110, 0.47, 0.64],
  [122, 0.46, 0.64], [131, 0.46, 0.66], [140, 0.44, 0.62], [152, 0.32, 0.66], [161, 0.38, 0.62], [177, 0.28, 0.64], [191, 0.38, 0.6],
  [211, 0.42, 0.64], [236, 0.28, 0.6], [242, 0.34, 0.64], [248, 0.36, 0.63], [255, 0.34, 0.64], [261, 0.32, 0.64], [276, 0.34, 0.6],
  [284, 0.36, 0.64], [297, 0.42, 0.6], [318, 0.34, 0.66], [324, 0.44, 0.64], [342, 0.34, 0.66], [350, 0.42, 0.64], [359, 0.48, 0.64]];
// Lines drawn outwards from the small pictures of aeroplanes and the like
LINES = [[24, 0.46, 0.66], [66, 0.28, 0.6], [111, 0.28, 0.66], [207, 0.42, 0.66]];

translate([0, 0, FACE]) {
  material("polished-metal") translate([0, 0, -0.02]) cylinder(r = PLATE, h = 0.02, $fn = 64);
  material("white-paint") {
    for (r = [0.975, 0.87, 0.678, 0.662]) ring(r * PLATE, 0.0012);
    // the plan of the fort in the middle: its banks, broken by the entrances, and the trees
    for (r = [0.155, 0.142, 0.105, 0.09, 0.06], k = [0 : 2]) ring(r * PLATE, 0.001, 120 * k + 200 * r, 120 * k + 200 * r + 96);
    for (k = [0 : 4]) rotate(72 * k + 18) linear_extrude(0.0012) polygon([[0.003, 0], [0.011, -0.0045], [0.0125, 0], [0.011, 0.0045]]);
    for (w = WRITING) toward(w[0]) for (k = [0 : floor((w[2] - w[1]) * PLATE / 0.0042)])
      if (k % 9 != 5) translate([w[1] * PLATE + 0.0042 * k, 0, 0]) linear_extrude(0.0012)
        polygon([[0, -0.002], [0.0012, -0.002], [0.0028, 0.002 + 0.0016 * (k * 7 % 3 == 0 ? 1 : 0)], [0.0016, 0.002 + 0.0016 * (k * 7 % 3 == 0 ? 1 : 0)]]);
    for (l = LINES) toward(l[0]) translate([l[1] * PLATE, -0.0005, 0]) linear_extrude(0.0012) square([(l[2] - l[1]) * PLATE, 0.001]);
  }
  // eight countersunk screws
  for (k = [0 : 7]) toward(45 * k) translate([0.92 * PLATE, 0, 0]) {
    material("aluminium") cylinder(r = 0.0075, h = 0.001, $fn = 12);
    material("dark-bronze") cylinder(r = 0.0058, h = 0.0018, $fn = 12);
  }
}
