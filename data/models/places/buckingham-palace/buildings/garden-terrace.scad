// The terrace along the garden front, in the axes of the palace: +y is towards the lawn.
// Its floor, its wall and its steps are where the laser survey of 2020 has them. The trim follows Commons 152362903 and 199085452.
use <openheritage-1.scad>
use <stone-urn.scad>

floor = 1.85;
wall = 91.3;     // face of the wall towards the lawn
half = 53.7;
steps = 8;       // half the width of the flight
foot = 0.35;     // the lawn

module both() { children(); mirror([1, 0, 0]) children(); }

// Gravel, with a paved way from the bow to the steps
material("buff-gravel") both() box([steps, 69.5, -1.2], [half, wall - 0.5, floor]);
material("paving") box([-steps, 69.5, -1.2], [steps, 90, floor + 0.02]);
both() material("paving") box([steps, wall - 3, floor - 0.1], [half, wall - 0.5, floor + 0.02]);

// Ten steps down to the lawn
material("portland-stone") for (i = [0:9]) box([-steps, 89.5, -1.2], [steps, 90 + i * 0.36, floor - i * 0.15]);

both() {
  // Rough-faced wall between a plinth and a band
  material("rock-faced-stone") box([steps + 0.9, wall - 0.5, -1.2], [half, wall, floor - 0.1]);
  material("ashlar") {
    box([steps + 0.9, wall - 0.5, -1.2], [half, wall + 0.1, foot + 0.2]);
    box([steps + 0.9, wall - 0.52, floor - 0.1], [half, wall + 0.08, floor + 0.12]);
    // Cheek walls of the steps
    box([steps, 89.5, -1.2], [steps + 0.9, wall + 0.1, floor + 0.12]);
    box([steps, wall, -1.2], [steps + 0.9, 93.6, 0.95]);
  }
  translate([steps + 1.3, wall - 0.25, floor + 0.12]) balustrade([[0, 0], [half - steps - 1.5, 0]], 0.95, "ashlar", 0.3, 7.25);
  translate([half - 0.25, 0, floor + 0.12]) material("ashlar") box([-0.25, 90.5, 0], [0.25, 91.3, 1.1]);
  // Urns on the piers
  for (i = [0:5]) translate([steps + 1.3 + i * (half - steps - 1.5) / 6, wall - 0.25, floor + 1.08]) scale(1.15) stone_urn();
  // Lamps beside the steps
  translate([steps + 0.45, 93.1, 0.95]) {
    material("black-iron") {
      turned([[0.3, 0], [0.3, 0.2], [0.16, 0.34], [0.2, 0.8], [0.09, 1], [0.06, 3.1], [0.14, 3.2], [0.06, 3.3], [0.3, 3.5]], 10);
      for (a = [0:60:300]) rotate(a) bar([0.3, 0, 3.5], [0.33, 0, 3.72], 0.03);
      translate([0, 0, 3.94]) turned([[0.33, 0], [0.24, 0.2], [0.1, 0.32], [0, 0.34]], 12);
    }
    material("glass") translate([0, 0, 3.5]) turned([[0.2, 0], [0.33, 0.25], [0.32, 0.44]], 12);
    material("gold-leaf") translate([0, 0, 4.34]) sphere(0.09, $fn = 8);
  }
  // Clipped box under the windows
  material("box-hedge") {
    box([29, 71.6, floor - 0.2], [46, 76.6, floor + 0.65]);
    box([steps + 1.6, wall + 0.5, -0.4], [half, wall + 1.5, foot + 0.55]);   // at the foot of the wall
    box([10, 71.2, floor - 0.2], [20.4, 72.8, floor + 0.65]);
  }
}
