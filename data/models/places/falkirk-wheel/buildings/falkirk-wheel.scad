use <openheritage-1.scad>

// x runs across the wheel, towards the visitor centre. y runs along the axle, away from the aqueduct.
// "Survey" is the laser survey of 2021, which caught the wheel part of the way round, tilted by 20.6 degrees,
// so that nearly the whole outline of its arms could be measured and turned back to where it rests.

AXLE = 11.77;      // height of the middle of the axle above the quay (survey)
ORBIT = 11.83;     // from the axle to the middle of each gondola (survey)
AXLE_R = 1.925;    // survey; published as 3.5 and 3.8 m across
HEAD = 5.84;       // outer radius of each round end of an arm (survey)
REACH = 17.7;      // from the axle to the outer edge of a beak (survey; published as 35 m across)
HOLE = 4.55;       // radius of the hole that a gondola sits in (photographs)
ARM = [11.05, 13.15];  // where each arm begins and ends along the axle (survey)
GONDOLA = 13.2;    // half the length of a gondola (survey; published as 27 m in all)
WATER = -0.35;     // below the walkway, as on the aqueduct (survey)

GEAR = 4.75;       // half of the published 9.5 m
COG = 1.15;        // half of the published 2.3 m
GEAR_TEETH = 100;  // counted roughly in a photograph
COG_TEETH = 24;

// Half the width of the tower and the pylon at heights measured from the axle (survey)
SIDES = [[-17, 9.2], [-11.8, 6.9], [-11, 6.45], [-10, 5.85], [-9, 5.3], [-7.5, 4.5], [-6, 3.88], [-4, 3.38], [-2, 3.08],
  [0, 3], [2, 3.1], [4, 3.42], [6, 3.95], [8, 4.65], [9.5, 5.2], [10.6, 5.72], [11.83, 5.86]];

function spin(points) = [for (p = points) [-p[0], -p[1]]];
function around(centre, r, from, to, steps) =
  [for (i = [0:steps]) let (a = from + (to - from) * i / steps) centre + r * [cos(a), sin(a)]];

// One half of the outline of an arm, from the left of the axle over the top and down its right side (survey)
HALF = concat(
  [[-3, 0], [-3.02, 1.3], [-3.12, 2.6], [-3.36, 4.1], [-3.73, 5.6], [-4.22, 7.1]],
  around([0, ORBIT], HEAD, 216, 92, 22),
  around([0, 0], REACH, 89, 39.5, 14),
  [[14.1, 10.95], [14.35, 10.65], [14.4, 10.4], [14.2, 10.3], [12.9, 10.72], [11.5, 10.98], [10.2, 11.03], [9.2, 10.92],
   [8.2, 10.65], [7.2, 10.2], [6.4, 9.68], [5.7, 9.06], [5.1, 8.38], [4.6, 7.62], [4.12, 6.6], [3.72, 5.4], [3.34, 3.95],
   [3.1, 2.5], [3.01, 1.1]]
);
OUTLINE = concat(HALF, spin(HALF));

// Something drawn as [across, height], between two places along the axle
module along(from, to) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) children();

function teeth(n, r, deep = 0.28) = [for (i = [0:n - 1], s = [[-0.27, -1], [-0.14, 0], [0.14, 0], [0.27, -1]])
  let (a = 90 + 360 * (i + s[0]) / n, q = r + 0.1 + s[1] * deep) q * [cos(a), sin(a)]];

module sides(from, to, grow = 0) intersection() {
  polygon(concat([for (p = SIDES) [p[1] + grow, p[0]]], [for (i = [len(SIDES) - 1:-1:0]) [-SIDES[i][1] - grow, SIDES[i][0]]]));
  translate([-15, from]) square([30, to - from]);
}

module bar(a, b, r, sides = 6) hull() { translate(a) sphere(r, $fn = sides); translate(b) sphere(r, $fn = sides); }

