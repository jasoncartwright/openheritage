use <openheritage-1.scad>

// Levels in the 2020 and 2023 flights, relative to 63.53 m OD.
// The upper shaft is round, but each face below its shoulder is flat.
FOOT = 1.27;
SHOULDER = 5.67;
RIM = 11.11;
APOTHEM = 1.19;  // estimated from the width of the corbelled courses
BRICK = "old-red-brick";
TRIM = "worn-brick";

module octagon(bottom, top, half_width) {
  translate([0, 0, bottom]) rotate(22.5)
    cylinder(h = top - bottom, r = half_width / cos(22.5), $fn = 8);
}

module opening_in_foot() {
  translate([-0.286, -1.55, -0.5]) cube([0.572, 1.57, 1.62]);
}

material("old-rubble") difference() {
  octagon(-1.15, FOOT - 0.05, APOTHEM + 0.028);
  opening_in_foot();
}
material("granite") {
  octagon(FOOT - 0.082, FOOT, APOTHEM + 0.083);
  translate([-0.427, -1.235, 1.119]) cube([0.854, 0.29, 0.097]);
}

// Cut each panel into the drum. The stone backing lies behind the brick edge.
module panel() {
  translate([0, -APOTHEM, FOOT - 0.005])
    slab(0.175, 0.19) arch("round", 0.546, 3.844);
}
material(BRICK) difference() {
  octagon(FOOT - 0.02, SHOULDER - 0.36, APOTHEM);
  for (i = [0 : 7]) rotate(45*i) panel();
}
for (i = [0 : 7]) rotate(45*i) {
  translate([0, -APOTHEM, FOOT]) {
    material("stained-grey-stone") translate([0, 0.146, -0.01])
      slab(0.109) arch("round", 0.561, 3.868);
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

// The deep recess at the foot is dark even in the sunlit view.
material("shadow") translate([-0.284, -0.096, -0.4]) cube([0.568, 0.123, 1.51]);
for (sign=[-1,1], j=[0:3])
  material(j%2 ? "dark-rubble" : "granite-rubble")
    translate([sign * 0.39, -1.226, 0.198+j*0.232])
      rotate([0,sign*(j-1),0]) translate([-0.106,0,0]) cube([0.211,0.25,0.22]);

// Low outcrop visible against the plinth on the right of the opening.
for (p=[[1.22,-0.45,0.34,0.76,0.54,0.44],[1.49,-0.047,0.262,0.73,0.67,0.44],
        [1.82,-0.41,0.164,0.471,0.654,0.349],[1.91,0.29,0.184,0.63,0.739,0.256],
        [1.2,-0.92,0.238,0.41,0.39,0.244]])
  material("lichened-sarsen") translate([p.x,p.y,p.z])
    rotate([11,-14,21]) scale([p[3],p[4],p[5]]) sphere(r=1,$fn=9);

// Broken rock on the summit. The third number is ground height
// relative to the foot of the chimney. Outlines are approximate.
ROCK = [
  [-2.93, 1.34, -0.359],
  [-2.42, 2.27, -0.616],
  [-1.88, 2.33, -0.539],
  [-1.17, 2.67, -0.613],
  [-0.39, 2.91, -0.674],
  [0.33, 2.31, -0.56],
  [1.34, 2.18, -0.491],
  [1.91, 1.4, 0.102],
  [2.48, 1.25, 0.215],
  [2.58, 0.56, 0.44],
  [-2.04, 1.5, -0.261],
  [-1.57, 1.28, -0.052],
  [-3.32, -3.46, -0.471],
  [-3.9, -3.64, -0.608],
  [-4.35, -4.2, -0.844],
  [-4.73, -4.83, -1.137]
];
for (i=[0:len(ROCK)-1])
  translate(ROCK[i]) rotate([11+i%4,-12+i%9,37*i])
    material(i%3 ? "stained-grey-stone" : "lichened-sarsen")
      scale([.53+.08*(i%4),.45+.09*(i%3),i<12 ? .48+.099*(i%4) : .23])
        sphere(1,$fn=8);
