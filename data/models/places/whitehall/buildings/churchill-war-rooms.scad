use <openheritage-1.scad>

// x runs east up the steps, and y north across them. Zero is at the pavement, by the corner of the Treasury. The outline of
// the entrance, the steps and the heights are from OpenStreetMap and the laser survey of 2020.
STONE = "portland-stone";
LANDING = 1.15; // between the two flights
STREET = 2.42; // King Charles Street, at the top

// The bronze shell, which is round at the end towards the park: [x, y], at its foot
SHELL = [[3.5, 1.5], [3.3, -1.7], [-1.7, -1.35], [-2.6, -0.8], [-3, -0.1], [-3.05, 0.6], [-2.7, 1.35], [-1.9, 1.85], [-0.5, 1.75]];
part("entrance") {
  openings() {
    material("brown-bronze") {
      hull() {
        translate([0, 0, -0.5]) linear_extrude(0.1) polygon(SHELL);
        translate([0, 0, 2.5]) linear_extrude(0.1) offset(delta = 0.12) polygon(SHELL);
        translate([0.25, 0.05, 3.75]) linear_extrude(0.05) scale([0.82, 0.62]) polygon(SHELL);
      }
    }
    translate([-3.03, 0.28, 0]) rotate([0, 0, -90]) opening("flat", 1.5, 2.3, depth = 0.45, fill = "window-glass", sides = "brown-bronze");
  }
  // the name over the door
  translate([-3.22, 0.28, 0]) rotate([0, 0, -90]) { letters("CHURCHILL", 0.15, 2.72, "gilding"); letters("WAR ROOMS", 0.15, 2.46, "gilding"); }
  material("dark-timber") translate([-2.6, 0.28, 0]) box([-0.02, -0.03, 0], [0.02, 0.03, 2.3]);
}

// Letters made of straight strokes, each [from, to] on a grid 2 wide and 4 high, because OpenSCAD has no fonts here
function strokes(c) = c == "A" ? [[0,0,1,4],[1,4,2,0],[0.4,1.4,1.6,1.4]] : c == "C" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,0.6]]
  : c == "D" ? [[0,0,0,4],[0,4,1.2,4],[1.2,4,2,3],[2,3,2,1],[2,1,1.2,0],[1.2,0,0,0]] : c == "E" ? [[0,0,0,4],[0,4,1.7,4],[0,2.1,1.4,2.1],[0,0,1.7,0]]
  : c == "G" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,2,0.2],[2,0.2,2,1.8],[2,1.8,1.2,1.8]] : c == "H" ? [[0,0,0,4],[2,0,2,4],[0,2.1,2,2.1]]
  : c == "I" ? [[1,0,1,4]] : c == "L" ? [[0,4,0,0],[0,0,1.7,0]] : c == "M" ? [[0,0,0,4],[0,4,1,1.2],[1,1.2,2,4],[2,4,2,0]] : c == "N" ? [[0,0,0,4],[0,4,2,0],[2,0,2,4]]
  : c == "O" || c == "0" ? [[0.6,0,0,1],[0,1,0,3],[0,3,0.6,4],[0.6,4,1.4,4],[1.4,4,2,3],[2,3,2,1],[2,1,1.4,0],[1.4,0,0.6,0]] : c == "R" ? [[0,0,0,4],[0,4,1.4,4],[1.4,4,1.9,3.1],[1.9,3.1,1.4,2.1],[1.4,2.1,0,2.1],[1,2.1,2,0]]
  : c == "S" ? [[2,3.5,1.3,4],[1.3,4,0.4,4],[0.4,4,0,3.1],[0,3.1,0.4,2.3],[0.4,2.3,1.6,1.7],[1.6,1.7,2,0.9],[2,0.9,1.5,0],[1.5,0,0.5,0],[0.5,0,0,0.5]] : c == "T" ? [[1,0,1,4],[0,4,2,4]]
  : c == "U" ? [[0,4,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,1],[2,1,2,4]] : c == "W" ? [[0,4,0.5,0],[0.5,0,1,3],[1,3,1.5,0],[1.5,0,2,4]] : c == "X" ? [[0,0,2,4],[0,4,2,0]] : c == "V" ? [[0,4,1,0],[1,0,2,4]] : c == "1" ? [[1,0,1,4],[1,4,0.4,3.4]] : [];
module letters(words, high, z, paint, thick = 0.1) {
  one = high / 4;
  material(paint) for (n = [0 : len(words) - 1]) for (s = strokes(words[n]))
    bar([((n - len(words) / 2) * 2.9 + 0.45 + s[0]) * one, 0, z + s[1] * one], [((n - len(words) / 2) * 2.9 + 0.45 + s[2]) * one, 0, z + s[3] * one], high * thick);
}