module rail_y(x, from, to, z, size = 0.05) translate([x - size / 2, from, z - size / 2]) cube([size, to - from, size]);

// ---- What turns ----

part("arms") translate([0, 0, AXLE]) {
  for (s = [-1, 1]) scale([1, s, 1]) {
    material("white-render") along(ARM[0], ARM[1]) difference() {
      polygon(OUTLINE);
      for (c = [-1, 1]) translate([0, c * ORBIT]) circle(HOLE, $fn = 56);
    }
    // the plate bolted round the axle, and the steel rail in each hole that the gondola's wheels run on
    material("white-render") along(ARM[0] - 0.05, ARM[0] + 0.1) circle(2.75, $fn = 32);
    for (c = [-1, 1]) material("lead") along(ARM[0] + 0.5, ARM[1] - 0.5) translate([0, c * ORBIT]) difference() {
      circle(HOLE + 0.05, $fn = 48);
      circle(HOLE - 0.12, $fn = 48);
    }
    // the seam between the round end and the rest of the arm
    for (c = [-1, 1]) material("grey-paint") along(ARM[1] - 0.05, ARM[1] + 0.012) rotate([0, 0, c > 0 ? 0 : 180])
      translate([0, ORBIT]) intersection() {
        difference() { circle(5.5, $fn = 56); circle(5.46, $fn = 56); }
        polygon([[0, 0], [14, 5], [14, -5], [2, -9], [-2, -9]]);
      }
  }
  material("white-render") along(-ARM[0] - 0.3, ARM[0] + 0.3) circle(AXLE_R, $fn = 36);
}

// A gondola, with its middle at 0. It is open at the top, and its sides follow the hole that it sits in.
module gondola() {
  R = HOLE - 0.14;
  LOW = -2.35;
  side = [for (i = [0:7]) let (a = -i / 7 * asin(-LOW / R)) R * [cos(a), sin(a)]];
  tub = concat([[3.25, 0], [R, 0]], side, [[-side[7][0], side[7][1]]], [for (i = [7:-1:0]) [-side[i][0], side[i][1]]],
    [[-3.25, 0], [-3.25, -1.85], [3.25, -1.85]]);
  material("white-render") along(-GONDOLA + 0.9, GONDOLA - 0.9) polygon(tub);
  // the frame at each end that holds the gate, and the gate
  for (s = [-1, 1]) scale([1, s, 1]) {
    material("lead") along(GONDOLA - 0.95, GONDOLA - 0.1) polygon([[3.3, 0.05], [4.2, 0.05], [4.2, -1.3], [3.3, -2.3],
      [-3.3, -2.3], [-4.2, -1.3], [-4.2, 0.05], [-3.3, 0.05], [-3.3, -1.85], [3.3, -1.85]]);
    material("grey-bronze") along(GONDOLA - 0.5, GONDOLA - 0.25) translate([-3.32, -1.95]) square([6.64, 2.05]);
    material("lead") along(GONDOLA - 0.5, GONDOLA - 0.05) translate([-3.4, -2.1]) square([6.8, 0.22]);
    // the small carriages that run round the hole
    for (q = [-1, 1]) material("grey-paint") {
      translate([q * 2.5 - 0.45, GONDOLA - 1.3, -3.25]) cube([0.9, 0.7, 1]);
      for (k = [-1, 1]) translate([q * 2.5 + k * 0.42, GONDOLA - 1.25, -3.28 - q * k * 0.28 * -1]) rotate([-90, 0, 0])
        cylinder(r = 0.27, h = 0.5, $fn = 12);
    }
  }
  // the ribs below
  material("weathered-lead") for (i = [-13:13]) translate([-side[7][0] + 0.1, i * 0.86 - 0.1, LOW - 0.3]) cube([2 * side[7][0] - 0.2, 0.2, 0.35]);
  material("still-water") translate([-3.3, -GONDOLA + 0.4, -1.9]) cube([6.6, 2 * GONDOLA - 0.8, 1.9 + WATER]);
  material("worn-tarmac") for (q = [-1, 1]) translate([q * 3.85 - 0.5, -GONDOLA + 1, -0.05]) cube([1, 2 * GONDOLA - 2, 0.08]);
  // the railings, whose posts curl over the edge
  material("grey-paint") for (q = [-1, 1]) {
    for (z = [0.25, 0.5, 0.75, 1, 1.18]) rail_y(q * 4.2, -GONDOLA + 1, GONDOLA - 1, z, 0.035);
    for (i = [-5:5]) scale([q, 1, 1]) along(i * 2.35 - 0.04, i * 2.35 + 0.04)
      polygon([[4.42, -0.55], [4.5, -0.1], [4.4, 0.6], [4.15, 1.3], [4.08, 1.25], [4.24, 0.5], [4.28, 0]]);
  }
}

