use <openheritage-1.scad>

// The centre of the platform is 6.34 m above sea level. X follows the
// line of high returns in the two flights. The sea is towards minus Y.
TOP = 2.40;
HUB = 0.97;
BLACK = "black-boards";  // Black finish of the beam and arms
IRON = "black-iron";
WALL = 4.47;
FACINGS = ["gravestone", "sarsen", "bare-sarsen", "lichened-sarsen", "sarsen", "gravestone", "bare-sarsen"];

module timber(l, w, h) {
  material(BLACK) cube([l, w, h], center = true);
}

module stay(from, to, radius) {
  d = to - from;
  translate(from)
    rotate(a = acos(d.z / norm(d)), v = [-d.y, d.x, 0])
      material(IRON) cylinder(r = radius, h = norm(d), $fn = 7);
}

module winch() {
  // The bearing and two dark bands are clearest in the 2014 view.
  translate([0, 0, TOP - 0.15]) timber(9.92, 0.33, 0.30);
  for (s = [-1, 1]) {
    material(IRON)
      translate([4.71 * s, 0, TOP - 0.15]) cube([0.066, 0.35, 0.32], center = true);
    translate([0, s * 0.174, TOP - 0.15])
      material("cream-paint") cube([0.198, 0.023, 0.16], center = true);
  }
  material(BLACK) cylinder(r1 = 0.226, r2 = 0.174, h = TOP - 0.24, $fn = 12);
  material(IRON)
    for (h = [0.08, HUB - 0.13, HUB + 0.09, 1.74, 2.03])
      translate([0, 0, h]) cylinder(h = 0.064, r = 0.245 - 0.024 * h, $fn = 16);
  // Estimated sweep. Each projecting arm is tied to the next by a rail.
  for (a = [10 : 60 : 310])
    rotate([0, 0, a]) {
      translate([1.78, 0, HUB]) timber(3.55, 0.153, 0.18);
      translate([1.85, 0, HUB]) material(IRON) cube([0.084, 0.176, 0.202], center = true);
      rotate([0, 0, 30])
        translate([1.54, 0, HUB]) timber(0.126, 1.78, 0.17);
      stay([0.17, 0, 2.05], [1.83, 0, HUB + 0.06], 0.012);
    }
}

// Four octagonal rings give each granite block slightly different worn edges.
function ring(scale, z) =
  [for (p = [[-0.40, -0.5], [0.38, -0.5], [0.5, -0.32], [0.5, 0.37],
             [0.34, 0.5], [-0.38, 0.48], [-0.5, 0.28], [-0.5, -0.31]])
    [p.x * scale, p.y * scale, z]];

module block(x, y, bottom, width, depth, h, i) {
  points = concat(ring(0.80, 0), ring(1, 0.21), ring(1, 0.72), ring(0.75, 1));
  sides = [for (j = [0 : 2], k = [0 : 7]) let(p = 8 * j, l = (k + 1) % 8)
    [p + k, p + k + 8, p + l + 8, p + l]];
  translate([x, y, bottom])
    rotate([4.4 * sin(231 * i), 3.4 * cos(147 * i), 6.2 * sin(193 * i)])
      scale([width * (1.02 + 0.05 * sin(57 * i)), depth, h])
        material(FACINGS[i % len(FACINGS)])
          polyhedron(points, concat([[for (k = [0 : 7]) k]], sides, [[for (k = [31 : -1 : 24]) k]]));
}

module abutment(side) {
  // The longer wall descends in steps towards the water.
  ends = side > 0 ? [-3.67, -3.64, -3.48, -3.35, -3.19, -2.86, -2.24, -1.43, -0.57]
                  : [-2.38, -2.18, -1.94, -1.65, -1.28, -1.16, -1.04, -1.01, -0.82];
  for (row = [0 : 8]) {
    back = 1.46 - 0.049 * row;
    front = ends[row];
    extent = back - front;
    n = max(1, round(extent / 0.76) + (row % 2));
    pitch = extent / n;
    for (j = [0 : n - 1], half = [-1, 1]) {
      i = 80 * row + 6 * j + side + half + 3;
      breadth = 0.855 - row * 0.024;
      left = j == 0 ? 0 : 0.16 * sin(39 * j + 141 * row);
      right = j + 1 == n ? 0 : 0.16 * sin(39 * (j + 1) + 141 * row);
      block(side * WALL + half * breadth * 0.47 + 0.044 * sin(31 * i),
            front + (j + 0.5 + (left + right) / 2) * pitch, -1.02 + row * 0.349,
            breadth, pitch * (1.05 + right - left), 0.399 + 0.041 * cos(79 * i), i);
    }
  }
}

module base() {
  bed = [[-4.61, 1.46], [-4.62, -1.6], [-3.24, -2.94], [-1.35, -3.73],
         [1.19, -3.98], [3.71, -3.53], [4.66, -2.93], [4.69, 1.49]];
  material("granite-rubble")
    translate([0, 0, -1.34]) linear_extrude(1.326) polygon(bed);
  material("short-grass")
    translate([0, 0, -0.024]) linear_extrude(0.048) polygon(bed);
  for (j = [0 : 7]) {
    start = bed[j];
    delta = bed[(j + 1) % len(bed)] - start;
    n = ceil(norm(delta) / 0.67);
    for (k = [0 : n - 1], level = [0 : 2]) {
      shift = level == 1 ? 0.23 : 0;
      pos = start + (k + 0.5 + shift + 0.085 * sin(21 * k + 44 * j)) / n * delta;
      translate(pos)
        rotate([0, 0, atan2(delta.y, delta.x)])
          block(0, 0, -1.1 + level * 0.39, 1.14 * norm(delta) / n, 0.59 + 0.13 * sin(61 * k + 77 * level),
                0.45 + 0.102 * sin(131 * k + j + 8 * level), j * 5 + 7 * level + k);
    }
  }
  // Short roller at the lip. No loose chain or fishing equipment.
  translate([0, -3.79, 0.24]) rotate([0, 90, 0])
    material(IRON) cylinder(h = 0.55, r = 0.125, center = true, $fn = 14);
  for (s = [-1, 1]) block(0.43 * s, -3.79, 0.02, 0.38, 0.52, 0.38, 3 + s);
}

base();
for (s = [-1, 1]) abutment(s);
winch();

// The 2020 view from the water shows rounded cobbles meeting the retaining
// wall. Set each one on the slope, lower towards the front of the slipway.
for (row=[0:3], j=[-5:5]) {
  x=0.51*j+0.136*(row%2);
  y=-4.18+0.077*x*x-0.401*row;
  h=-0.781+0.038*x-0.077*row;
  material(FACINGS[(j+5+3*row)%len(FACINGS)])
    translate([x,y,h])
      rotate([3,-2,11*sin(j*47+row*21)])
        scale([0.253+0.02*sin(j*55),0.213,0.119+0.017*cos(row*70+j*38)]) sphere(r=1,$fn=8);
}
// The roller is held between raised cheek stones on a short axle.
material(IRON) translate([0,-3.79,0.24]) rotate([0,90,0])
  cylinder(r=0.057,h=0.825,center=true,$fn=12);
for (side=[-1,1])
  translate([0.213*side,-3.79,0.24]) rotate([0,90,0])
    material("iron") cylinder(r=0.154,h=0.028,center=true,$fn=16);
