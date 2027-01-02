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

material("basalt-rubble") difference() {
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
material("shadow") translate([-0.284, -0.803, -0.4]) cube([0.568, 0.123, 1.51]);
for (sign=[-1,1], j=[0:3])
  material(j%2 ? "dark-rubble" : "granite-rubble")
    translate([sign * 0.39, -1.226, 0.198+j*0.232])
      rotate([0,sign*(j-1),0]) translate([-0.106,0,0]) cube([0.211,0.25,0.22]);


// The two flights place the highest rock behind the stack. Lower ledges
// on the right of the opening are estimated from the view of the tablet.
// Each row gives east along the plinth, depth, base and rise in metres.
RIDGE = [
  [0.513, 2.876, -0.875, 1.796],
  [1.209, 2.783, -0.96, 1.73],
  [1.909, 2.832, -1.012, 1.722],
  [-0.007, 2.861, -0.799, 1.629],
  [-0.62, 3.256, -0.94, 1.59],
  [-0.237, 2.399, -0.627, 1.587],
  [-1.211, 2.285, -0.577, 1.534],
  [0.909, 2.273, -0.692, 1.502],
  [0.07, 3.507, -1.055, 1.48],
  [1.756, 2.323, -0.662, 1.322],
  [-0.723, -1.466, 0.083, 1.297],
  [1.444, 3.371, -1.292, 1.236],
  [-0.499, 1.799, -0.39, 1.23],
  [-1.808, 2.05, -0.544, 1.199],
  [2.263, 2.223, -0.547, 1.19],
  [-1.393, 2.806, -0.803, 1.186],
  [-2.338, 2.477, -0.768, 1.128],
  [2.851, 2.588, -0.865, 1.102],
  [-1.38, 1.567, -0.281, 1.081],
  [0.537, 1.661, -0.357, 1.008],
  [1.512, 1.475, -0.111, 0.964],
  [1.387, 0.419, 0.32, 0.852],
  [-2.909, 1.39, -0.499, 0.799],
  [-2.026, 3.011, -0.888, 0.779],
  [-0.868, 1.238, -0.1, 0.7],
  [-0.641, 3.824, -1.158, 0.627],
  [-2.469, -0.04, 0.014, 0.606],
  [-3.68, 1.096, -0.526, 0.606],
  [3.247, 1.988, -0.419, 0.585],
  [1.81, 3.878, -1.707, 0.557],
  [-2.021, 0.896, -0.103, 0.528],
  [2.25, 1.499, -0.06, 0.507],
  [0.381, 5.202, -2.134, 0.504],
  [0.938, 1.052, 0.067, 0.482],
  [-0.668, 5.226, -1.947, 0.464],
  [-2.022, 0.198, 0.124, 0.425],
  [2.117, 0.455, 0.338, 0.41],
  [3.362, 2.678, -1.052, 0.402],
  [1.09, 5.09, -2.242, 0.389],
  [-3.199, -3.957, -0.638, 0.378],
  [-1.242, 4.931, -1.65, 0.36],
  [-2.029, -0.514, 0.15, 0.357],
  [-4.263, -1.249, -0.523, 0.345],
  [3.835, 1.901, -0.514, 0.344],
  [5.087, 0.502, -0.339, 0.339],
  [4.411, 1.379, -0.478, 0.333],
  [-3.231, 0.623, -0.303, 0.323],
  [-3.47, -0.396, -0.303, 0.306],
  [-2.706, 3.309, -0.948, 0.3],
  [-4.358, -1.744, -0.514, 0.274],
  [0.529, 4.653, -1.732, 0.274],
  [-3.461, -3.236, -0.574, 0.274],
  [3.008, -0.078, 0.303, 0.267],
  [3.102, 0.909, 0.19, 0.263],
  [-2.158, 3.588, -1.037, 0.261],
  [4.412, 0.677, -0.207, 0.255],
  [1.26, -0.77, 0.177, 0.88],
  [1.72, -0.83, 0.168, 0.68],
  [1.27, -1.15, 0.103, 0.54],
  [1.41, -1.54, 0.048, 0.39],
  [2.34, -1.02, 0.133, 0.49],
  [-1.72, -1.56, 0.007, 0.35],
  [-1.96, -1.82, -0.047, 0.33],
  [-2.39, -1.77, -0.076, 0.3],
  [-1.13, -1.22, 0.108, 0.31]
];
for (j=[0:len(RIDGE)-1]) {
  b=RIDGE[j];
  translate([b.x,b.y,b.z]) rotate([0,0,45+22*sin(j*91)])
    material(j%5==1 ? "blackened-stone" : j%3==0 ? "dark-rock" : "crag")
      scale([1.54+.35*sin(19*j),1.04+.26*cos(71*j),b[3]]) hull() {
        for (u=[[-.62,.07,-.95],[.34,-.52,-.96],[.41,.56,-1.01],
                [-.55,.09,.19],[.11,-.45,.34],[.51,.3,.36],
                [-.21,.13,.95],[.15,-.24,.81],[.14,.28,.69]])
          translate(u) cube(.034);
      }
}
