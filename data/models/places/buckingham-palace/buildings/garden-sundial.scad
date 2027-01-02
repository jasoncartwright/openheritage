// The sundial in the long grass: a twisted stone baluster with a bronze dial. Its size is a guess, from the photograph.
use <openheritage-1.scad>

material("portland-stone") {
  box([-0.35, -0.35, -0.5], [0.35, 0.35, 0.12]);
  turned([[0.16, 0.12], [0.24, 0.18], [0.27, 0.3], [0.25, 0.45], [0.17, 0.66], [0.125, 0.86], [0.125, 0.94], [0.15, 0.96], [0.12, 0.98],
    [0.11, 1.08], [0.15, 1.11], [0.13, 1.13], [0.24, 1.24], [0, 1.24]], sides = 20);
  // The flutes wind round it
  for (i = [0:9]) for (k = [0:5]) let (r = [0.265, 0.25, 0.22, 0.185, 0.155, 0.135, 0.125], z = [0.34, 0.44, 0.53, 0.62, 0.71, 0.8, 0.88])
    bar([r[k] * cos(i * 36 + k * 14), r[k] * sin(i * 36 + k * 14), z[k]], [r[k + 1] * cos(i * 36 + k * 14 + 14), r[k + 1] * sin(i * 36 + k * 14 + 14), z[k + 1]], 0.045);
  box([-0.27, -0.27, 1.24], [0.27, 0.27, 1.31]);
}
// The pointer rises to the north
material("dark-bronze") translate([0.006, 0, 1.31]) rotate([0, -90, 0]) linear_extrude(0.012) polygon([[0, -0.16], [0, 0.14], [0.24, 0.17]]);