// The toothed ring round the end of a gondola that is beside the aqueduct
module ring_gear() material("weathered-lead") along(-13.58, -13.2) difference() {
  polygon(teeth(GEAR_TEETH, GEAR));
  circle(HOLE - 0.15, $fn = 48);
}

// One of the boats that carry visitors
module trip_boat() {
  L = 17.5;
  W = 3.1;
  module deck(grow) polygon([[-W / 2 - grow, -L / 2], [W / 2 + grow, -L / 2], [W / 2 + grow, L / 2 - 1.8], [0.5, L / 2], [-0.5, L / 2], [-W / 2 - grow, L / 2 - 1.8]]);
  translate([0, 0, WATER]) {
    material("blue-paint") translate([0, 0, -0.3]) linear_extrude(0.95) deck(0);
    material("fresh-white-paint") translate([0, 0, 0.6]) linear_extrude(0.12) deck(0.06);
    material("window-glass") translate([-1.4, -L / 2 + 0.6, 0.7]) cube([2.8, L - 4, 1.25]);
    material("fresh-white-paint") {
      translate([-1.5, -L / 2 + 0.4, 1.9]) cube([3, L - 3.5, 0.14]);
      for (q = [-1, 1], i = [0:8]) translate([q * 1.42 - 0.05, -L / 2 + 0.6 + i * 1.66, 0.7]) cube([0.1, 0.12, 1.25]);
    }
  }
}

part("gondola-a") translate([0, 0, AXLE + ORBIT]) {
  gondola();
  ring_gear();
  trip_boat();
}

part("gondola-b") translate([0, 0, AXLE - ORBIT]) {
  gondola();
  ring_gear();
}

module cog() {
  material("weathered-lead") along(-13.58, -13.2) rotate([0, 0, 180 / COG_TEETH]) polygon(teeth(COG_TEETH, COG, 0.24));
  material("lead") along(-13.66, -13.5) difference() { circle(0.78, $fn = 24); circle(0.5, $fn = 24); }
  material("grey-paint") along(-13.63, -13.5) for (a = [0:60:300]) rotate(a) translate([0.3, -0.05]) square([0.3, 0.1]);
}

part("cog-a") translate([0, 0, AXLE + ORBIT / 2]) cog();
part("cog-b") translate([0, 0, AXLE - ORBIT / 2]) cog();

// ---- What stands still ----

SOUTH = -20.9;  // the back of the tower (survey)
NORTH = -13.72; // its front, just behind the gears (survey)
CLAD = -18.9;   // where its metal skin begins (photographs)

