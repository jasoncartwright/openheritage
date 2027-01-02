use <openheritage-1.scad>

// The front to Horse Guards Parade is on the west; x runs east and y north. The plan is from OpenStreetMap and the roofs are
// from the laser surveys of 2018 and 2020. Little of the house can be seen in open photographs, so its windows are a guess.
STONE = "portland-stone";
BRICK = "yellow-brick";
$fn = 12;
ROWS = [[1, 1.25, 2.3], [4.9, 1.3, 3.1], [10, 1.25, 2.2], [14, 1.2, 1.4]];
module sashes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.12, fill = "sash-window", sides = BRICK);
part("house") {
  openings() {
    material(BRICK) { box([1.6, 79.8, -1], [24, 103, 17]); box([1.2, 102, -1], [24, 106, 16]); }
    sashes([1.6, 103], [1.6, 79.8], 7); sashes([1.6, 79.8], [24, 79.8], 6); sashes([24, 79.8], [24, 103], 6);
  }
  material(STONE) { for (z = [4.4, 9.3]) box([1.5, 79.7, z - 0.25], [24.1, 103.1, z]); box([1.3, 79.5, 16.2], [24.3, 103.3, 16.5]); box([1.45, 79.65, 16.9], [24.15, 103.15, 17.1]); }
  material("slate") hull() { box([2.1, 80.3, 17], [23.5, 105, 17.1]); box([7, 86, 19.8], [18, 99, 19.9]); }
  for (c = [[5, 82, 0], [5, 100, 0], [20, 82, 0], [20, 100, 0]]) translate([c[0], c[1], 16.9]) chimney_stack([2.6, 1.1], 4.4, BRICK, pots = 4);
  // the wall and the low buildings on the side of Whitehall
  material("brown-brick") { box([24, 97.5, -1], [40.8, 105, 4]); box([24, 79.9, -1], [31.8, 86.4, 3.6]); box([40.3, 80, -1], [40.9, 105, 4.3]); }
  material(STONE) box([40.2, 80, 4.3], [41, 105, 4.5]);
  material("lead") { box([24, 97.5, 4], [40.3, 105, 4.15]); box([24, 79.9, 3.6], [31.9, 86.5, 3.75]); }
}