// A stone balustrade that climbs beside the steps, with a pier at each end
module side(y) {
  material(STONE) {
    for (p = [[-4.6, 2.35, 0], [4.2, 2.4, STREET]]) { box([p[0] - 0.6, y - 0.6, -0.6], [p[0] + 0.6, y + 0.6, p[2] + 1.65]); box([p[0] - 0.72, y - 0.72, p[2] + 1.65], [p[0] + 0.72, y + 0.72, p[2] + 1.85]); }
    for (r = [[-4, 0, -1.9, LANDING], [-1.9, LANDING, 0.7, LANDING], [0.7, LANDING, 3.6, STREET]]) {
      hull() for (e = [[r[0], r[1]], [r[2], r[3]]]) box([e[0], y - 0.4, e[1] - 1.5], [e[0] + 0.02, y + 0.4, e[1] + 0.3]);
      hull() for (e = [[r[0], r[1]], [r[2], r[3]]]) box([e[0], y - 0.42, e[1] + 1.05], [e[0] + 0.02, y + 0.42, e[1] + 1.3]);
    }
  }
  // pierced panels of leaves
  material("carved-stone") for (r = [[-4, 0, -1.9, LANDING], [-1.9, LANDING, 0.7, LANDING], [0.7, LANDING, 3.6, STREET]])
    hull() for (e = [[r[0], r[1]], [r[2], r[3]]]) box([e[0], y - 0.2, e[1] + 0.28], [e[0] + 0.02, y + 0.2, e[1] + 1.07]);
  for (p = [[-4.6, 1.85], [4.2, STREET + 1.85]]) translate([p[0], y, p[1]]) {
    material("black-iron") turned([[0.3, 0], [0.16, 0.25], [0.1, 0.5], [0.07, 1.5], [0.12, 1.6]], 8);
    material("glass") translate([0, 0, 1.6]) cylinder(r1 = 0.15, r2 = 0.28, h = 0.55, $fn = 6);
    material("black-iron") translate([0, 0, 2.15]) turned([[0.34, 0], [0.3, 0.07], [0.12, 0.3], [0, 0.55]], 6);
  }
}
part("steps") {
  material("granite") {
    for (k = [0 : 6]) box([-4.55 + k * 0.38, 2.6, -0.6], [6, 16.2, (k + 1) * LANDING / 7]);
    for (k = [0 : 7]) box([0.65 + k * 0.38, 2.6, 0], [6, 16.2, LANDING + (k + 1) * (STREET - LANDING) / 8]);
  }
  side(2.3);
  side(16.9);
}

// Robert Clive, in bronze, by John Tweed
module limb(points) for (k = [0 : len(points) - 2]) hull() for (p = [points[k], points[k + 1]]) translate([p[0], p[1], p[2]]) sphere(r = p[3], $fn = 10);
part("clive") translate([2.1, 10.1, LANDING]) {
  material("grey-sandstone") {
    box([-1.35, -1.35, -0.3], [1.35, 1.35, 0.95]);
    hull() { box([-1.3, -1.3, 0.95], [1.3, 1.3, 1]); box([-1, -1, 1.35], [1, 1, 1.4]); }
    hull() { box([-0.9, -0.9, 1.4], [0.9, 0.9, 1.45]); box([-0.72, -0.72, 3.45], [0.72, 0.72, 3.5]); }
    box([-0.85, -0.85, 3.5], [0.85, 0.85, 3.7]);
    box([-0.68, -0.68, 3.7], [0.68, 0.68, 3.95]);
  }
  translate([-0.86, 0, 0]) rotate([0, 0, -90]) letters("CLIVE", 0.26, 2.75, "worn-grey-stone");
  // he faces the park
  material("dark-bronze") translate([0, 0, 3.95]) rotate([0, 0, -90]) {
    box([-0.45, -0.4, 0], [0.45, 0.4, 0.08]);
    limb([[-0.14, 0, 0.1, 0.1], [-0.13, 0, 0.6, 0.11], [-0.1, 0, 1.1, 0.15]]);
    limb([[0.17, -0.12, 0.1, 0.1], [0.16, -0.06, 0.6, 0.11], [0.1, 0, 1.1, 0.15]]);
    hull() { translate([0, 0.03, 0.72]) scale([1.05, 0.85, 0.3]) sphere(r = 0.32, $fn = 12); translate([0, 0.02, 1.25]) scale([0.9, 0.65, 0.5]) sphere(r = 0.28, $fn = 12); }
    hull() { translate([0, 0.02, 1.25]) scale([0.9, 0.65, 0.5]) sphere(r = 0.27, $fn = 12); translate([0, 0, 1.75]) scale([1.15, 0.65, 0.5]) sphere(r = 0.27, $fn = 12); }
    limb([[0, 0, 1.8, 0.1], [0, -0.02, 2, 0.08]]);
    translate([0, -0.03, 2.12]) scale([0.85, 1, 1.2]) sphere(r = 0.135, $fn = 12);
    translate([0, 0.1, 2.06]) sphere(r = 0.09, $fn = 8);
    limb([[-0.3, 0, 1.72, 0.1], [-0.42, 0, 1.35, 0.08], [-0.28, -0.2, 1.15, 0.065]]);
    limb([[0.3, 0, 1.72, 0.1], [0.44, 0, 1.38, 0.08], [0.42, -0.2, 1.05, 0.065]]);
    bar([0.42, -0.22, 1.1], [0.36, -0.24, 0.08], 0.035);
    box([0.34, -0.25, 1], [0.5, -0.19, 1.04]);
  }
}
