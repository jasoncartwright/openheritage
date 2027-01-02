use <openheritage-1.scad>

// x runs back from Whitehall and y runs north along it, from the south corner of the front. The plan is from OpenStreetMap and
// the roof is from the laser surveys of 2018 and 2020. The front is read from photographs, and the back is a guess.
STONE = "portland-stone";
LOW = "dark-brown-brick"; // the lower floors are older and darker than the top
HIGH = "yellow-brick";
W = 19.8; D = 13; TOP = 18.1; JOIN = 13.1;
$fn = 12;
AT = [2.1, 5.3, 10.6, 15, 17.8]; // the middles of the windows, from the north end
module front() stand([0, W], [0, 0]) children();
module sashes(a, b, n, rows) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.1, fill = "sash-window", sides = "white-paint");
BACK = [[1, 1.3, 2.4], [6, 1.3, 2.8], [10.6, 1.3, 1.9], [15.3, 1.25, 1.3]];
part("house") {
  openings() {
    union() { material(LOW) box([0, 0, -1], [D, W, JOIN]); material(HIGH) box([0, 0, JOIN], [D, W, TOP]); }
    front() for (k = [0 : 4]) translate([AT[k], 0, 0]) {
      if (k != 2) { translate([0, 0, 1.1]) opening("flat", 1.45, 2.7, depth = 0.1, fill = "sash-window", sides = "white-paint"); translate([0, 0, 5.9]) opening("flat", 1.45, 3, depth = 0.1, fill = "sash-window", sides = "white-paint"); }
      else { translate([0, 0, 0.6]) opening("round", 1.5, 3.3, depth = 0.4, fill = "door", sides = STONE); translate([0, 0, 5.9]) opening("flat", 1.5, 2.9, depth = 0.1, fill = "sash-window", sides = "white-paint"); }
      translate([0, 0, 10.9]) opening("flat", 1.4, 2.1, depth = 0.1, fill = "sash-window", sides = "white-paint");
      translate([0, 0, 15.3]) opening("flat", 1.35, 1.45, depth = 0.1, fill = "sash-window", sides = "white-paint");
    }
    sashes([0, 0], [D, 0], 4, BACK); sashes([D, 0], [D, W], 6, BACK);
  }
  front() {
    for (k = [0 : 4], r = [[1.1, 1.45, 2.7], [5.9, 1.45, 3], [10.9, 1.4, 2.1], [15.3, 1.35, 1.45]]) if (k != 2 || r[0] > 15) translate([AT[k], 0, r[0]]) material("white-paint") {
      for (s = [-1, 1]) box([s * (r[1] / 2 + 0.07) - 0.07, -0.05, 0], [s * (r[1] / 2 + 0.07) + 0.07, 0.05, r[2] + 0.12]); box([-r[1] / 2, -0.05, r[2]], [r[1] / 2, 0.05, r[2] + 0.12]); box([-r[1] / 2 - 0.2, -0.12, -0.16], [r[1] / 2 + 0.2, 0.05, 0]); }
    // the porch, and the window in three parts over it
    translate([AT[2], 0, 0]) {
      material(STONE) { difference() { box([-1.9, -0.45, -0.5], [1.9, 0.05, 4.4]); translate([0, 0, 0.6]) slab(0.2, 0.6) arch("round", 1.5, 3.3); for (s = [-1, 1]) box([s * 1.25 - 0.2, -0.6, 1.4], [s * 1.25 + 0.2, -0.3, 3.3]); } box([-2.2, -0.75, 4.4], [2.2, 0.05, 4.8]); }
      for (s = [-1, 1], x = [0.9, 1.65]) translate([s * x, -0.6, 0.4]) column(3.4, 0.12, "ionic", STONE, sides = 10);
      for (q = [0 : 3]) material("york-stone") box([-1.3, -2.1 + q * 0.4, -0.5], [1.3, 0, 0.15 + q * 0.15]);
      translate([0, -0.1, 5]) balustrade([[-1.7, 0], [1.7, 0]], 0.85, STONE, pier = 3.4, gap = 0.3);
      for (x = [-1.75, -0.95, 0.95, 1.75]) translate([x, -0.12, 5.9]) pilaster(0.3, 2.9, "ionic", STONE, 0.15);
      for (s = [-1, 1]) { material("sash-window") translate([s * 1.35 - 0.24, -0.08, 5.95]) cube([0.48, 0.1, 2.8]); material(STONE) box([s * 1.35 - 0.65, -0.35, 8.8], [s * 1.35 + 0.65, 0.05, 9.15]); }
      translate([0, 0, 8.9]) material("white-paint") slab(0.05, 0.12) arch("round", 1.9, 1.5);
      translate([0, 0, 8.9]) material(STONE) slab(0.05, 0.25) difference() { arch("round", 2.2, 1.65); arch("round", 1.7, 1.35); }
      material(STONE) { for (s = [-1, 1]) box([s * 0.95 - 0.22, -0.15, 10.6], [s * 0.95 + 0.22, 0.05, 13.2]); box([-1.3, -0.25, 13.1], [1.3, 0.05, 13.4]); }
    }
    material(STONE) for (z = [[4.9, 0.1, 0.35], [5.8, 0.1, 0.25]]) for (w = [[0, AT[2] - 1.9], [AT[2] + 1.9, W]]) box([w[0], -z[1], z[0] - z[2]], [w[1], 0.05, z[0]]);
    cornice([[0, 0], [W, 0]], 14.6, 0.5, 0.5, STONE, "brackets");
    cornice([[0, 0], [W, 0]], TOP + 0.1, 0.35, 0.35, STONE);
    railings([[0, -2.5], [AT[2] - 1.5, -2.5]], 1.4); railings([[AT[2] + 1.5, -2.5], [W, -2.5]], 1.4);
  }
  material("lead") box([0.2, 0.2, TOP - 0.1], [D - 0.1, W - 0.1, TOP + 0.15]);
  material("slate") hull() { box([1, 1, TOP], [D - 1, W - 1, TOP + 0.1]); box([5, 4, TOP + 1.1], [8, W - 4, TOP + 1.2]); }
  for (y = [7.6, 17]) translate([7, y, TOP]) chimney_stack([7, 1.1], 2.9, LOW, pots = 6);
}
