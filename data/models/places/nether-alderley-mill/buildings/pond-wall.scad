// The path on the dam, and the stone wall between it and the mill pond. Lengths are in metres.
// It has the same zero and the same turn as mill.scad, and heights below are counted from the path on the dam, as there.

use <openheritage-1.scad>

DAM = 6.4;
TOP = 0.92;  // the survey has 0.8 to 1.0 all the way along
BED = -7;
THICK = 0.6;
// The middle of the wall, where the survey's points on top of it are
LINE = [[13.1, -3.5], [13.07, 0.1], [13.0, 9], [12.75, 15], [12.55, 21], [12.3, 30], [12.35, 35]];

module run(a, b, from, to, thick) translate([a[0], a[1], 0]) rotate(atan2(b[1] - a[1], b[0] - a[0]))
  box([-0.02, -thick / 2, from], [norm(b - a) + 0.02, thick / 2, to]);

translate([0, 0, DAM]) for (i = [0:len(LINE) - 2]) {
  material("stained-grey-stone") run(LINE[i], LINE[i + 1], BED, TOP - 0.12, THICK);
  material("lichened-coping") run(LINE[i], LINE[i + 1], TOP - 0.12, TOP, THICK + 0.1);
}

// Two sloping buttresses in the water, from the photograph of 2003. Their places along the wall are judged by eye
translate([0, 0, DAM]) material("stained-grey-stone") for (at = [[12.45, 25], [12.55, 20]])
  translate([at[0], at[1] + 0.45, 0]) rotate([90, 0, 0]) linear_extrude(0.9) polygon([[0, BED], [2, BED], [1.5, -0.3], [0.3, 0.55], [0, 0.55]]);

// The path along the top of the dam, which the survey found level all the way. North of the mill it has a grass edge
translate([0, 0, DAM]) for (i = [1:len(LINE) - 2]) let (a = LINE[i], b = LINE[i + 1]) {
  material("gravel") translate([0, 0, BED]) linear_extrude(0.27 - BED) polygon([[9.9, a[1]], a, b, [9.9, b[1]]]);
  if (i > 2) material("rough-turf") translate([0, b[1], 0]) rotate([90, 0, 0]) linear_extrude(b[1] - a[1]) polygon([[9.2, BED], [9.95, BED], [9.95, 0.25], [9.2, 0.02]]);
}
// Beyond the end of the wall the path runs down into the map's own ground
translate([0, 0, DAM]) material("gravel") translate([9.9, 35, 0]) rotate([90, 0, 90]) linear_extrude(2.4) polygon([[-0.02, BED], [4.5, BED], [4.5, -0.45], [-0.02, 0.27]]);
