use <openheritage-1.scad>

// The Chinese Bridge: nine bays of white timber on eight pairs of posts. x runs along it, towards the east.
// Zero is the path on the banks, 18.5 m above the sea. The lake is 2 m lower.
// Its line, its curve, the rails and the places of the posts are from the laser survey of 2023. The rest is from photographs.
WATER = -2;
BAY = 2.4;
POSTS = [for (i = [-4.5 : 1 : 4.5]) i * BAY];         // where a rail has a post. The first and last stand on the banks
DECK = [0.61, 0.485, 0.35, 0.22, 0.1];                 // heights of the deck at the posts, from the middle outwards
SIDE = 0.78;                                           // from the middle to the rails
RAIL = 1;                                              // from the deck to the top of the rail
ENDS = [-12.2, 12.05];                                 // the last post of the rails
FACE = 10.62;                                          // the front of the brick abutments
WHITE = "fresh-white-paint";
TAR = "black-iron";

function deck(x) = let (i = min(3, max(0, floor((abs(x) - BAY / 2) / BAY))), t = (abs(x) - (i + 0.5) * BAY) / BAY)
  abs(x) < BAY / 2 ? DECK[0] + 0.015 * (1 - abs(x) / 1.2) : abs(x) > 10.8 ? DECK[4] : DECK[i] + (DECK[i + 1] - DECK[i]) * t;

// A timber between two points, `deep` upright and `thick` across the bridge
module plank(a, b, deep, thick) hull() for (p = [a, b]) translate(p) cube([0.01, thick, deep], center = true);
module both_sides() for (s = [-1, 1]) scale([1, s, 1]) translate([0, -SIDE, 0]) children();

// Boards laid across
material("silvered-timber") for (i = [-73 : 73]) let (x = i * 0.15) translate([x, 0, deck(x)]) box([-0.068, -SIDE + 0.03, -0.04], [0.068, SIDE - 0.03, 0]);

module curve(r, thick, wide, sides = 5) for (k = [0 : sides - 1]) hull() for (a = [k, k + 1] * 90 / sides)
  rotate([0, a, 0]) translate([-r, 0, 0]) cube([thick, wide, 0.012], center = true);

