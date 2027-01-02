// The farmhouse and barn beside the cloister. Lengths are in metres, and zero is the ground at the point in the building file.
// x runs from the house east towards the abbey, and y to the north.
//
// The outlines and the roofs are from the laser survey. Windows, doors and steps are from one photograph, from the north-east,
// so the other sides are mostly bare.

use <openheritage-1.scad>

BRICK = "old-red-brick";
STONE = "pink-stone";
SLATE = "dark-slate";
TILE = "red-brown-clay-tile";
DOOR = "blue-green-paint";

// A gabled block along x, as its two corners, with the heights of its eaves and its ridge. What follows is cut into its walls.
module block(from, to, eaves, ridge, walls, roof, over = 0.12) {
  half = (to[1] - from[1]) / 2;
  long = to[0] - from[0];
  drop = (ridge - eaves) / half * (over + 0.1);
  translate([from[0], from[1] + half, 0]) {
    material(walls) rotate([90, 0, 90]) linear_extrude(long) polygon([[-half, -0.9], [half, -0.9], [half, eaves - 0.1], [0, ridge - 0.12], [-half, eaves - 0.1]]);
    material(roof) translate([-over, 0, 0]) rotate([90, 0, 90]) linear_extrude(long + 2 * over) polygon([[-half - over - 0.1, eaves - drop - 0.12], [0, ridge - 0.14],
      [half + over + 0.1, eaves - drop - 0.12], [half + over + 0.1, eaves - drop + 0.03], [0, ridge + 0.03], [-half - over - 0.1, eaves - drop + 0.03]]);
  }
}
// The same along y
module block_y(from, to, eaves, ridge, walls, roof) translate([from[0], to[1], 0]) rotate(-90) block([0, 0], [to[1] - from[1], to[0] - from[0]], eaves, ridge, walls, roof);

// A window in a wall that faces north or east. They stand just proud of the wall.
module north(x, y, z, w, h, fill = "casement-window") translate([x, y, z]) rotate(180) pane(w, h, fill);
module east(x, y, z, w, h, fill = "casement-window") translate([x, y, z]) rotate(90) pane(w, h, fill);
module pane(w, h, fill) material(fill) translate([-w / 2, -0.04, 0]) cube([w, 0.1, h]);

// ---- The house: two gabled blocks side by side, and a wing to the north ----
block([6, 1.4], [20.9, 5.9], 7.4, 10.4, BRICK, SLATE);
block([6, 5.6], [20.9, 10.4], 7.4, 10.4, BRICK, SLATE);
block_y([13.2, 9], [20, 18], 6.9, 9.6, BRICK, SLATE);
for (c = [[6.5, 3.9, 9, 12.7], [20.5, 3.1, -0.9, 11.9], [6.5, 8, 9, 12], [16.6, 17.5, 8.5, 11.4]]) {
  material(BRICK) translate([c[0] - 0.5, c[1] - 0.6, c[2]]) cube([1, 1.2, c[3] - c[2]]);
  for (s = [-0.3, 0.3]) material("clay-pot") translate([c[0], c[1] + s, c[3]]) cylinder(r1 = 0.15, r2 = 0.12, h = 0.6, $fn = 10);
}
east(20.9, 2, 7.1, 0.5, 0.9);
east(20.9, 4.9, 7.2, 0.6, 0.9);
east(20.9, 7.8, 6.7, 1.1, 1.3);
east(20.9, 10, 5, 0.7, 1);
east(20, 13.3, 5.3, 1.7, 1.2);
east(20, 13.3, 2.6, 1.7, 1.6);
north(15, 18, 0.6, 0.9, 1.7);
north(18.2, 18, 0.6, 0.9, 1.7);
// The low buildings on its west side, which no photograph shows
material(STONE) {
  translate([-0.9, 2.8, -0.8]) cube([7, 7.9, 3.3]);
  translate([-3, -3, -0.9]) cube([9.7, 6, 3.6]);
}
material(SLATE) translate([-1, 2.9, 0]) rotate([90, 0, 0]) translate([0, 0, -7.9]) linear_extrude(7.9) polygon([[-0.2, 2.4], [7.1, 4.5], [7.1, 4.7], [-0.2, 2.6]]);
material("lead") translate([-3.1, -3.1, 2.7]) cube([9.9, 6, 0.12]);

// ---- The row of outbuildings between the house and the barn ----
block([20.5, 5.9], [33.5, 11], 4, 5.7, STONE, SLATE);
for (x = [22.2, 25, 28, 31.5]) north(x, 11, 2.9, 0.9, 0.95);
north(27.9, 11, 0.7, 0.9, 1.2);
north(25, 11, 0.1, 0.9, 1.9, DOOR);
north(31.6, 11, 0.1, 1.8, 2.5, DOOR);
block([20, 13.8], [27.9, 17.1], 2.35, 3.5, STONE, SLATE);
north(23.5, 17.1, 0.8, 0.8, 1.1);
east(27.9, 15, 0.8, 0.6, 0.9);

// ---- The barn, with steps outside to its upper floor ----
block_y([33.3, 3.6], [39.4, 11.7], 5.4, 8.2, STONE, TILE);
east(39.4, 8, 0.1, 1, 2.5, DOOR);
east(39.4, 6.4, 1.3, 0.5, 0.7);
north(35, 11.7, 3, 0.9, 2.3, "black-boards");
for (i = [0 : 10]) material(STONE) translate([34.6, 11.6, -0.5]) cube([4.4 - i * 0.34, 1.1, 0.95 + i * 0.25]);
for (i = [-1, 0, 1], j = [0 : 1]) north(36.35 + i * 0.35 + j * 0.17, 11.7, 6.1 + j * 0.35, 0.13, 0.25, "shadow");      // the holes for doves
