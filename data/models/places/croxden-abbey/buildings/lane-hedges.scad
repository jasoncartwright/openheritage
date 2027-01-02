// The clipped hedges on both sides of the lane, south-east of the abbey. Lengths are in metres. x is east and y is north, and heights
// are from 127 m above the sea. Their lines, heights and widths are from the laser survey of 2022.

use <openheritage-1.scad>

NORTH = [[-39.8, 23.6, 1.33], [-37, 21.3, 1.07], [-32, 19.5, 0.88], [-27, 17.4, 0.57], [-22, 16.6, 0.46], [-16.4, 14.7, 0.31], [-10, 14, 0.17]];
NORTH_EAST = [[-4.2, 12.7, 0.18], [1.3, 10.5, 0.06], [7.6, 7.3, 0.34], [13, 5.2, 0.68]];   // beyond a gate
SOUTH = [[-32.5, 7, 0.37], [-27, 6.5, 0.51], [-21, 5.8, 0.47], [-15.2, 4, 0.22], [-8.5, 1.6, 0.17], [-3, -0.5, -0.16], [2.2, -3.8, -0.14], [8, -7.1, -0.2], [13.6, -10.2, -0.13], [18.8, -13, -0.23], [23.9, -16.5, -0.3], [30.5, -21, -0.35], [36, -24, -0.26]];

hedge(NORTH, 1.7, 1.9, narrow = 0.15);
hedge(NORTH_EAST, 1.7, 2.1, narrow = 0.15);
hedge(SOUTH, 1.6, 1.9, narrow = 0.15);
