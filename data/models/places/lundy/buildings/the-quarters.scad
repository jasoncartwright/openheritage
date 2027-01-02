use <openheritage-1.scad>

// A very long wooden hut on low piers. x runs along it, to the north-east, where the last part bends towards the track.
// Measured on the 2024 laser survey. The windows are read from commons-124883255, taken from the tower of the church.
B = "silvered-timber";
R = "stone-slate";
F = "white-paint";
A = [-27.3, -4.3];
C = [30.6, 1.45];

module window(wide = 0.95) casement_window(wide, 1.15, lights = wide > 0.8 ? 2 : 1, panes = [1, 1], frame = F, sides = F, sill = F);
module range(long) {
  house([0, A[1]], [long, C[1]], 3.85, 5.33, B, R, overhang = 0.25, base = 0.75);
  material("shadow") box([0.15, A[1] + 0.15, -0.5], [long - 0.15, C[1] - 0.15, 0.78]);
  material("concrete") for (x = [0.3 : 2.4 : long]) for (y = [A[1], C[1] - 0.35]) box([x - 0.2, y, -0.5], [x + 0.2, y + 0.35, 0.76]);
}

openings() {
  translate([A[0], 0, 0]) range(C[0] - A[0]);
  for (x = [-26, -22.4, -18.6, -14.4, -10.6, -6.4, -2.4, 1.4, 5.6, 9.2, 13.2, 20, 23.4, 26.8]) translate([x, A[1], 1.9]) window();
  for (x = [-20.6, -12.4, -4.4, 3.4, 11.2, 21.6, 28.8]) translate([x, A[1], 2.15]) window(0.55);
  for (x = [-24, -20, -12, -8, 1, 10, 19, 28]) translate([x, C[1], 2.1]) rotate(180) window();
}
// The porch on the long front.
openings() {
  house([14.75, -8.3], [18.3, A[1] + 0.1], 3.95, 4.75, B, R, along = "y", overhang = 0.15, base = 0.4);
  translate([16.5, -8.3, 0.5]) opening("flat", 1, 2.1, fill = "grey-boards", sides = B, depth = 0.1);
}
// Small projections at the back.
for (x = [[-19, -16.3], [-4.5, -1.6], [3.1, 5.6], [12.8, 15.6], [22.6, 26.2]])
  lean_to([x[0], C[1] - 0.05], [x[1], C[1] + 1.25], 3.6, 3.95, B, R, up = "-y", base = 0);
// The bend at the north-eastern end.
translate([C[0] - 0.9, 0.2, 0]) rotate(-20) openings() {
  range(15.6);
  for (x = [2.6, 5.4, 8.2, 11, 13.8]) translate([x, A[1], 1.9]) window();
  for (x = [3, 11.5]) translate([x, C[1], 2.1]) rotate(180) window();
}