part("tower") translate([0, 0, AXLE]) {
  difference() {
    union() {
      material("concrete") along(SOUTH, CLAD) sides(-17, ORBIT - 3);
      material("concrete") along(-20.5, CLAD) difference() {
        union() { sides(ORBIT - 3.01, ORBIT); translate([0, ORBIT]) circle(5.86, $fn = 64); }
        translate([0, ORBIT]) circle(5.15, $fn = 56);
      }
      material("aluminium") along(CLAD - 0.01, NORTH) sides(-17, ORBIT - 0.1, -0.04);
    }
    // the recess in its back, with the beam of a hoist, and a door
    material("stained-concrete") translate([-0.95, SOUTH - 0.1, -2.6]) cube([1.9, 1.3, 5.6]);
    // the slots in its skin that the fixed gear comes out of
    material("dark-timber") for (q = [-1, 1]) translate([q * 4.2 - 1.9, NORTH - 1.3, -3.5]) cube([3.8, 1.4, 7]);
    // the canal
    material("concrete") translate([-4, SOUTH - 1, ORBIT - 2.2]) cube([8, 9, 3]);
  }
  // the joints of the skin and of the concrete
  material("lead") {
    for (z = [-11.2:1.45:11]) along(CLAD + 0.01, NORTH + 0.01) sides(z, z + 0.045, -0.025);
    for (y = [-17.6, -16.3, -15]) along(y, y + 0.045) difference() { sides(-12, ORBIT - 0.1, -0.025); sides(-13, ORBIT, -0.2); }
  }
  material("weathered-concrete") for (z = [-8.8:3.2:7]) along(SOUTH - 0.012, CLAD) difference() {
    sides(z, z + 0.05, 0.012);
    translate([-0.95, -2.6]) square([1.9, 5.6]);
  }
  material("yellow-paint") translate([-0.25, SOUTH - 1.5, 2.1]) cube([0.5, 2.3, 0.45]);
  material("aluminium") translate([-0.95, SOUTH - 0.03, -AXLE]) cube([1.9, 0.1, 2.4]);
  // the gear that never turns
  material("weathered-lead") along(NORTH - 0.6, -13.2) difference() { polygon(teeth(GEAR_TEETH, GEAR)); circle(4.15, $fn = 48); }
  material("lead") along(NORTH - 0.4, NORTH + 0.1) difference() { circle(4.4, $fn = 48); circle(3.6, $fn = 32); }
  // the end of the canal
  translate([0, 0, ORBIT]) {
    material("still-water") translate([-4.05, SOUTH - 0.1, -2.3]) cube([8.1, NORTH - SOUTH - 0.1, 2.3 + WATER]);
    material("grey-bronze") translate([-4, NORTH - 0.35, -2.2]) cube([8, 0.3, 2.35]);
    for (q = [-1, 1]) {
      material("worn-tarmac") translate([q * 4.85 - 0.8, SOUTH, -0.15]) cube([1.6, NORTH - SOUTH, 0.22]);
      material("grey-paint") {
        for (z = [0.3, 0.55, 0.8, 1.05, 1.25]) rail_y(q * 5.55, -18.7, NORTH, z, 0.04);
        for (y = [-17.6, -15.8, -13.9]) translate([q * 5.6 - 0.12, y, -0.5]) cube([0.24, 0.07, 1.85]);
        for (z = [0.55, 1.1]) translate([q * 4.8 - 0.75, NORTH - 0.05, z]) cube([1.5, 0.04, 0.04]);
      }
      material("lead") translate([q * 4.55 - 0.4, NORTH - 1.5, 0]) cube([0.8, 1.1, 1.1]);
    }
  }
}

PYLON = [13.42, 14.7]; // survey

