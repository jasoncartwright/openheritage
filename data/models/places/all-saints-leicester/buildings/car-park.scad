use <openheritage-1.scad>

// The car park on Vaughan Way, with the flats of The Loom along its west side, facing the churchyard. x is east and y is north.
// The corners are those on OpenStreetMap, the height is from the laser survey, and the rest from Commons 139485572 and 144595184.
TOP = 21.4;

// A block with walls up to `high` and a flat roof behind a low parapet
module block(outline, high, walls, roof = "lead") {
  material(walls) translate([0, 0, -1]) linear_extrude(high + 1) polygon(outline);
  material(roof) translate([0, 0, high - 0.02]) linear_extrude(0.06) offset(delta = -0.35) polygon(outline);
}
// Rows of windows along a wall, seen from outside with `from` on the left. `first` is the sill of the lowest row
module rows(from, to, first, storeys, storey, bay, wide, high, pane = "window-glass", end = 1.2) stand(from, to) material(pane) slab(0.02, 0.05)
  let (n = floor((norm(to - from) - 2 * end) / bay), gap = (norm(to - from) - n * bay) / 2)
    for (i = [0 : n - 1], s = [0 : storeys - 1]) translate([gap + i * bay + (bay - wide) / 2, first + s * storey]) square([wide, high]);

P = [[0, 0], [44.7, 48.4], [41.5, 55.8], [43.4, 62.4], [29.2, 96.1], [22.6, 99.2], [13.7, 117.3], [4.1, 136.9], [-1.5, 134.2], [-6.3, 136.7], [-32.6, 124.7], [-44.5, 119.2], [-46.1, 114.2], [-28.7, 71.9], [-7.8, 18.8]];
W = norm(P[13] - P[14]);
part("car-park") {
  block(P, TOP, "cladding");
  // the glass stair at the corner by the footbridge
  material("glass-wall") translate([0, 0, 0]) linear_extrude(TOP + 0.6) polygon([[-0.1, -0.3], [10, 10.7], [2, 18], [-7.9, 18.5]]);
}
part("the-loom") stand(P[13], P[14]) {
  material("white-render") slab(0.3, 0.25) square([W, 17.6]);
  material("window-glass") slab(0.3, 0.2) translate([0, 17.6]) square([W, 2]);
  material("concrete") slab(0.3, 0.4) translate([0, 19.6]) square([W, TOP - 19.4]);
  // balconies, a storey apart and moving along by half a bay from one to the next
  for (s = [0 : 5], i = [0 : 8]) let (x = 1.2 + i * 6.1 + (s % 2) * 3, z = 0.7 + s * 2.85) if (x + 2.6 < W) translate([x, 0, z]) {
    material("window-glass") slab(0, 0.28) square([2.6, 2.2]);
    translate([0, -0.9, 0]) material(["teal-paint", "deep-blue-paint", "pale-lime-paint"][(i * 2 + s) % 3]) cube([2.6, 0.06, 1]);
    translate([0, -0.9, -0.15]) material("concrete") cube([2.6, 1, 0.15]);
  }
}
