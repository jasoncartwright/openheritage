use <openheritage-1.scad>

// One storey, long from south to north, with its front to the east. Measured on the 2024 laser survey.
W = "granite-rubble";
T = "pale-granite";
A = [-4, -11.9];
B = [3.5, 13.6];
LONG = B[1] - A[1];

// How far along the front each window stands, as read from commons-153135529. The door is in the middle.
openings() {
  union() {
    material(W) box([A[0], A[1], -1], [B[0], B[1], 2.95]);
    material("slate") polyhedron(
      [[A[0]-0.1,A[1]-0.1,2.5],[B[0]-0.25,A[1]-0.1,2.5],[B[0]-0.25,B[1]+0.1,3],[A[0]-0.1,B[1]+0.1,3],
       [-0.25,A[1]+4,4.85],[-0.25,B[1]-3,4.85],[A[0]-0.1,A[1]+0.9,3],[B[0]-0.25,A[1]+0.9,3]],
      [[0,1,7,6],[6,7,2,3],[0,6,4],[6,3,5,4],[3,2,5],[2,7,4,5],[7,1,4],[1,0,4]]);
  }
  for (f = [0.12, 0.235, 0.765, 0.88]) translate([B[0], A[1] + f * LONG, 0.85]) rotate(90)
    sash_window(1, 1.4, panes = [3, 1], sides = T, sill = T);
  for (f = [0.355, 0.44, 0.56, 0.645]) translate([B[0], A[1] + f * LONG, 0.85]) rotate(90)
    sash_window(0.7, 1.4, panes = [2, 1], sides = T, sill = T);
  translate([B[0], A[1] + 0.5 * LONG, 0.1]) rotate(90) opening("flat", 0.95, 2.1, fill = "pale-sage-paint", sides = T, depth = 0.3);
}
// The pale stone over the windows, in two courses, and the edges of the roof.
material(T) box([B[0] - 0.3, A[1], 2.42], [B[0] + 0.05, B[1], 2.98]);
material(T) box([B[0] - 0.3, A[1], 2.9], [B[0] + 0.16, B[1] + 0.1, 3.05]);
material("lead") {
  bar([-0.25, A[1] + 4, 4.88], [-0.25, B[1] - 3, 4.88], 0.16);
  for (x = [A[0] - 0.05, B[0] - 0.3]) bar([x, B[1] + 0.05, 3.03], [-0.25, B[1] - 3, 4.9], 0.14);
}
material("white-paint") for (y = [B[1] + 0.06]) for (x = [B[0] - 0.5]) translate([x, y, 0]) cylinder(d = 0.09, h = 2.9, $fn = 8);
translate([0.15, 9.5, 4]) chimney_stack([0.95, 1.5], 2, stone = W, trim = T, cap = "slab", bands = [1.5], pots = 0);
translate([-0.5, -7, 4]) chimney_stack([2.2, 1], 1.95, stone = W, trim = T, cap = "slab", bands = [1.5], pots = 0);
