use <openheritage-1.scad>

// Levels in the 2020 and 2023 flights, relative to 63.53 m OD.
// The upper shaft is round, but each face below its shoulder is flat.
FOOT = 1.27;
SHOULDER = 5.67;
RIM = 11.11;
APOTHEM = 1.19;  // estimated from the width of the corbelled courses
BRICK = "old-red-brick";
TRIM = "old-brick";

module octagon(bottom, top, half_width) {
  translate([0, 0, bottom]) rotate(22.5)
    cylinder(h = top - bottom, r = half_width / cos(22.5), $fn = 8);
}

module opening_in_foot() {
  translate([-0.286, -1.55, -0.5]) cube([0.572, 1.47, 1.526]);
}

material("old-rubble") difference() {
  octagon(-1.15, FOOT - 0.05, APOTHEM + 0.028);
  opening_in_foot();
}
material("granite") {
  octagon(FOOT - 0.082, FOOT, APOTHEM + 0.083);
  translate([-0.427, -1.235, 1.025]) cube([0.854, 0.29, 0.149]);
}

// Cut each panel into the drum. The stone backing lies behind the brick edge.
module panel() {
  translate([0, -APOTHEM, FOOT - 0.005])
    slab(0.175, 0.19) arch("round", 0.515, 3.844);
}
material(BRICK) difference() {
  octagon(FOOT - 0.02, SHOULDER - 0.36, APOTHEM);
  for (i = [0 : 7]) rotate(45*i) panel();
}
for (i = [0 : 7]) rotate(45*i) {
  translate([0, -APOTHEM, FOOT]) {
    material("weathered-slate") translate([0, 0.116, -0.01])
      slab(0.109) arch("round", 0.533, 3.868);
    for (j = [0 : 10]) material(j % 3 == 2 ? BRICK : TRIM)
      translate([0, 0, 3.5865]) rotate([0, -j*180/11, 0])
        slab(0.062, 0.022) polygon([[0.256,0],[0.382,0],[0.367,0.105],[0.248,0.071]]);
  }
}

// Small projecting tablet directly above the opening, without lettering.
material("speckled-granite") translate([-0.249, -1.224, FOOT]) cube([0.498, 0.162, 0.65]);
material("warm-granite") translate([-0.292, -1.251, FOOT + 0.642]) cube([0.584, 0.191, 0.06]);

for (i = [0 : 3]) material(i == 2 ? TRIM : BRICK)
  octagon(SHOULDER - 0.397 + i*0.099, SHOULDER - 0.283 + i*0.099, APOTHEM + 0.046*(i+1));

module shaft() {
  translate([0,0,SHOULDER - 0.02])
    cylinder(h = RIM - SHOULDER - 0.225, r1 = 0.964, r2 = 0.552, $fn = 32);
  translate([0,0,RIM - 0.256]) cylinder(h = 0.256, r1 = 0.616, r2 = 0.59, $fn = 32);
}
material(TRIM) difference() {
  shaft();
  translate([0,0,RIM - 1.38]) cylinder(h = 1.45, r = 0.401, $fn = 32);
}
material("dark-brick") translate([0,0,RIM - 0.346]) difference() {
  cylinder(h = 0.087, r = 0.582, $fn = 32);
  cylinder(h = 0.1, r = 0.52, $fn = 32);
}
