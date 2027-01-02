use <openheritage-1.scad>

// The Wullcomb, flats beside the churchyard. x is east and y is north, and the corners are those on OpenStreetMap. It was built
// after the laser survey, so the heights are from Commons 88754828 (the tall corner) and 159582268 (the side by the church).
TALL = 34.5;   // eleven storeys, with a high ground floor
STREET = 28;   // the wing along Vaughan Way
CHURCH = 25;   // the wing by the churchyard, in line over the church in the photograph
WEST = 19;     // the wing along Highcross Street
STOREY = 3;
WALLS = "faded-brick";

// A block with walls up to `high` and a flat roof behind a low parapet
module block(outline, high, walls, roof = "lead") {
  material(walls) translate([0, 0, -1]) linear_extrude(high + 1) polygon(outline);
  material(roof) translate([0, 0, high - 0.02]) linear_extrude(0.06) offset(delta = -0.35) polygon(outline);
}
// Rows of windows along a wall, seen from outside with `from` on the left. `first` is the sill of the lowest row
module rows(from, to, first, storeys, storey, bay, wide, high, pane = "window-glass", end = 1.2) stand(from, to) material(pane) slab(0.02, 0.05)
  let (n = floor((norm(to - from) - 2 * end) / bay), gap = (norm(to - from) - n * bay) / 2)
    for (i = [0 : n - 1], s = [0 : storeys - 1]) translate([gap + i * bay + (bay - wide) / 2, first + s * storey]) square([wide, high]);

part("main") {
  block([[0, 0], [13.2, 20], [-5.8, 21], [-23.8, 23.7], [-17.3, 11.3]], TALL, WALLS);
  block([[13.1, 19.9], [34.4, 52.3], [47.5, 72.2], [39.6, 87.3], [21.8, 68], [17.8, 62.2], [-5.8, 21]], STREET, WALLS);
  block([[39.6, 87.3], [26.4, 112.7], [-10.4, 93.7], [1.5, 77.7], [11.3, 84], [21.8, 68]], CHURCH, WALLS);
  block([[-49.6, 73.2], [-23.8, 23.7], [-5.8, 21], [-17.1, 41.8], [-13.7, 67.9], [1.5, 77.7], [-10.4, 93.7]], WEST, WALLS);
  // the short front of the tall corner, with its dark panel, and the long ones either side
  rows([-17.3, 11.3], [-7.5, 4.9], 6.2, 9, STOREY, 3.2, 1.5, 2.3);
  stand([-17.3, 11.3], [0, 0]) material("black-boards") slab(0.05, 0.08) translate([11.6, 5.2]) square([5.6, TALL - 6.4]);
  rows([0, 0], [13.2, 20], 6.2, 9, STOREY, 3, 1.5, 2.3);
  rows([13.2, 20], [47.5, 72.2], 5.2, 7, STOREY, 3, 1.5, 2.3);
  rows([39.6, 87.3], [26.4, 112.7], 4.4, 6, STOREY, 3, 1.5, 2.3);
  rows([26.4, 112.7], [-10.4, 93.7], 4.4, 6, STOREY, 3, 1.5, 2.3);
  rows([-10.4, 93.7], [-49.6, 73.2], 4.4, 4, STOREY, 3, 1.5, 2.3);
  rows([-49.6, 73.2], [-23.8, 23.7], 4.4, 5, STOREY, 3, 1.5, 2.3);
  rows([-23.8, 23.7], [-17.3, 11.3], 6.2, 9, STOREY, 3, 1.5, 2.3);
  // dark blue glass and a dark panel on the end wall by the footbridge
  stand([47.5, 72.2], [39.6, 87.3]) { material("black-boards") slab(0.05, 0.08) translate([1.5, 4]) square([7, STREET - 6]); material("blue-glass") slab(0.05, 0.08) translate([8.5, 4]) square([4.5, STREET - 6]); }
  // the courtyard, which is in no photograph
  rows([21.8, 68], [-5.8, 21], 4.4, 7, STOREY, 3, 1.5, 2.3);
  rows([-13.7, 67.9], [11.3, 84], 4.4, 4, STOREY, 3, 1.5, 2.3);
  rows([-17.1, 41.8], [-13.7, 67.9], 4.4, 4, STOREY, 3, 1.5, 2.3);
  rows([-5.8, 21], [-17.1, 41.8], 4.4, 4, STOREY, 3, 1.5, 2.3);
  // shops and entrances on the ground floor
  rows([-17.3, 11.3], [0, 0], 0.4, 1, 4, 5, 3.6, 4, end = 0.4);
  rows([0, 0], [47.5, 72.2], 0.4, 1, 4, 6, 3.6, 3.6);
}
