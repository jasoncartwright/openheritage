use <openheritage-1.scad>

// The John Lewis shop and the cinema at Highcross. x is east and y is north. The corners are those on OpenStreetMap, and the
// heights are from the laser survey. What they are made of is from Commons 57855772 and 148129895.
SHOP = 22.1;
SHOP_BASE = 5;
CINEMA = 27.8;
LOW = 22.8;                         // the roofs on two sides of the cinema, survey

// A block with walls up to `high` and a flat roof behind a low parapet
module block(outline, high, walls, roof = "lead") {
  material(walls) translate([0, 0, -1]) linear_extrude(high + 1) polygon(outline);
  material(roof) translate([0, 0, high - 0.02]) linear_extrude(0.06) offset(delta = -0.35) polygon(outline);
}
// Rows of windows along a wall, seen from outside with `from` on the left. `first` is the sill of the lowest row
module rows(from, to, first, storeys, storey, bay, wide, high, pane = "window-glass", end = 1.2) stand(from, to) material(pane) slab(0.02, 0.05)
  let (n = floor((norm(to - from) - 2 * end) / bay), gap = (norm(to - from) - n * bay) / 2)
    for (i = [0 : n - 1], s = [0 : storeys - 1]) translate([gap + i * bay + (bay - wide) / 2, first + s * storey]) square([wide, high]);

// The north and east sides are where the survey has them, 5 to 8 m inside the line on OpenStreetMap
J = [[0, 0], [32.6, -24.3], [48, -40], [51, -37], [61, -23], [70, -13], [78.5, 0], [93.5, 27], [45.5, 60], [37.2, 52.3], [19.5, 33.6]];
// The survey has the south wall here, 13 m north of OpenStreetMap's
C = [[0, 0], [-36, -61.9], [37, -62.4], [43.5, -55], [44, -42], [48, -40], [32.6, -24.3]];
// The tall part of it, which the survey shows to be narrower
TALL = [[-4.5, -9.5], [-27, -48], [-24.5, -52.5], [-14, -54.5], [-5, -61], [32, -61.5], [43.5, -55], [43.5, -41], [33, -33], [22, -27.5], [18, -21], [6, -14]];
part("shop") {
  block(J, SHOP - 0.4, "blue-grey-paint");
  // machine rooms on the roof, from the survey
  for (b = [[[42, 12], [54, 27]], [[51, 33], [63, 42]]]) material("cladding") box([b[0][0], b[0][1], SHOP - 1], [b[1][0], b[1][1], 25.2]);
  material("cladding") translate([0, 0, SHOP - 1]) linear_extrude(4.2) { polygon([[6, 6], [13, 13], [24, 7], [38, -5], [30, -7], [19, -5], [9, 1]]); polygon([[30, -17], [39, -18], [42, -27], [34, -29]]); polygon([[56, 31], [63, 24], [75, 34], [69, 40]]); }
  // the pattern printed on the glass
  material("aluminium-lattice") translate([0, 0, SHOP_BASE]) linear_extrude(SHOP - 0.4 - SHOP_BASE) difference() { offset(delta = 0.12) polygon(J); offset(delta = 0.06) polygon(J); }
  material("dark-slate") translate([0, 0, -1]) linear_extrude(SHOP_BASE + 1) offset(delta = 0.1) polygon(J);
}
part("cinema") {
  block(C, LOW, "aluminium");
  block(TALL, CINEMA - 0.3, "aluminium");
  material("dark-slate") translate([0, 0, -1]) linear_extrude(5.5) offset(delta = 0.1) polygon(C);
}