part("pylon") {
  translate([0, 0, AXLE]) {
    material("concrete") along(PYLON[0], PYLON[1]) difference() {
      sides(-17, -2.6);
      // boats leave the lower gondola through this arch
      translate([0, -AXLE + 0.2]) circle(3.3, $fn = 36);
      translate([-3.3, -17.1]) square([6.6, 17.3 - AXLE]);
    }
    // the bearing at the end of the axle, on its platform
    material("aluminium") along(13.2, 15.1) circle(2.1, $fn = 36);
    material("lead") along(13.25, 14.3) difference() { circle(2.5, $fn = 36); circle(2.05, $fn = 36); }
    material("lead") along(15.05, 15.16) difference() { circle(1.95, $fn = 32); circle(1.84, $fn = 32); }
    material("lead") along(13.3, 15) translate([-1.9, -2.6]) square([3.8, 1.1]);
    material("concrete") translate([-3.1, 13.45, -2.75]) cube([6.2, 2.5, 0.25]);
    material("grey-paint") {
      for (z = [-2, -1.45]) {
        translate([-3.05, 15.86, z]) cube([6.1, 0.05, 0.05]);
        for (q = [-3.05, 3]) rail_y(q, 13.6, 15.9, z, 0.05);
      }
      for (x = [-3.05:1.22:3.1]) translate([x - 0.03, 15.85, -2.5]) cube([0.06, 0.06, 1.1]);
      // a ladder to the top of the bearing
      for (x = [-0.9, -0.4]) translate([x, 15.1, -2.5]) cube([0.05, 0.06, 2.9]);
      for (i = [0:8]) translate([-0.9, 15.1, -2.2 + i * 0.32]) cube([0.5, 0.05, 0.04]);
      translate([0.1, 15.1, -0.6]) cube([1, 0.18, 1]);
    }
    // the round sign, without its words
    material("grey-paint") along(PYLON[1] - 0.1, PYLON[1] + 0.1) translate([0, -5.8]) circle(2.1, $fn = 40);
  }
  // the low walls that guide boats in, and the hut beside them
  material("concrete") for (q = [-1, 1]) hull() {
    translate([q * 3.7 - 0.35, 14.5, -4]) cube([0.7, 0.3, 4.5]);
    translate([q * 4.5 - 0.35, 20, -4]) cube([0.7, 0.3, 4.3]);
  }
  material("white-paint") hull() {
    translate([5.2, 15, -0.1]) cube([2.2, 1.9, 0.1]);
    translate([5.2, 15, 2.2]) cube([1.4, 1.9, 0.05]);
  }
  material("window-glass") translate([5.6, 16.86, 1.1]) cube([0.6, 0.08, 0.7]);
}

FLOOR = -3.13;  // the floor of the dock (survey)
PIT = 17.95;    // from the axle to the bottom of the slots that the arms swing through (survey)

part("dock") {
  difference() {
    material("concrete") translate([-15, -14.9, -7]) cube([27.3, 31.2, 7]);
    material("brown-concrete") along(-9.75, 9.75) polygon([[-7.2, FLOOR], [7, FLOOR], [11.4, 0.01], [11.4, 1], [-11.6, 1], [-11.6, 0.01]]);
    material("concrete") for (s = [-1, 1]) scale([1, s, 1]) along(9.7, s > 0 ? 13.4 : 13.5) translate([0, AXLE]) circle(PIT, $fn = 90);
    // the way out to the basin
    material("concrete") translate([-3.3, 13, -4]) cube([6.6, 4, 5]);
  }
  material("concrete") {
    translate([3.35, 13.4, -0.5]) cube([9, 5.9, 0.53]);
    translate([-15, 13.4, -0.5]) cube([11.6, 2.9, 0.53]);
  }
  // panels of the sloping walls
  material("concrete") for (y = [-6.5, -3.25, 0, 3.25, 6.5]) along(y - 0.04, y + 0.04) {
    polygon([[7, FLOOR - 0.1], [11.4, -0.1], [11.4, 0.02], [7, FLOOR + 0.03]]);
    polygon([[-7.2, FLOOR - 0.1], [-11.6, -0.1], [-11.6, 0.02], [-7.2, FLOOR + 0.03]]);
  }
  // the fence along the quay
  material("cladding") {
    for (y = [-14.5:2.25:19]) translate([12.05, y, 0]) cube([0.14, 0.07, 1.15]);
    for (z = [0.15, 0.4, 0.65, 0.9]) rail_y(12.1, -14.5, 19.3, z, 0.035);
  }
  material("brown-clay-tile") rail_y(12.1, -14.5, 19.3, 1.15, 0.09);
}