material(WHITE) both_sides() {
  for (i = [0 : 8]) let (a = POSTS[i], b = POSTS[i + 1]) {
    // The beam under the edge of the deck, the rail and the crossed timbers between
    plank([a, 0, deck(a) - 0.12], [b, 0, deck(b) - 0.12], 0.17, 0.07);
    plank([a, 0, deck(a) + RAIL - 0.03], [b, 0, deck(b) + RAIL - 0.03], 0.06, 0.1);
    plank([a + 0.05, -0.02, deck(a) + 0.08], [b - 0.05, -0.02, deck(b) + RAIL - 0.13], 0.1, 0.04);
    plank([a + 0.05, 0.02, deck(a) + RAIL - 0.13], [b - 0.05, 0.02, deck(b) + 0.08], 0.1, 0.04);
  }
  for (i = [0 : 9]) let (x = POSTS[i], tall = i == 0 || i == 4 || i == 5 || i == 9) translate([x, 0, deck(x)]) {
    box([-0.055, -0.055, -0.1], [0.055, 0.055, RAIL + (tall ? 0.05 : -0.02)]);
    // Little caps on the posts in the middle and at the ends
    if (tall) { box([-0.095, -0.095, RAIL + 0.05], [0.095, 0.095, RAIL + 0.09]); box([-0.06, -0.06, RAIL + 0.08], [0.06, 0.06, RAIL + 0.12]); }
    // A brace outside each post curves out to the end of a block
    for (k = [0 : 4]) let (at = function(t) [0, -0.05 - 0.3 * pow(t, 2.2), 0.6 - 0.66 * t]) hull() for (p = [at(k / 5), at((k + 1) / 5)]) translate(p) cube([0.09, 0.07, 0.01], center = true);
    box([-0.12, -0.42, -0.17], [0.12, 0.12, -0.06]);
  }
  for (e = [0, 1]) let (x = POSTS[e * 9], s = e * 2 - 1) {
    // The rails go on for one more post
    plank([x, 0, deck(x) + RAIL - 0.05], [ENDS[e], 0, RAIL], 0.06, 0.1);
    translate([ENDS[e], 0, 0]) { box([-0.06, -0.06, -0.5], [0.06, 0.06, RAIL + 0.01]); box([-0.085, -0.085, RAIL], [0.085, 0.085, RAIL + 0.045]); }
    // A curved brace from the wall
    translate([s * (FACE - 0.55), -0.02, deck(x) - 0.72]) scale([-s, 1, 1]) curve(0.55, 0.09, 0.08);
  }
  // The posts in the water, with curved braces along the bridge
  for (i = [1 : 8]) let (x = POSTS[i], top = deck(x) - 0.16) {
    box([x - 0.085, -0.13, WATER + 0.22], [x + 0.085, 0.04, top]);
    for (s = [-1, 1]) translate([x + s * 0.63, -0.03, top - 0.58]) scale([s, 1, 1]) curve(0.57, 0.09, 0.08);
  }
}
// The lower ends are tarred
material(TAR) both_sides() for (i = [1 : 8]) box([POSTS[i] - 0.09, -0.135, WATER - 1.6], [POSTS[i] + 0.09, 0.045, WATER + 0.25]);
// Timbers cross between each pair of posts and go on into the water
for (i = [1 : 8], s = [-1, 1]) let (x = POSTS[i] + s * 0.045, top = [x, s * 0.72, deck(POSTS[i]) - 0.28], cross = [x, 0, WATER + 0.5], far = (cross - top) / norm(cross - top)) {
  wet = cross + far * 0.33;
  material(WHITE) brace(top, wet, 0.08);
  material(TAR) brace(wet, cross + far * 2.2, 0.085);
}
module brace(a, b, size) hull() for (p = [a, b]) translate(p) cube([size, size, 0.02], center = true);

// Abutments: old brick with worn white on it under the deck, and brick that runs back into the bank on both sides
for (s = [-1, 1]) scale([s, 1, 1]) {
  material("limewashed-brick") box([FACE - 0.03, -0.95, WATER - 1.5], [FACE + 0.4, 0.95, -0.12]);
  material("worn-brick") hull() for (y = [-1, 1]) { box([FACE, y * 1.35 - 0.1, WATER - 1.5], [FACE + 0.3, y * 1.35 + 0.1, -0.17]); box([14, y * 2.5 - 0.1, WATER - 1.5], [14.1, y * 2.5 + 0.1, -0.7]); }
}
// A path of points [x, z] on the bank, which ends just under the ground, and the turf that slopes down beside it
module ramp(points, half, deep = 0.15) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) let (w = p[2] == undef ? half : p[2])
  translate([p[0], 0, p[1]]) box([-0.005, -w, -deep], [0.005, w, 0]);
// The turf comes out as far as the third number of each point
module shoulder(points, half, drop) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) translate([p[0], 0, p[1]]) {
  box([-0.005, -half, -0.1], [0.005, half, -0.05]);
  box([-0.005, -half - p[2], -drop - 0.5], [0.005, half + p[2], -drop]);
}
WEST = [[-10.98, 0.08], [-13, 0.1], [-14.2, 0.1, 0.8], [-15.2, 0.05, 0.7]];
EAST = [[10.98, 0.08], [13, 0.04], [14, 0, 0.8], [15.2, -0.03, 0.7]];
material("gravel") { ramp(WEST, 0.85); ramp(EAST, 0.85); }
material("rough-turf") {
  shoulder([[-11, 0.08, 0.4], [-12.9, 0.1, 0.9], [-14, 0.1, 1.5]], 0.9, 0.3);
  shoulder([[11, 0.08, 0.4], [12.9, 0.04, 0.9], [14.3, 0, 1.5]], 0.9, 0.3);
}
