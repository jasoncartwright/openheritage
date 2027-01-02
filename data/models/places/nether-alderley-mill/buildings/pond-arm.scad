// The arm of the mill pond that runs along the dam north of the mill. Lengths are in metres, and zero is the water.
// It has the same turn as mill.scad. Its level is the lowest that the survey
// found on the pond beside it.

use <openheritage-1.scad>

AT = [15, 25];  // where zero is, in the axes of mill.scad

// It goes on under the path, where nobody sees it, so that the map keeps its ground out of the water beside the wall. The far shore is where the laser found ground again, and the trees that it found stand on it
material("still-water") translate([-AT[0], -AT[1], -0.3]) linear_extrude(0.3) polygon([
  [11, 10.7], [10.8, 21], [10.6, 30], [10.6, 34.4], [12.6, 34.6], [13.2, 40], [17.5, 40.3], [19.5, 37.5], [19, 33], [17, 30.5],
  [16.5, 27], [18, 24], [22.5, 20.5], [24, 17], [20.5, 14.5], [18.5, 11.5], [18.3, 9.3],
]);
