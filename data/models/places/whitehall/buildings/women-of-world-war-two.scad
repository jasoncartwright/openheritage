use <openheritage-1.scad>

// x runs east and y north along the road. Zero is the middle of the block, at the level of the road.
// Its plan is from OpenStreetMap and its height, 6.7 metres, is written down. The clothes are placed from photographs.
METAL = "grey-paint";
WIDE = 1.75; LONG = 4.95; TOP = 6.7;

// Letters made of straight strokes, each [from, to] on a grid 2 wide and 4 high, because OpenSCAD has no fonts here
function strokes(c) = c == "A" ? [[0,0,1,4],[1,4,2,0],[0.4,1.4,1.6,1.4]] : c == "C" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,0.6]]
  : c == "D" ? [[0,0,0,4],[0,4,1.2,4],[1.2,4,2,3],[2,3,2,1],[2,1,1.2,0],[1.2,0,0,0]] : c == "E" ? [[0,0,0,4],[0,4,1.7,4],[0,2.1,1.4,2.1],[0,0,1.7,0]]
  : c == "F" ? [[0,0,0,4],[0,4,1.7,4],[0,2.1,1.4,2.1]] : c == "G" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,2,0.2],[2,0.2,2,1.8],[2,1.8,1.2,1.8]] : c == "H" ? [[0,0,0,4],[2,0,2,4],[0,2.1,2,2.1]]
  : c == "I" ? [[1,0,1,4]] : c == "L" ? [[0,4,0,0],[0,0,1.7,0]] : c == "M" ? [[0,0,0,4],[0,4,1,1.2],[1,1.2,2,4],[2,4,2,0]] : c == "N" ? [[0,0,0,4],[0,4,2,0],[2,0,2,4]]
  : c == "O" || c == "0" ? [[0.6,0,0,1],[0,1,0,3],[0,3,0.6,4],[0.6,4,1.4,4],[1.4,4,2,3],[2,3,2,1],[2,1,1.4,0],[1.4,0,0.6,0]] : c == "R" ? [[0,0,0,4],[0,4,1.4,4],[1.4,4,1.9,3.1],[1.9,3.1,1.4,2.1],[1.4,2.1,0,2.1],[1,2.1,2,0]]
  : c == "S" ? [[2,3.5,1.3,4],[1.3,4,0.4,4],[0.4,4,0,3.1],[0,3.1,0.4,2.3],[0.4,2.3,1.6,1.7],[1.6,1.7,2,0.9],[2,0.9,1.5,0],[1.5,0,0.5,0],[0.5,0,0,0.5]] : c == "T" ? [[1,0,1,4],[0,4,2,4]]
  : c == "U" ? [[0,4,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,1],[2,1,2,4]] : c == "W" ? [[0,4,0.5,0],[0.5,0,1,3],[1,3,1.5,0],[1.5,0,2,4]] : c == "X" ? [[0,0,2,4],[0,4,2,0]] : c == "V" ? [[0,4,1,0],[1,0,2,4]] : c == "1" ? [[1,0,1,4],[1,4,0.4,3.4]] : [];
module letters(words, high, z, paint, thick = 0.1) {
  one = high / 4;
  material(paint) for (n = [0 : len(words) - 1]) for (s = strokes(words[n]))
    bar([((n - len(words) / 2) * 2.9 + 0.45 + s[0]) * one, 0, z + s[1] * one], [((n - len(words) / 2) * 2.9 + 0.45 + s[2]) * one, 0, z + s[3] * one], high * thick);
}

module limb(points) for (k = [0 : len(points) - 2]) hull() for (p = [points[k], points[k + 1]]) translate([p[0], p[1], p[2]]) sphere(r = p[3], $fn = 7);
// A coat on its peg with a hat above it. `long` is how far it hangs, and `trousers` splits it into two legs
module clothes(long = 2.1, wide = 0.3, trousers = false, bag = 0) {
  translate([0, -0.17, 2.62]) scale([1, 0.85, 0.9]) sphere(r = 0.19, $fn = 10);
  translate([0, -0.2, 2.52]) scale([1.25, 1.1, 0.25]) sphere(r = 0.2, $fn = 10);
  hull() { translate([0, -0.12, 2.3]) scale([1, 0.6, 0.5]) sphere(r = wide * 0.85, $fn = 9); translate([0, -0.13, 1.5]) scale([1, 0.7, 0.5]) sphere(r = wide * 0.75, $fn = 9); }
  if (trousers) for (s = [-1, 1]) limb([[s * 0.1, -0.13, 1.5, 0.17], [s * 0.13, -0.16, 0.7, 0.14], [s * 0.12, -0.15, 2.75 - long - 0.3, 0.17]]);
  else hull() { translate([0, -0.13, 1.5]) scale([1, 0.7, 0.5]) sphere(r = wide * 0.75, $fn = 9); translate([0, -0.12, 2.75 - long]) scale([1, 0.55, 0.2]) sphere(r = wide * 1.05, $fn = 9); }
  for (s = [-1, 1]) limb([[s * wide * 0.85, -0.12, 2.2, 0.1], [s * wide * 1.15, -0.15, 1.6, 0.085], [s * wide * 0.95, -0.17, 1.1, 0.075]]);
  if (bag != 0) { bar([-bag * 0.2, -0.3, 2.3], [bag * 0.3, -0.33, 1.35], 0.04); translate([bag * 0.3, -0.33, 1.2]) box([-0.17, -0.08, -0.15], [0.17, 0.08, 0.13]); }
}
module bags() for (x = [-0.18, 0.2]) { bar([0, -0.06, 2.4], [x, -0.14, 1.4], 0.035); bar([0, -0.06, 2.4], [x * 2.2, -0.14, 1.4], 0.035); translate([x * 1.5, -0.14, 1.25]) box([-0.2, -0.1, -0.17], [0.2, 0.1, 0.17]); }
module long_side() {
  translate([-2.15, 0, 0]) clothes(2.5, 0.33);
  translate([-1.4, 0, 0]) clothes(2.3, 0.32, bag = 1);
  translate([-0.72, 0, 0]) bags();
  translate([0, 0, 0]) clothes(2, 0.26);
  translate([0.72, 0, 0]) clothes(2.75, 0.3, true, 1);
  translate([1.42, 0, 0]) clothes(2.5, 0.27, bag = -1);
  translate([2.12, 0, 0]) clothes(2.55, 0.32, true);
}
material("grey-sandstone") hull() { box([-1.6, -3.3, -0.4], [1.6, 3.3, 0.14]); box([-2, -2, -0.4], [2, 2, 0.14]); }
material(METAL) {
  box([-WIDE / 2, -LONG / 2, 0], [WIDE / 2, LONG / 2, TOP]);
  for (a = [90, -90]) rotate([0, 0, a]) translate([0, -WIDE / 2, 3.25]) long_side();
  for (a = [0, 180]) rotate([0, 0, a]) translate([0, -LONG / 2, 3.25]) { translate([-0.35, 0, 0]) clothes(2.5, 0.28, true); if (a == 0) translate([0.38, 0, 0]) clothes(2.3, 0.28, bag = 1); }
}
for (a = [90, -90]) rotate([0, 0, a]) translate([0, -WIDE / 2 - 0.01, 0]) letters("THE WOMEN OF WORLD WAR II", 0.27, 2.1, "gilding");
