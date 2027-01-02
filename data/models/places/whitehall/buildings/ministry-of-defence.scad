use <openheritage-1.scad>

// x runs east and y north, and zero is the middle of the building, at the pavement. The plan is from OpenStreetMap, and the
// heights of the roofs are from the laser surveys of 2018 and 2020. The floors between them are read from photographs.
STONE = "portland-stone";
BASE = 9.4; // the two lowest floors stand further out, under a moulding
PARAPET = 25.8; // of the lower blocks
ATTIC = 28.9;
MIDDLE = 30.8;
STRING = 28.6; // the green band round the tall blocks
EAVES = 37.3;
RIDGE = 39.4;
$fn = 12;

GROUND = [
  [-35.3, -80.8], [-27, -80.3], [-12.7, -80.1], [4.2, -80.7], [18.5, -81.6], [27.5, -82.7], [29.8, -66], [33.4, -34.6], [35.3, -18.2],
  [38.7, 13], [40.7, 29.3], [44.3, 60.8], [45.9, 77.4], [37.4, 78.4], [22.9, 80.2], [9.5, 81.2], [-7.2, 81.8], [-21.4, 81.3], [-35.2, 80.6],
  [-43.3, 80.1], [-42.3, 63.7], [-40.8, 32.2], [-40, 15.7], [-38.7, -15.6], [-37.8, -32.2], [-36.2, -63.8]
];
// The four tall blocks from south to north: the south side from west to east, then the north side from east to west
TALL = [
  [[-35.3, -80.8], [-27, -80.3], [-27, -78.9], [-4, -78.5], [18.6, -80.1], [18.5, -81.6], [27.5, -82.7], [29.8, -66], [20.4, -66], [16.6, -65.6], [-3.5, -64.2], [-24, -64.4], [-28, -64.4], [-36.2, -63.8]],
  [[-37.8, -32.2], [-29.5, -31.9], [-22.7, -30.6], [-2.6, -30.5], [17.7, -31.9], [24.3, -33.6], [33.4, -34.6], [35.3, -18.2], [26, -18.2], [10.9, -16.9], [-2.2, -16.1], [-14.7, -16], [-30.3, -15.3], [-38.7, -15.6]],
  [[-40, 15.7], [-32, 17.2], [-24.7, 17.5], [-1, 17.5], [11.5, 16.8], [29.9, 15.1], [38.7, 13], [40.7, 29.3], [31.8, 30.4], [27.2, 29.8], [-0.5, 31.9], [-14.6, 32.1], [-32.7, 32.6], [-40.8, 32.2]],
  [[-42.3, 63.7], [-34.5, 65.2], [-27, 65.5], [0.7, 65.5], [16, 64.6], [28.2, 63.6], [35.4, 61.9], [44.3, 60.8], [45.9, 77.4], [37.4, 78.4], [37.2, 77], [22.9, 78.5], [1.5, 79.7], [-17.6, 79.9], [-35, 79.3], [-35.2, 80.6], [-43.3, 80.1]]
];
// The lower blocks between them: their west and east walls
LINKS = [
  [[-34.5, -63.8], [-35.9, -32.2], [31.1, -34.6], [27.4, -65.7]],
  [[-36.8, -15.6], [-38.1, 15.8], [36.5, 13.3], [32.9, -18]],
  [[-39, 32.3], [-40.6, 63.8], [42, 61.1], [38.4, 29.6]]
];

