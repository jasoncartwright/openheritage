// The Temple of Aeolus: a ring of eight columns under a dome, on a mound. Lengths are in metres, and zero is the middle of
// it, on the ground at 13.1 m above sea level. The laser missed the temple itself, and left a round gap as wide as its cornice,
// which agrees with OpenStreetMap. Every other size was scaled from two photographs, with that width as the measure.

use <openheritage-1.scad>

STONE = "bare-sarsen";
DOME_STONE = "carved-grey-stone";

CORNICE = 2.28;       // radius of its edge, from OpenStreetMap
LOWER = [2.5, 0.12];  // the two round steps: radius and top
UPPER = [2.1, 0.3];
RING = 1.77;          // radius of the circle that the columns stand on
COLUMN = 0.2;         // radius of a column at its foot
HEAD = 3.25;          // top of the columns
TOP = 3.96;           // top of the cornice
DOME = 1.66;          // radius of the dome
CROWN = 5.38;         // top of the dome
BEAM = [1.56, 1.97];  // the inside and outside of the ring over the columns
FIRST = -4;           // the turn of one column from the east, from a photograph taken on the path, which comes from the west

// The steps
material(DOME_STONE) {
  turned([[LOWER[0], -0.6], [LOWER[0], LOWER[1]]], 40);
  turned([[UPPER[0], 0], [UPPER[0], UPPER[1]]], 40);
}

// The columns, each on a square block let into the step, with a round foot and a square top
for (i = [0 : 7]) rotate(FIRST + i * 45) translate([RING, 0, 0]) material(STONE) {
  box([-0.3, -0.3, 0.05], [0.335, 0.3, UPPER[1] + 0.03]);
  turned([[0.29, UPPER[1]], [0.3, UPPER[1] + 0.06], [0.27, UPPER[1] + 0.11], [0.24, UPPER[1] + 0.13], [0.255, UPPER[1] + 0.17], [COLUMN, UPPER[1] + 0.21],
    [COLUMN, 1.3], [0.165, HEAD - 0.24], [0.195, HEAD - 0.23], [0.195, HEAD - 0.2], [0.165, HEAD - 0.19], [0.165, HEAD - 0.13], [0.23, HEAD - 0.06]], 16);
  box([-0.24, -0.24, HEAD - 0.07], [0.24, 0.24, HEAD + 0.01]);
}

// The ring over the columns, hollow underneath, and its cornice
material(STONE) difference() {
  turned([[BEAM[1], HEAD], [BEAM[1], HEAD + 0.13], [BEAM[1] + 0.025, HEAD + 0.13], [BEAM[1] + 0.025, HEAD + 0.24], [BEAM[1] + 0.06, HEAD + 0.25],
    [BEAM[1] + 0.06, HEAD + 0.29], [BEAM[1], HEAD + 0.3], [BEAM[1], HEAD + 0.45], [BEAM[1] + 0.08, HEAD + 0.5], [BEAM[1] + 0.1, HEAD + 0.55],
    [CORNICE - 0.06, HEAD + 0.58], [CORNICE - 0.05, HEAD + 0.63], [CORNICE, TOP - 0.04], [CORNICE, TOP]], 48);
  turned([[BEAM[0], HEAD - 0.1], [BEAM[0], HEAD + 0.28], [BEAM[0] - 0.12, HEAD + 0.3], [1.2, HEAD + 0.6], [0.5, HEAD + 0.68]], 32);
}

// The dome
material(DOME_STONE) {
  turned([[CORNICE - 0.02, TOP - 0.02], [DOME + 0.05, TOP + 0.06]], 48);
  translate([0, 0, TOP]) dome(DOME, CROWN - TOP, sides = 64, rings = 14);
}
