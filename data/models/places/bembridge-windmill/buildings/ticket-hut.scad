// The ticket hut. Lengths are in metres, x runs along the ridge towards the track, and minus y faces the windmill.
// The laser survey of 2021 measured both slopes of the roof and where its edges are. The photographs show the rest.

use <openheritage-1.scad>

BOARDS = "black-boards";
ROOF = "mossy-clay-tile";
FROM = [-2.8, -3];     // outer corners of the walls
TO = [2.75, 2];
RIDGE = 3.35;
FRONT = 0.322;         // how steep the roof is at the front, and at the back
BACK = 0.524;
EDGE = [-3.3, 2.24];   // eaves at the front and the back
OVER = 0.16;           // how far the roof passes the end walls
ROW = 0.17;            // height of one board

function roof(y) = RIDGE - (y < 0 ? -y * FRONT : y * BACK);

// the space below the roof, `less` lower than its top
module under(less) translate([0, 0, 0]) rotate([90, 0, 90]) translate([0, 0, -4]) linear_extrude(8)
  polygon([[-4, -1], [4, -1], [4, roof(4) - less], [0, RIDGE - less], [-4, roof(-4) - less]]);

// overlapping boards all round, each row a little wider at its foot
module boarded() material(BOARDS) difference() {
  intersection() {
    for (i = [-3 : 19]) hull() {
      translate([FROM[0] - 0.03, FROM[1] - 0.03, i * ROW]) cube([TO[0] - FROM[0] + 0.06, TO[1] - FROM[1] + 0.06, 0.02]);
      translate([FROM[0], FROM[1], (i + 1) * ROW]) cube([TO[0] - FROM[0], TO[1] - FROM[1], 0.01]);
    }
    under(0.08);
  }
  // the door stands back under the roof at the front
  translate([-2.45, -4, 0.05]) cube([1.5, 1.9, 2.1]);
  // the hatch beside it, and the one at the end nearest the track
  translate([-0.2, -4, 0.95]) cube([1.9, 1.6, 1]);
  translate([2.5, -1.95, 1]) cube([1, 0.8, 0.95]);
}

module slope(y, pitch) material(ROOF) hull() for (x = [FROM[0] - OVER, TO[0] + OVER]) {
  translate([x - 0.01, 0, RIDGE - 0.07]) rotate([90, 0, 90]) linear_extrude(0.02) polygon([[0, 0], [0, 0.07], [y, 0.07 - abs(y) * pitch], [y, -abs(y) * pitch]]);
}

module picture(size, paper) {
  material("dark-timber") translate([0, -0.02, 0]) cube([size[0], 0.05, size[1]]);
  material(paper) translate([0.04, -0.03, 0.04]) cube([size[0] - 0.08, 0.04, size[1] - 0.08]);
}

boarded();
slope(EDGE[0], FRONT);
slope(EDGE[1], BACK);
material(BOARDS) for (x = [FROM[0] - OVER - 0.02, TO[0] + OVER - 0.01], y = EDGE)
  bar([x + 0.015, 0, RIDGE - 0.1], [x + 0.015, y, RIDGE - 0.1 - abs(y) * (y < 0 ? FRONT : BACK)], 0.1);

// the front: a door and a large notice in the shade, and the hatch where tickets are sold
material("black-boards") translate([-2.4, -2.12, 0.05]) cube([1.4, 0.05, 2.1]);
translate([-1.45, -2.2, 0.75]) picture([0.48, 1.2], "white-paint");
translate([-0.9, -3.06, 1.05]) picture([0.5, 0.75], "white-paint");
material("shadow") translate([-0.2, -2.45, 0.95]) cube([1.9, 0.05, 1]);
material("dark-timber") {
  for (x = [-0.25, 0.7, 1.67]) translate([x, -3.06, 0.9]) cube([0.07, 0.1, 1.1]);
  translate([-0.35, -3.3, 0.88]) cube([2.2, 0.4, 0.05]);
}

// the end nearest the track: a green window, a notice and a board leaning on the wall
material("dark-green-paint") translate([2.72, -2.02, 0.95]) difference() {
  cube([0.1, 0.94, 1.07]);
  translate([-1, 0.07, 0.07]) cube([3, 0.8, 0.93]);
}
material("window-glass") translate([2.62, -1.95, 1]) cube([0.04, 0.8, 0.95]);
translate([2.77, -0.35, 1]) rotate(90) picture([0.75, 0.95], "white-paint");
material(BOARDS) hull() {
  translate([3.25, -2.1, 0]) cube([0.05, 1.1, 0.02]);
  translate([2.8, -2.1, 0.85]) cube([0.05, 1.1, 0.02]);
}

// a board about the mill on the side by the track, and three small windows at the far end
translate([2.15, 2.01, 1]) rotate(180) picture([1.15, 0.85], "white-paint");
for (y = [-2.3, -1.6, -0.9]) translate([FROM[0] - 0.02, y, 1.3]) {
  material("window-glass") translate([-0.02, 0, 0]) cube([0.05, 0.38, 0.38]);
  material("white-paint") for (x = [0, 0.17, 0.34]) translate([-0.03, x, 0]) cube([0.04, 0.04, 0.38]);
}
material("black-iron") translate([FROM[0] - 0.25, 0.1, 2.4]) cylinder(h = 1.45, r = 0.05, $fn = 10);
