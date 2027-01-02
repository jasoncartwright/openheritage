// The shelter that shows carved stones from the abbey. Lengths are in metres, and zero is the ground at the point in the
// building file. x runs east along the open part, and y to the north, along the closed wing.
//
// The outline and the roofs are from the laser survey. The posts, the gables and the window are from photographs of the south
// side, and the north side is a guess.

use <openheritage-1.scad>

WALL = "grey-sandstone";
POST = "grey-sandstone";
ROOF = "dark-slate";

OPEN = [[0.7, 0], [17, 6.3]];      // the open part, as its two corners
WING = [[17, 0], [24, 20.2]];      // the closed wing
EAVES = 2.35;
RIDGE = 5.2;

// Two slopes of slate along x, on a middle line. `meets` is where it runs into another roof, in two valleys.
module slates(long, half, eaves, ridge, over = 0.35, meets = undef) {
  drop = (ridge - eaves) / half * over;
  material(ROOF) intersection() {
    rotate([90, 0, 90]) linear_extrude(long) polygon([[-half - over, eaves - drop - 0.05], [0, ridge - 0.15], [half + over, eaves - drop - 0.05],
    [half + over, eaves - drop + 0.1], [0, ridge], [-half - over, eaves - drop + 0.1]]);
    if (is_undef(meets)) translate([-1, -9, 0]) cube([long + 2, 18, 9]);
    else linear_extrude(9) polygon([[-1, -9], [meets, -9], [meets, -half], [meets + half + 0.3, 0], [meets, half], [meets, 9], [-1, 9]]);
  }
}
module end(half, thick) material(WALL) slab(thick) polygon([[-half, -0.8], [half, -0.8], [half, EAVES - 0.05], [0, RIDGE - 0.15], [-half, EAVES - 0.05]]);

// ---- The open part ----
MID = OPEN[1][1] / 2;
translate([OPEN[0][0] - 0.2, MID, 0]) slates(20, MID, EAVES, RIDGE, meets = 16.5);           // it meets the roof of the wing in two valleys
translate([OPEN[0][0], MID, 0]) rotate(-90) end(MID, 0.35);                                 // its west gable
material(WALL) for (y = [0, OPEN[1][1] - 0.35]) translate([OPEN[0][0], y, -0.8]) cube([4, 0.35, EAVES + 0.7]);
material(WALL) translate([4.35, 0, -0.8]) cube([0.35, OPEN[1][1], EAVES + 0.7]);
for (x = [7.7, 10.8, 13.9], y = [0, OPEN[1][1] - 0.35]) material(POST) translate([x, y, -0.5]) cube([0.35, 0.35, EAVES + 0.4]);
material("dark-timber") for (y = [0.02, OPEN[1][1] - 0.33]) translate([4.5, y, EAVES - 0.3]) cube([12.6, 0.3, 0.28]);
material("paving") translate([4.5, 0, -0.5]) cube([12.6, OPEN[1][1], 0.56]);
for (i = [0 : 6]) material("weathered-sandstone") translate([5.8 + i * 1.65, 2.9 + 0.5 * sin(i * 200), 0]) rough_stone([0.8, 0.6, 0.45 + 0.1 * (i % 3)], 300 + i);  // carved stones

// ---- The wing, and the small gable that looks east ----
W = (WING[1][0] - WING[0][0]) / 2;
translate([WING[0][0] + W, WING[0][1], 0]) {
  openings() {
    end(W, WING[1][1] - WING[0][1]);
    translate([0, 0, 2.15]) opening("round", 1.5, 0.75, depth = 0.2, fill = "window-glass", ring = POST, ring_width = 0.15);
    for (y = [2.5, 4.5, 14.5, 17]) translate([W, y, 1]) rotate(90) opening("flat", 1.1, 0.95, depth = 0.15, fill = "casement-window", sides = WALL);
  }
  translate([0, -0.15, 0]) rotate(90) slates(WING[1][1] - WING[0][1] + 0.3, W, EAVES, RIDGE);
}
translate([24.1, 10, 0]) rotate(90) {
  openings() {
    end(1.9, 3);
    translate([0, 0, 0]) opening("flat", 1.6, 2.1, depth = 0.25, fill = "black-boards", sides = WALL);
  }
  translate([0, -0.15, 0]) rotate(90) slates(3.5, 1.9, EAVES, RIDGE - 0.03, 0.25);
}
material(WALL) translate([24.3, 0.5, -0.6]) { cube([1.2, 0.35, 2]); translate([0.85, 0, 0]) cube([0.35, 6.5, 2]); }  // a low wall round a yard
