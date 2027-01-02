use <openheritage-1.scad>

// The Novotel, and the Adagio hotel that joins it on the west. x is east and y is north, and the corners are those on
// OpenStreetMap. They were built after the laser survey, so the heights are from Commons 163442227 and 163422481.
MAIN = 27;     // nine storeys
UPPER = 33;    // the part that stands above, set back
ADAGIO = 20;
STOREY = 3;

// A block with walls up to `high` and a flat roof behind a low parapet
module block(outline, high, walls, roof = "lead") {
  material(walls) translate([0, 0, -1]) linear_extrude(high + 1) polygon(outline);
  material(roof) translate([0, 0, high - 0.02]) linear_extrude(0.06) offset(delta = -0.35) polygon(outline);
}
// Rows of windows along a wall, seen from outside with `from` on the left. `first` is the sill of the lowest row
module rows(from, to, first, storeys, storey, bay, wide, high, pane = "window-glass", end = 1.2) stand(from, to) material(pane) slab(0.02, 0.05)
  let (n = floor((norm(to - from) - 2 * end) / bay), gap = (norm(to - from) - n * bay) / 2)
    for (i = [0 : n - 1], s = [0 : storeys - 1]) translate([gap + i * bay + (bay - wide) / 2, first + s * storey]) square([wide, high]);

N = [[0, 0], [6.3, -12.3], [4, -19.3], [-2, -37.2], [3.6, -39.8], [17.7, -43.9], [27.6, -42.3], [33.2, -19.6], [18.3, 9.3]];
A = [[-39.5, -8], [-39.9, -25.4], [-33.3, -27.4], [-2, -37.2], [4, -19.3], [-25.8, -11.5], [-24.5, -7.3]];
part("novotel") {
  block(N, MAIN, "cladding");
  block([[7.5, -12], [6, -19], [1, -36], [17, -41], [25.5, -39.5], [30.5, -20], [22, -4]], UPPER, "cladding");
  // narrow upright strips of window, in three tiers
  for (w = [[N[5], N[6]], [N[6], N[7]], [N[7], N[8]], [N[8], N[0]], [N[0], N[1]]]) rows(w[0], w[1], 4.6, 3, 7.4, 2, 0.75, 6.7, "dark-slate", 0.6);
  material("dark-slate") translate([0, 0, 3.6]) linear_extrude(0.5) offset(delta = 0.06) polygon(N);
}
part("adagio") {
  block(A, ADAGIO, "aluminium");
  for (w = [[A[0], A[1]], [A[2], A[3]], [A[4], A[5]], [A[6], A[0]]]) rows(w[0], w[1], 4.2, 5, STOREY, 2.2, 0.8, 2.3, end = 0.6);
}
