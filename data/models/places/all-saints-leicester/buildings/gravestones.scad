use <openheritage-1.scad>

// The churchyard of All Saints: gravestones, a railed tomb, and the bed and steps by the south door. Zero and the axes are the
// church's. Each stone was placed by following a line from the camera to the ground of the laser survey, in Commons 39898984,
// 136094695, 136094653 and 139485572. Where two photographs show the same stone, its place is between the two.

// Each stone: x, y, the height of its foot, its height, its width, its top (0 flat, 1 round, 2 with shoulders, 3 pointed, 4 worn
// or broken), how many degrees it leans to the right as seen from the east, and how many it leans back
STONES = [
  [34.2, -6.9, 1.12, 1.38, 0.85, 2, 1, 3], [33.4, -6.1, 1.11, 1.4, 0.85, 4, -2, -2], [32.7, -5, 1.01, 1.33, 0.85, 2, 1, 5], [32.3, -3.9, 0.94, 1.05, 0.7, 3, -4, -3],
  [28.4, -5.5, 1.13, 0.85, 0.5, 1, 4, 6], [39.3, -2.7, 0.89, 0.95, 0.6, 3, 4, -5], [38.2, -1.2, 0.80, 1.2, 0.7, 3, 3, 4], [36, -3.5, 0.91, 0.42, 0.4, 1, -6, 9],
  [30.4, -2.2, 0.94, 0.8, 0.68, 0, 2, -7], [30.8, -0.9, 0.85, 1.42, 0.68, 2, -4, 3], [22.9, -1.2, 1.15, 1.2, 0.85, 0, -3, 8], [25.2, 0.1, 1.04, 1.16, 0.6, 1, 4, -6],
  [25.9, 0.9, 0.97, 1.5, 0.75, 3, 5, 4], [34.5, 0, 0.78, 0.88, 0.53, 4, 3, -8], [34.4, 0.65, 0.77, 1.09, 0.65, 2, -1, 4], [34.7, 1.3, 0.75, 0.76, 0.58, 4, 2, 7],
  [34.3, 2.1, 0.74, 0.95, 0.65, 2, 10, -3], [30.2, 3, 0.76, 0.93, 0.65, 0, 1, 2], [28.4, 6.1, 0.74, 0.8, 0.83, 4, 4, 22], [37.8, 3.9, 0.61, 0.42, 0.95, 0, -2, 3],
  [49.2, -5.8, 1.10, 1.33, 0.8, 1, -2, 3], [49.1, -6.7, 1.12, 1.33, 0.8, 2, 2, -4], [49.3, -7.6, 1.17, 1.42, 0.8, 2, 1, 2], [44.7, -10.3, 1.13, 1.2, 0.86, 2, -3, 5],
  [45.5, -11.7, 1.20, 1.04, 0.8, 2, -2, -6], [39.5, -14, 1.10, 1.18, 0.8, 2, -4, 6], [37.4, -13.8, 1.23, 0.95, 0.67, 2, -3, -5], [37.3, -14.8, 1.10, 1.1, 0.6, 2, -9, 4],
  [70.6, 7.7, 0.74, 1.3, 0.75, 0, -2, 3], [69.7, 6.1, 0.69, 1.28, 0.7, 1, 3, -4], [70.5, 5.5, 0.80, 1.15, 0.6, 1, -5, 2], [73.8, 6.7, 1.14, 1.15, 0.85, 1, 2, 6],
  [70.1, 12, 0.57, 1.3, 0.75, 2, -3, -2], [69.6, 11.1, 0.55, 1.35, 0.8, 1, 4, 5], [70.1, 14, 0.51, 1.35, 0.6, 1, -4, 3], [71.8, 12, 0.79, 1.2, 0.85, 1, -9, -5],
  [69.9, -4.4, 1.15, 0.78, 0.8, 1, 5, 8], [61.7, -2.4, 1.02, 1.31, 0.85, 2, -3, -4], [49.4, 12.9, 0.20, 1.19, 0.7, 1, 3, 5], [49.6, 11.8, 0.25, 1.17, 0.7, 2, -4, -3],
  [50.3, 12.8, 0.25, 1.13, 0.65, 1, 6, 4], [19.35, -3.9, 1.30, 1.22, 0.79, 0, 1, 9], [19.35, -4.75, 1.32, 0.58, 0.46, 0, -3, 12], [14.7, -11, 1.53, 0.85, 0.75, 1, 8, -5],
  [11.5, -12.4, 1.55, 0.8, 0.65, 1, -6, 6], [10.4, -11.4, 1.53, 1, 0.6, 0, -3, 3], [8, -14.4, 1.42, 0.85, 0.6, 0, -14, 5], [7.1, -14.9, 1.18, 0.8, 0.55, 1, -12, -6],
];
module gravestone(s, n) let (r = rands(0, 1, 4, n * 17 + 3), h = s[3], w = s[4])
  translate([s[0], s[1], s[2]]) rotate([0, 0, 90 + 16 * r[1] - 8]) rotate([-s[7], s[6], 0]) material(n % 11 == 0 ? "carved-grey-stone" : n % 5 == 1 ? "brown-granite" : "dark-sandstone") slab(0.04 + 0.02 * r[0], 0.045) headstone(w, h, s[5]);
