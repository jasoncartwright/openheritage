use <openheritage-1.scad>

// x runs east to Whitehall and y north along it. The plan is from OpenStreetMap and the roofs are from the laser surveys of
// 2018 and 2020. Photographs of the screen next to it show the south end; the rest of the windows repeat those.
STONE = "portland-stone";
BRICK = "dark-red-brick";
$fn = 12;

// Measurements are from the corner of Horse Guards, and this brings them to the zero point
ZERO = [-35, -175, 0];
ROWS = [[5.6, 1.4, 2.3], [9, 1.3, 2], [12.2, 1.3, 2], [15.4, 1.3, 2], [18.6, 1.3, 1.9], [21.8, 1.3, 1.7]];
module sashes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.1, fill = "sash-window", sides = "white-paint");
LOW = [[30.9, 149], [41.6, 149], [40.9, 191.5], [28.4, 191], [28.4, 181.5], [24.4, 181], [24.4, 190.6], [11, 190], [10.8, 167.2], [30.9, 167.2]];
part("building") translate(ZERO) {
  openings() {
    union() {
      material(STONE) translate([0, 0, -1]) linear_extrude(5.9) polygon(LOW);
      material(BRICK) translate([0, 0, 4.9]) linear_extrude(19.2) polygon(LOW);
    }
    sashes(LOW[1], LOW[2], 12); sashes(LOW[0], LOW[1], 3); sashes(LOW[7], LOW[8], 6); sashes(LOW[2], LOW[3], 3); sashes(LOW[6], LOW[7], 4); sashes([30.9, 167.2], [30.9, 149], 4, [for (k = [4 : 5]) ROWS[k]]);
    stand(LOW[1], LOW[2]) for (k = [0 : 11]) translate([(k + 0.5) * 3.54, 0, 0.9]) opening("flat", 2, 2.8, depth = 0.3, fill = "sash-window", sides = STONE);
  }
  for (b = [[4.9, 0.25, 0.5], [21.1, 0.15, 0.3], [24.2, 0.5, 0.45]]) material(STONE) translate([0, 0, b[0] - b[2]]) linear_extrude(b[2]) difference() { offset(delta = b[1]) polygon(LOW); offset(delta = -0.2) polygon(LOW); }
  stand(LOW[1], LOW[2]) for (k = [0 : 11]) translate([(k + 0.5) * 3.54, 0, 7.9]) pediment(2.1, 0.5, "triangular", STONE, out = 0.2);
  // the storeys set back at the top
  openings() {
    material(BRICK) { box([29.9, 148.9, 24], [36, 190.5, 28.4]); box([11.2, 167.2, 24], [30, 180.9, 28]); box([11.2, 180.8, 24], [24.3, 189.8, 28]); }
    sashes([36, 148.9], [36, 190.5], 12, [[24.9, 1.3, 1.6]]); sashes([29.9, 148.9], [36, 148.9], 2, [[24.9, 1.3, 1.6]]); sashes([11.2, 189.8], [11.2, 167.2], 6, [[24.9, 1.3, 1.6]]);
  }
  material("lead") { translate([0, 0, 24]) linear_extrude(0.15) polygon(LOW); box([29.7, 148.7, 28.3], [36.2, 190.7, 28.5]); box([11, 167, 28], [30, 190, 28.2]); }
}
