// The forecourt of Ham House. Lengths are in metres, and zero is the grass beside the River God.
// The axes are those of the house: x runs east along it, and y north towards the river.
// Walls, hedges and drums are where the laser points of 2018 to 2023 have them. Busts are from photographs.

use <openheritage-1.scad>

EAST = 22.2;  WEST = -23.25;      // the side walls
NORTH = 13.3;                     // where they end
BEND = -16;                       // where they begin to curve towards the house
TALL = [3.35, 3.0];               // their heights, east and west
WALL = "worn-brick";
COPING = "weathered-stone";
PITCH = 2.62;                     // from drum to drum
DRUMS = 10;  FIRST = -14.2;

// each wall follows a quarter circle to the corner of the house
function bend(s, x) = [for (a = [0 : 15 : 90]) [x - s * 5.6 * (1 - cos(a)), BEND - 11.2 * sin(a)]];
module wall(s, x, high) {
  path = concat([[x, NORTH]], bend(s, x));
  for (i = [0 : len(path) - 2]) material(WALL) hull() for (p = [path[i], path[i + 1]]) translate([p[0], p[1], -0.7]) cylinder(r = 0.24, h = high + 0.7, $fn = 8);
  material(COPING) for (i = [0 : len(path) - 2]) hull() for (p = [path[i], path[i + 1]]) translate([p[0], p[1], high]) cylinder(r = 0.32, h = 0.13, $fn = 8);
  // a pier at the end, under a ball
  material(WALL) box([x - 0.45, NORTH - 0.45, -0.6], [x + 0.45, NORTH + 0.45, high + 0.35]);
  material(COPING) { box([x - 0.55, NORTH - 0.55, high + 0.35], [x + 0.55, NORTH + 0.55, high + 0.5]); translate([x, NORTH, high + 0.45]) turned([[0.3, 0], [0.12, 0.12], [0.3, 0.3], [0.33, 0.45], [0.22, 0.65], [0, 0.72]], sides = 12); }
}

module bust() {
  material("warm-cream-paint") slab(0.02, 0.07) difference() { scale([0.5, 0.68]) circle(r = 1, $fn = 20); scale([0.36, 0.53]) circle(r = 1, $fn = 20); }
  material("cream-render") slab(0.01, 0.012) scale([0.4, 0.57]) circle(r = 1, $fn = 20);
  material("weathered-lead") translate([0, -0.12, -0.45]) {
    cylinder(r1 = 0.07, r2 = 0.09, h = 0.14, $fn = 8);
    translate([0, 0, 0.12]) scale([1, 0.6, 1]) cylinder(r1 = 0.12, r2 = 0.27, h = 0.28, $fn = 10);
    translate([0, 0, 0.4]) scale([1, 0.6, 1]) cylinder(r1 = 0.27, r2 = 0.08, h = 0.12, $fn = 10);
    translate([0, -0.03, 0.68]) scale([0.13, 0.15, 0.19]) sphere(r = 1, $fn = 10);
  }
}

part("walls") { wall(1, EAST, TALL[0]); wall(-1, WEST, TALL[1]); }

part("busts") for (i = [0 : DRUMS]) {
  y = FIRST + (i - 0.5) * PITCH;
  translate([0, 0, 2.15]) { stand([EAST - 0.24, NORTH], [EAST - 0.24, BEND]) translate([NORTH - y, 0, 0]) bust(); stand([WEST + 0.24, BEND], [WEST + 0.24, NORTH]) translate([y - BEND, 0, 0]) bust(); }
}

// and more on the curves beside the house
part("busts") for (s = [-1, 1]) let (x = s > 0 ? EAST : WEST, p = bend(s, x)) for (i = [0, 2, 3]) let (a = s > 0 ? p[i] : p[i + 1], b = s > 0 ? p[i + 1] : p[i])
  stand(a, b) translate([norm(b - a) / 2, -0.24, 2.15]) bust();

// Broad evergreen drums in front of the walls, with a bust over each gap
part("steps") {
  for (i = [0 : 3]) material("portland-stone") box([-2, -18.6, -0.4], [1.9, -18.2 + (i + 1) * 0.36, 0.62 - (i + 1) * 0.14]);
  material("portland-stone") box([-2, -19.6, 0], [1.9, -18.2, 0.62]);
  for (x = [-2.25, 2.15]) { material("old-red-brick") box([x - 0.24, -19.6, -0.4], [x + 0.24, -16.7, 0.78]); material(COPING) box([x - 0.3, -19.65, 0.78], [x + 0.3, -16.62, 0.9]); }
}
part("drums") {
  for (i = [0 : DRUMS - 1], s = [0, 1]) translate([s ? EAST - 2.4 : WEST + 2.45, FIRST + i * PITCH, -0.2]) {
    material("hedge") hull() { cylinder(r = 1.2, h = 1.65, $fn = 16); cylinder(r = 1.12, h = 1.78, $fn = 16); }
    material("clipped-top") translate([0, 0, 1.77]) cylinder(r = 1.08, h = 0.03, $fn = 16);
  }
  // low box on either side of the way in, with cones behind it, and a narrow bed under the house
  for (s = [-1, 1]) {
    hedge([[s * 2.6, -17.4], [s * 20, -17.4]], 0.7, 0.62, plant = "box-hedge");
    hedge([[s * 2.6, -19], [s * 19.5, -19]], 0.5, 0.5, plant = "box-hedge");
    for (i = [0 : 6]) translate([s * (5.9 + i * 2.35), -19.7, 0.1]) clipped_cone(2.9, 0.5, blunt = 0.16, plant = "yew-hedge", sides = 14);
  }
}
