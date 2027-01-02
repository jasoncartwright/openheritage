use <openheritage-1.scad>

// Heights above the path. Scale from the front view by August Schwerdfeger,
// using an estimated 0.8 m for the door. The roof runs into the hillside.
DOOR = 0.80;
SPLIT = 1.01;
TOP = 1.68;
RIDGE = 2.21;
FASCIA = 2.35;
WOOD = "silvered-timber";
IRON = "dark-brick";  // oxide on the straps

module panel(x, y, z, width, depth, height) {
  translate([x - width / 2, y, z]) cube([width, depth, height]);
}

module leaf(bottom, top, boards) {
  for (i = [0 : len(boards) - 2])
    material(i == 1 ? "weathered-log" : (i==3 ? "timber" : WOOD))
      panel((boards[i] + boards[i + 1]) / 2, -0.006 * (i % 3), bottom,
            boards[i + 1] - boards[i] - 0.009, 0.085, top - bottom);
  for (z = [bottom + 0.13, top - 0.10]) {
    translate([0.417, -0.029, z]) rotate([0, z < 1.40 ? 5 : 1, 0]) {
      material(IRON) panel(-0.291, 0, 0, 0.632, 0.038, 0.054);
      for (x = [-0.55, -0.29, -0.04])
        material("black-iron") translate([x, 0.002, 0.027])
          rotate([90, 0, 0]) cylinder(r = 0.012, h = 0.012, $fn = 8);
    }
    material("black-iron") translate([0.426, -0.016, z - 0.013])
      cylinder(r = 0.031, h = 0.115, $fn = 10);
  }
  material("weathered-log") translate([-0.313, -0.04, bottom + (bottom < 0.1 ? 0.77 : 0.229)])
    rotate([0, bottom < 0.1 ? 7 : -3, 0]) panel(-0.035, 0, 0, 0.46, 0.058, 0.067);
  material("black-iron") panel(-0.312, -0.06, bottom + (bottom < 0.1 ? 0.729 : 0.181), 0.03, 0.069, 0.122);
}

translate([0, -1.176, 0]) {
  material("dark-timber") panel(0, 0.065, -0.26, 1.52, 1.45, 2.17);
  leaf(0.011, SPLIT - 0.01, [-DOOR/2, -0.24, -0.083, 0.175, 0.286, DOOR/2]);
  leaf(SPLIT + 0.016, TOP, [-DOOR/2, -0.23, 0, 0.16, 0.294, DOOR/2]);

  // A worn sill where the path falls away in front of the leaves.
  material("weathered-log") panel(0, -0.093, -0.235, 0.891, 0.361, 0.244);
  material("old-rubble") panel(0, -0.19, -0.416, 1.063, 0.267, 0.273);

  // Each side is patched differently. On the right a fan of short ends
  // supports the eaves. Longer vertical boards hang down on the left.
  material(WOOD) {
    for (side = [-1, 1]) panel(side * 0.49, 0.005, -0.53, 0.16, 0.21, 2.46);
    translate([0,-0.052,0]) slab(0.19)
      polygon([[-0.806,0.76],[-0.713,0.672],[-0.567,0.714],[-0.571,1.938],[-0.779,1.976]]);
    slab(0.184)
      polygon([[-0.914,1.324],[-0.784,1.17],[-0.767,1.958],[-0.927,1.979]]);
    for (j = [0 : 4]) translate([0.57, -0.016, 1.416 + j * 0.111])
      rotate([0, 1 + 2*j, 0]) panel(0.119 + j * 0.028, 0, 0, 0.239 + j * 0.056, 0.191, 0.101);
    slab(0.219, 0.081) polygon([[-0.81,1.817],[-0.38,1.8],[-0.208,1.762],[0,1.83],
                                [0.38,1.763],[0.714,1.73],[0.714,1.99],[0,2.089],[-0.81,2.03]]);
  }
  for (side = [-1, 1]) {
    for (j = [0 : 7])
      material(j % 3 == 1 ? "brown-rubble" : "old-rubble")
        panel(side * (0.772 + 0.027 * (j % 2)), 0.031 + 0.023 * (j % 3),
              -0.56 + j * 0.299, 0.421, 1.831, 0.306);
    // The lower stones bed into the bank and widen under the posts.
    material("brown-rubble") panel(side*0.781,0.048,-0.706,0.504,0.86,1.073);
    material("dark-timber") panel(side*0.604,0.017,-0.413,0.206,0.26,1.948);
    scale([side, 1, 1]) {
      material("weathered-log") translate([0, -0.131, 0])
        slab(2.14) polygon([[0,1.979],[FASCIA/2,1.743],[FASCIA/2,1.91],[0,RIDGE-0.03]]);
      material(WOOD) translate([0, -0.207, 0])
        slab(0.11) polygon([[0,1.997],[0.47,1.897],[FASCIA/2,side<0 ? 1.852 : 1.717],
                            [FASCIA/2,side<0 ? 2.036 : 1.921],[0.594,side<0 ? 2.08 : 2.061],[0,RIDGE]]);
      material("sea-turf") translate([0, -0.045, 0])
        slab(2.29) polygon([[0,2.146],[1.157,1.86],[1.13,2.045],[0.82,2.112],[0.55,2.19],[0,2.246]]);
    }
  }
}

// Lower end of the left latch and its short hanging chain.
for (i = [0 : 5])
  material("black-iron") translate([-0.474, -1.245, 0.763 - 0.029 * i])
    rotate([90, 0, i%2 == 0 ? 20 : 81]) scale([1, 1.42, 1])
      rotate_extrude(angle=360, $fn=9) translate([0.013, 0]) circle(r=0.0045, $fn=5);

// Splits along the grain, with short wedges left on the ends of the jambs.
for (p = [[-0.217,1.394,0.268],[0.12,0.04,0.24],[-0.361,0.24,0.197],
          [0.294,1.354,0.271],[-0.034,1.122,0.31],[0.255,0.57,0.29]])
  material("dark-timber") translate([p[0],-1.192,p[1]])
    slab(0.018) polygon([[0,0],[0.015,p[2]*0.25],[0.007,p[2]],[0.003,p[2]*0.55]]);
for (i=[0:2])
  translate([0.69+i*0.088,-1.185,1.48])
    material(WOOD) rotate([0,-5+i*3,0])
      slab(0.11) polygon([[-0.04,0.02],[-0.066,-0.375+i*0.095],[0.024,-0.299+i*0.105],[0.04,0.062]]);

// Turf runs over both shoulders, leaving the face of the doorway clear.
for (side=[-1,1]) scale([side,1,1]) {
  material("rough-turf") translate([0,-1.07,0]) slab(2.07)
    polygon([[0.75,-0.35],[1.74,-0.41],[1.51,0.96],[1.147,1.89],[0.995,1.844],[0.86,1.167]]);
  for (i=[0:4])
    material(i%2 ? "sea-turf" : "rough-turf")
      translate([0,-1.055-0.039*i,0]) slab(0.48)
        polygon([[0.823+i*0.043,0.247*i],[1.45-i*0.041,-0.083+i*0.248],
                 [1.35-i*0.033,0.311+0.241*i],[0.804+i*0.047,0.431+0.238*i]]);
}