module headstone(w, h, top) {
  ear = top == 0 ? 0 : top == 1 ? w * 0.42 : top == 3 ? w * 0.22 : w * 0.3;
  translate([-w / 2, -0.4]) square([w, h + 0.4 - ear]);
  translate([0, h - ear]) {
    if (top == 1) scale([w / 2, ear]) circle(1, $fn = 24);
    if (top == 2) { scale([w * 0.36, ear]) circle(1, $fn = 20); for (x = [-1, 1]) translate([x * w * 0.43, 0]) scale([w * 0.07, ear * 0.35]) circle(1, $fn = 10); }
    if (top == 3) polygon([[-w / 2, -0.01], [w / 2, -0.01], [w * 0.12, ear * 0.85], [0, ear], [-w * 0.12, ear * 0.85]]);
    if (top == 4) polygon([[-w / 2, -0.01], [w / 2, -0.01], [w / 2, ear * 0.3], [w * 0.38, ear * 0.2], [w * 0.28, ear * 0.75], [w * 0.05, ear], [-w * 0.1, ear * 0.8], [-w * 0.2, ear * 0.85], [-w * 0.33, ear * 0.35], [-w / 2, ear * 0.45]]);
  }
}
part("gravestones") for (i = [0 : len(STONES) - 1]) gravestone(STONES[i], i);

// The railed tomb by the chancel. The survey has its top here, and its shape is from Commons 139485572 and 136094695
part("tomb") translate([25.5, -8.5, 1.42]) rotate(20) {
  // the paving round it, and the mossy kerb that the railings stand on
  material("dark-sandstone") box([-1.95, -1.3, -0.5], [1.95, 1.3, 0.06]);
  material("lichened-stone") difference() { box([-1.55, -0.93, -0.1], [1.55, 0.93, 0.2]); box([-1.28, -0.66, 0.14], [1.28, 0.66, 1]); }
  // the chest, with a moulded foot and a carved scroll at each corner
  material("weathered-sandstone") {
    box([-0.8, -0.34, 0.1], [0.9, 0.42, 1.0]); box([-1.0, -0.52, 0.1], [1.0, 0.52, 0.28]); box([-0.95, -0.47, 0.25], [0.95, 0.47, 0.36]);
    for (x = [-1, 1], y = [-1, 1]) translate([x * 0.74, y * 0.34, 0]) rotate(atan2(y, x)) scroll();
    // a raised frame round each tablet
    for (y = [-0.38, 0.34]) difference() { box([-0.48, y, 0.36], [0.48, y + 0.04, 0.95]); box([-0.4, y - 1, 0.42], [0.4, y + 1, 0.9]); }
    for (x = [-0.84, 0.8]) difference() { box([x, -0.22, 0.36], [x + 0.04, 0.22, 0.97]); box([x - 1, -0.16, 0.42], [x + 1, 0.16, 0.92]); }
  }
  material("dark-slate") { box([-0.4, -0.36, 0.42], [0.4, 0.36, 0.9]); box([-0.82, -0.16, 0.42], [0.82, 0.16, 0.92]); }
  // a moulded slab on top
  material("dark-sandstone") { box([-1.02, -0.55, 0.98], [1.02, 0.55, 1.04]); hull() { box([-1.15, -0.68, 1.05], [1.15, 0.68, 1.1]); box([-1.04, -0.57, 1.1], [1.04, 0.57, 1.17]); } }
  // railings with small pointed arches under the top rail, and taller posts at the corners
  R = [[-1.42, -0.8], [1.42, -0.8], [1.42, 0.8], [-1.42, 0.8], [-1.42, -0.8]];
  translate([0, 0, 0.18]) {
    railings(R, height = 0.68, gap = 0.15, post = 5, heads = "none");
    for (i = [0 : 3]) let (a = R[i], b = R[i + 1], n = round(norm(b - a) / 0.15), w = norm(b - a) / n) stand(a, b) for (k = [0 : n - 1]) material("black-iron") slab(0.008, 0.008) translate([(k + 0.5) * w, 0.53]) difference() { translate([-w / 2, 0]) square([w, 0.13]); translate([0, -0.03]) arch("pointed", w - 0.03, 0.14, 0.11, $fn = 6); }
    for (p = R) material("black-iron") translate([p[0], p[1], 0]) { cylinder(r = 0.03, h = 0.76, $fn = 8); translate([0, 0, 0.76]) cylinder(r1 = 0.05, r2 = 0.01, h = 0.16, $fn = 6); }
  }
}
module scroll() rotate([90, 0, 0]) linear_extrude(0.16, center = true) polygon([[0, 0.3], [0.08, 0.3], [0.1, 0.4], [0.05, 0.52], [0.06, 0.66], [0.13, 0.78], [0.14, 0.9], [0.08, 0.98], [0, 0.98]]);
