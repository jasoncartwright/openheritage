use <openheritage-1.scad>

// 107-109 Highcross Street: a house and shop facing the street, two wings behind it, and a long low outbuilding along the
// churchyard. x runs along the street towards the church, y runs back from the street, and zero is the pavement.
// Walls, ridges and eaves are from the laser survey. The front is from Commons 159582268, the rest from 39898984 and 136094695.

WIDE = 7.9;
WALLS = "brick";

// A roof over a block whose ridge runs along y. `p` is its end: [x, height] of the eaves, the ridge and the other eaves
module range(p, from, to, base = -0.8) {
  material(WALLS) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) polygon(concat([[p[2][0], base], [p[0][0], base]], p));
  over = [[-0.15, -0.05], [0, 0.02], [0.15, -0.05]];
  material("slate") translate([0, to + 0.08, 0]) rotate([90, 0, 0]) linear_extrude(to - from + 0.16)
    polygon(concat([for (i = [0 : 2]) p[i] + over[i]], [for (i = [2 : -1 : 0]) p[i] + over[i] + [0, 0.12]]));
}

// the house on the street, with its ridge along the front
translate([0, 0, 0]) openings() {
  material(WALLS) rotate([90, 0, 90]) linear_extrude(WIDE) polygon([[0.3, -0.8], [6.6, -0.8], [6.6, 5.6], [3.5, 7.35], [0.3, 5.5]]);
  stand([0, 0.3], [WIDE, 0.3]) for (x = [2.1, 5.9]) translate([x, 0, 3.35]) sash_window(1.5, 1.7, panes = [2, 1], sill = "buff-sandstone");
}
material("slate") rotate([90, 0, 90]) linear_extrude(WIDE) polygon([[0.1, 5.38], [3.5, 7.35], [6.7, 5.54], [6.7, 5.67], [3.5, 7.48], [0.1, 5.51]]);
material("black-iron") box([0, 0.02, 5.3], [WIDE, 0.16, 5.42]);
translate([6.6, 3.5, 6.6]) chimney([0.6, 1.0], 1.9);

// the red shopfront
material("maroon-paint") { box([0.1, 0.05, 0], [WIDE - 0.1, 0.35, 0.65]); box([0.1, 0, 2.5], [WIDE - 0.1, 0.35, 3.0]); for (x = [0.1, 3.2, 4.4, 7.5]) box([x, 0.02, 0], [x + 0.3, 0.35, 2.6]); }
material("window-glass") for (x = [[0.4, 3.2], [4.7, 7.5]]) box([x[0], 0.2, 0.65], [x[1], 0.33, 2.5]);
material("white-paint") for (x = [1.3, 2.25, 5.6, 6.55]) box([x, 0.14, 0.65], [x + 0.06, 0.24, 2.5]);
material("dark-timber") box([3.5, 0.24, 0], [4.4, 0.34, 2.5]);

// two wings behind, side by side
range([[0, 5.6], [1.2, 7.0], [3.1, 5.3]], 4.5, 10.5);
range([[3.1, 5.3], [5.2, 7.0], [WIDE, 4.9]], 4.5, 11.0);

// the outbuilding, lower towards the house
range([[2.9, 2.9], [5.4, 3.85], [8.1, 2.6]], 10.9, 17.0);
range([[3.0, 3.1], [5.6, 5.0], [8.6, 3.2]], 16.9, 28.6);
// a climber on its wall to the churchyard
translate([8.6, 24.5, 0]) material("climbing-leaves") { scale([0.3, 0.9, 1]) cylinder(r = 1, h = 3, $fn = 9); translate([-0.3, 0, 3.1]) scale([0.9, 1.4, 0.45]) sphere(r = 1, $fn = 9); }
