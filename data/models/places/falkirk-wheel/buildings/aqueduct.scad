use <openheritage-1.scad>

// The axes and the zero are the wheel's: y runs along the canal, away from the tunnel.

AXLE = 11.77;                // height of the wheel's axle above the quay (laser survey of 2021)
DECK = AXLE + 11.83;         // the walkways (survey)
WATER = -0.35;               // below the walkways (survey)
FIRST = -45.73;              // middle of the first pier (survey)
STEP = 26.02;                // from one pier to the next (survey)
RING = 5.86;                 // outer radius of the rings (survey)
INNER = 5.15;                // their inner radius (photographs)
WIDE = 1.6;                  // how wide a ring is along the canal (survey)
DEEP = 3.35;                 // from the walkway to the underside (photographs)
NORTH = -20.85;              // the back of the tower beside the wheel
SOUTH = -126;

// Half the width of a pier at heights measured from the axle (survey)
SIDES = [[-17, 9.2], [-11.8, 6.9], [-11, 6.45], [-10, 5.85], [-9, 5.3], [-7.5, 4.5], [-6, 3.88], [-4, 3.38], [-2, 3.08],
  [0, 3], [2, 3.1], [4, 3.42], [6, 3.95], [8, 4.65], [9.5, 5.2], [10.6, 5.72], [11.83, 5.86]];
FEET = [-12.6, -11.4, -6, -1];  // where to stop, below the ground at each pier

module along(from, to) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) children();

module sides(from, to, grow = 0) intersection() {
  polygon(concat([for (p = SIDES) [p[1] + grow, p[0]]], [for (i = [len(SIDES) - 1:-1:0]) [-SIDES[i][1] - grow, SIDES[i][0]]]));
  translate([-12, from]) square([24, to - from]);
}

part("piers") for (i = [0:3]) translate([0, FIRST - i * STEP, AXLE]) {
  // a pier is a little thicker at its foot, as OpenStreetMap has them
  material("concrete") intersection() {
    along(-2, 2) difference() {
      union() { sides(FEET[i], 11.83); translate([0, 11.83]) circle(RING, $fn = 64); }
      translate([0, 11.83]) circle(INNER, $fn = 56);
    }
    translate([-10, 0, 0]) rotate([90, 0, 90]) linear_extrude(20)
      polygon([[-1.25, -18], [1.25, -18], [WIDE / 2, 4], [WIDE / 2, 20], [-WIDE / 2, 20], [-WIDE / 2, 4]]);
  }
  // the joints between the lifts of concrete
  material("weathered-concrete") for (z = [-8.8:3.2:5]) if (z > FEET[i])
    let (t = WIDE / 2 + (4 - z) * 0.45 / 22 + 0.012) along(-t, t) sides(z, z + 0.05, 0.012);
}

part("trough") translate([0, 0, DECK]) {
  material("concrete") along(SOUTH, NORTH) polygon([[-5.6, 0.1], [-5.6, -0.65], [-5.25, -0.8], [-4.7, -DEEP], [4.7, -DEEP],
    [5.25, -0.8], [5.6, -0.65], [5.6, 0.1], [4, 0.1], [4, -2.2], [-4, -2.2], [-4, 0.1]]);
  material("worn-tarmac") for (q = [-1, 1]) translate([q * 4.75 - 0.6, SOUTH, 0.05]) cube([1.2, NORTH - SOUTH, 0.07]);
  material("still-water") translate([-4.05, SOUTH, -2.3]) cube([8.1, NORTH - SOUTH, 2.3 + WATER]);
  material("black-iron") for (q = [-1, 1], k = [0:12]) translate([q * 4.25, NORTH - 4 - k * 8, 0.1]) cylinder(r = 0.14, h = 0.35, $fn = 8);
}

part("railings") translate([0, 0, DECK]) material("lead") for (q = [-1, 1], i = [0:3]) {
  top = i == 0 ? NORTH : FIRST - (i - 1) * STEP - WIDE / 2;
  low = FIRST - i * STEP + WIDE / 2;
  for (z = [0.3, 0.5, 0.7, 0.9, 1.1]) translate([q * 5.55 - 0.02, low, z]) cube([0.04, top - low, 0.04]);
  n = round((top - low) / 1.88);
  for (k = [0:n - 1]) translate([q * 5.63 - 0.11, low + (k + 0.5) * (top - low) / n, 0]) rotate([90, 0, 0]) linear_extrude(0.08)
    polygon([[0, -0.6], [0.22, -0.6], [0.22, 1.1], [0.11 - q * 0.06, 1.4], [0, 1.1]]);
}