function long(a, b) = norm(b - a);
// The windows along a wall: how many, the rows as [sill, width, height], and how much of each end is left plain
module windows(a, b, n, rows, ends = 0.8) stand(a, b) for (k = [0 : n - 1], r = rows)
  translate([ends + (k + 0.5) * (long(a, b) - 2 * ends) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE);
UPPER = [for (k = [0 : 4]) [10.3 + k * 3.15, 1.9, 1.95]];
HIGH = concat(UPPER, [[26, 1.8, 1.7], [29.7, 1.8, 2.4], [33.6, 1.5, 1.6]]);
LOW = [[1.3, 1.7, 3.5], [6.3, 1.6, 2.1]];

module band(path, top, out, high, name = STONE) material(name) translate([0, 0, top - high]) linear_extrude(high) difference() {
  offset(delta = out) polygon(path); offset(delta = -0.3) polygon(path);
}
// Every other ground floor window has a surround of big blocks and a flat hood
module surrounds(a, b, n, ends = 0.8) stand(a, b) for (k = [0 : 2 : n - 1]) translate([ends + (k + 0.5) * (long(a, b) - 2 * ends) / n, 0, 0]) material(STONE) {
  for (s = [-1, 1], z = [1.3, 2.7, 4.1]) box([s * 1.1 - 0.25, -0.18, z], [s * 1.1 + 0.25, 0.05, z + 0.75]);
  box([-1.45, -0.35, 5.05], [1.45, 0.05, 5.35]);
}
// A column with the wall set back behind it, along the top of a long front
module columns(a, b, n) stand(a, b) for (k = [0 : n]) translate([k * long(a, b) / n, 0.55, STRING + 0.3]) column(EAVES - STRING - 1.4, 0.42, "doric", STONE, sides = 10);

NORTH = [[37.2, 77], [22.9, 78.5], [1.5, 79.7], [-17.6, 79.9], [-35, 79.3]];
NORTH_LOW = [[37.4, 78.4], [22.9, 80.2], [9.5, 81.2]];
SOUTH = [[-27, -78.9], [-4, -78.5], [18.6, -80.1]];

part("lower-floors") {
  openings() {
    material(STONE) translate([0, 0, -1]) linear_extrude(BASE + 0.9) polygon(GROUND);
    for (l = LINKS) { windows(l[1] - [1.75, 0], l[0] - [1.75, 0], 10, LOW); windows(l[3] + [2.2, -0.2], l[2] + [2.2, -0.2], 10, LOW); }
    for (t = TALL) { windows(t[len(t) - 1], t[0], 3, LOW, 2.6); }
    for (e = [[[27.5, -82.7], [29.8, -66]], [[33.4, -34.6], [35.3, -18.2]], [[38.7, 13], [40.7, 29.3]], [[44.3, 60.8], [45.9, 77.4]]]) windows(e[0], e[1], 3, LOW, 2.6);
    windows([37.4, 78.4], [22.9, 80.2], 4, LOW); windows([22.9, 80.2], [9.5, 81.2], 4, LOW);
    windows([-7.2, 81.8], [-21.4, 81.3], 4, LOW); windows([-21.4, 81.3], [-35.2, 80.6], 4, LOW);
    windows([-27, -80.3], [-12.7, -80.1], 4, LOW); windows([4.2, -80.7], [18.5, -81.6], 4, LOW);
  }
  for (l = LINKS) { surrounds(l[1] - [1.75, 0], l[0] - [1.75, 0], 10); surrounds(l[3] + [2.2, -0.2], l[2] + [2.2, -0.2], 10); }
  surrounds([37.4, 78.4], [22.9, 80.2], 4); surrounds([22.9, 80.2], [9.5, 81.2], 4); surrounds([-7.2, 81.8], [-21.4, 81.3], 4); surrounds([-21.4, 81.3], [-35.2, 80.6], 4);
  for (t = TALL) surrounds(t[len(t) - 1], t[0], 3, 2.6);
  band(GROUND, BASE, 0.5, 0.4); band(GROUND, BASE - 0.9, 0.12, 0.3); band(GROUND, 1, 0.15, 1.9);
}

part("entrances") {
  // Horse Guards Avenue: two big piers, each with a stone figure lying on it, and four columns between them
  stand([9.7, 85.7], [-7.2, 86]) {
    openings() {
      material(STONE) box([0, 0.4, -1], [16.9, 5, BASE - 0.1]);
      translate([8.45, 0.4, 1]) opening("flat", 10.5, 6.9, depth = 3, fill = "shadow", sides = STONE);
    }
    for (x = [0, 13.3]) translate([x, 0, 0]) {
      material(STONE) { box([0, -0.2, -1], [3.6, 5, 10.8]); box([0.3, 0.1, 10.8], [3.3, 4, 12.6]); }
      band([[0, -0.2], [3.6, -0.2], [3.6, 5], [0, 5]], BASE, 0.3, 0.4);
      band([[0.3, 0.1], [3.3, 0.1], [3.3, 4], [0.3, 4]], 12.7, 0.15, 0.3);
      // a figure leaning on one arm, with its legs to one side
      material(STONE) translate([1.8, 2, 12.6]) mirror([x > 5 ? 1 : 0, 0, 0]) rotate(-30) {
        hull() { translate([0, 0, 0.5]) sphere(r = 0.65, $fn = 10); translate([-0.5, 0, 1.7]) sphere(r = 0.55, $fn = 10); }
        translate([-0.55, 0, 2.55]) sphere(r = 0.36, $fn = 10);
        hull() { translate([0.1, -0.1, 0.5]) sphere(r = 0.45, $fn = 8); translate([1.2, -0.2, 0.9]) sphere(r = 0.3, $fn = 8); }
        hull() { translate([1.2, -0.2, 0.9]) sphere(r = 0.3, $fn = 8); translate([1.9, -0.1, 0.2]) sphere(r = 0.2, $fn = 8); }
        hull() { translate([-0.9, 0, 1.9]) sphere(r = 0.24, $fn = 8); translate([-1.3, 0, 0.3]) sphere(r = 0.2, $fn = 8); }
      }
    }
    for (x = [5, 7.3, 9.6, 11.9]) translate([x, 1, 1]) column(6.9, 0.45, "doric", STONE, sides = 14);
    for (k = [0 : 4]) material(STONE) box([3.6, -1.6 + k * 0.32, -0.5], [13.3, 2, (k + 1) * 0.2]);
  }
  // Richmond Terrace: the same porch without the figures
  stand([-12.7, -84.5], [4.1, -84.8]) {
    openings() {
      material(STONE) box([0, 0.8, -1], [16.8, 5, BASE - 0.1]);
      translate([8.4, 0.8, 1]) opening("flat", 10, 6.9, depth = 2, fill = "grey-paint", sides = STONE);
    }
    material(STONE) for (x = [0, 13.7]) box([x, 0, -1], [x + 3.1, 5, BASE + 0.3]);
    for (x = [6.7, 10.1]) translate([x, 1.3, 1]) column(6.9, 0.5, "doric", STONE, sides = 14);
    for (k = [0 : 4]) material(STONE) box([3.1, -0.9 + k * 0.32, -0.5], [13.7, 2, (k + 1) * 0.2]);
  }
}

part("lower-blocks") {
  for (l = LINKS) {
    openings() {
      material(STONE) translate([0, 0, BASE - 0.5]) linear_extrude(PARAPET - BASE + 0.5) polygon([l[0], l[3], l[2], l[1]]);
      windows(l[1], l[0], 10, UPPER);
      windows(l[3], l[2], 10, UPPER);
    }
    // the storey set back behind the parapet
    translate([0, 0, 0]) {
      openings() {
        material(STONE) translate([0, 0, PARAPET - 0.5]) linear_extrude(ATTIC - PARAPET + 0.5) polygon([l[0] + [1.9, 0], l[3] - [2.2, 0], l[2] - [2.2, 0], l[1] + [1.9, 0]]);
        windows(l[1] + [1.9, 0], l[0] + [1.9, 0], 10, [[PARAPET + 0.9, 1.5, 1.2]]);
        windows(l[3] - [2.2, 0], l[2] - [2.2, 0], 10, [[PARAPET + 0.9, 1.5, 1.2]]);
      }
      material("lead") translate([0, 0, ATTIC - 0.2]) linear_extrude(0.25) polygon([l[0] + [1.6, 0], l[3] - [1.9, 0], l[2] - [1.9, 0], l[1] + [1.6, 0]]);
    }
    material(STONE) for (w = [[l[1], l[0]], [l[3], l[2]]]) stand(w[0], w[1]) { box([0, -0.35, PARAPET - 0.9], [long(w[0], w[1]), 0.1, PARAPET - 0.5]); }
    // the glass roofs over the courts
    material("glass-wall") translate([0, 0, ATTIC]) linear_extrude(MIDDLE - ATTIC) polygon([l[0] + [10.5, 0], l[3] - [10, 0], l[2] - [11, 0], l[1] + [10.5, 0]]);
  }
}

part("tall-blocks") {
  for (i = [0 : 3]) let (t = TALL[i], w0 = t[len(t) - 1], w1 = t[0], e = [[[27.5, -82.7], [29.8, -66]], [[33.4, -34.6], [35.3, -18.2]], [[38.7, 13], [40.7, 29.3]], [[44.3, 60.8], [45.9, 77.4]]][i]) {
    openings() {
      material(STONE) difference() {
        translate([0, 0, BASE - 0.5]) linear_extrude(EAVES - BASE + 0.4) polygon(t);
        // behind the columns
        if (i == 3) translate([0, 0, STRING + 0.3]) linear_extrude(EAVES - STRING - 1.4) polygon(concat(NORTH, [[-35, 77.4], [-17.6, 78], [1.5, 77.8], [22.9, 76.6], [37, 75.1]]) + [for (k = [0 : 9]) [0, k < 5 ? 0.3 : 0]]);
        if (i == 0) translate([0, 0, STRING + 0.3]) linear_extrude(EAVES - STRING - 1.4) polygon(concat(SOUTH, [[18.8, -78.2], [-4, -76.6], [-27, -77]]) - [for (k = [0 : 5]) [0, k < 3 ? 0.3 : 0]]);
      }
      windows(w0, w1, 3, HIGH, 2.6);
      windows(e[0], e[1], 3, HIGH, 2.6);
      if (i == 3) {
        for (k = [0 : 3]) windows(NORTH[k], NORTH[k + 1], 5, concat(UPPER, [[25.9, 1.5, 1.8]]), 0);
        for (q = [[[37, 75.1], [22.9, 76.6]], [[22.9, 76.6], [1.5, 77.8]], [[1.5, 77.8], [-17.6, 78]], [[-17.6, 78], [-35, 77.4]]]) windows(q[0], q[1], 5, [[29.6, 1.5, 2], [33.1, 1.5, 1.8]], 0);
      }
      if (i == 0) {
        for (k = [0 : 1]) windows(SOUTH[k], SOUTH[k + 1], 6, concat(UPPER, [[25.9, 1.5, 1.8]]), 0);
        for (q = [[[-27, -77], [-4, -76.6]], [[-4, -76.6], [18.8, -78.2]]]) windows(q[0], q[1], 6, [[29.6, 1.5, 2], [33.1, 1.5, 1.8]], 0);
      }
    }
    band(t, STRING, 0.25, 0.7); band(t, STRING + 0.1, 0.3, 0.14, "verdigris");
    band(t, EAVES, 0.9, 0.35); band(t, EAVES - 0.35, 0.5, 0.35);
    // hoods under the windows of the top floor
    for (q = [[w0, w1], e]) stand(q[0], q[1]) for (k = [0 : 2]) translate([2.6 + (k + 0.5) * (long(q[0], q[1]) - 5.2) / 3, 0, 32.4]) pediment(2.1, 0.4, "triangular", STONE, out = 0.3);
    // the low roof, with a gable to each end
    let (a = (w0 + w1) / 2, b = (e[0] + e[1]) / 2, m = (t[floor(len(t) / 2) - 3] + t[len(t) - 4]) / 2) {
      material("verdigris") hull() {
        translate([0, 0, EAVES - 0.05]) linear_extrude(0.1) offset(delta = 0.8) polygon(t);
        translate([a[0] + 0.2, a[1], RIDGE - 0.1]) cube([0.1, 0.1, 0.1]); translate([b[0] - 0.3, b[1], RIDGE - 0.1]) cube([0.1, 0.1, 0.1]);
      }
      // the walls of the gables, standing a little in front of the roof
      for (q = [[w0, w1], e]) stand(q[0], q[1]) translate([long(q[0], q[1]) / 2, -0.55, EAVES]) pediment(long(q[0], q[1]) + 1.2, RIDGE - EAVES, "triangular", STONE, out = 0.35);
    }
    for (x = [-12, 12]) let (c = (w0 + w1 + e[0] + e[1]) / 4) material("white-paint") if (x < 0) translate([w0[0] + 9, (w0[1] + w1[1]) / 2, RIDGE - 0.5]) cylinder(r = 0.09, h = 8, $fn = 6);
  }
  for (k = [0 : 3]) columns(NORTH[k], NORTH[k + 1], 5);
  for (k = [0 : 1]) columns(SOUTH[k], SOUTH[k + 1], 6);
}
