// Nether Alderley Mill. Lengths are in metres. Zero is the grass at the foot of the front wall, but the heights below
// are counted from the path on top of the dam behind the mill, and everything is lifted by DAM at the end.
// x goes from the road up to the dam, and y along the ridge from the yard (y = 8) to the far end (y = 20.3).

use <openheritage-1.scad>

DAM = 6.4;  // from the survey's ground

// The roof, from planes fitted to the laser points of 2020. They agree with it to about 8 cm
RIDGE = [6.57, 3.92];
SLOPE = 0.8625;         // metres up for each metre back, on the side to the road
BACK = [9.75, 1.22];    // the edge above the dam
HIGH = [-1.78, -3.28];  // the edge over the doorway, where the roof stops short
LOW = [-3.9, -4.5];     // the edge where it comes nearly to the ground. Its last 2 metres are less steep
BEND = [-1.9, -3.36];
THICK = 0.2;            // judged from photographs

// Walls. The ends are the survey's edges of the roof, less what it hangs over
SOUTH = 8.0;
NORTH = 20.35;
STEP = 15.2;            // where the low part of the roof ends
FRONT_HIGH = -1.5;
FRONT_LOW = -3.6;
REAR = 9.45;
FOOT = -7;

// Doors and windows on the front were measured in two photographs, which agree to about 10 cm

module along(from, to) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) children();

module body(front, edge, bend) polygon([
  [front, FOOT], [REAR, FOOT], [REAR, BACK[1]], [RIDGE[0], RIDGE[1] - THICK],
  if (bend) [BEND[0], BEND[1] - THICK], [front, edge[1] - 0.02],
]);

module tiles(edge, bend) {
  top = concat([edge], bend ? [BEND] : [], [RIDGE], [BACK]);
  low = [for (i = [len(top) - 1:-1:0]) top[i] - [0, THICK * (i == 0 || i == len(top) - 1 ? 0.7 : 1.15)]];
  polygon(concat(top, low));
}

// A frame of timber and plaster in the top of a gable, seen from outside. `way` is 1 for the south end and -1 for the north
BEAM = 1.2;  // the underside of its long beam, measured in a photograph of the south end
module frame(way) {
  left = (BEAM + 0.25 - RIDGE[1]) / SLOPE;
  right = BACK[0] - RIDGE[0] - 0.35;
  inside = [[left + 0.1, BEAM + 0.2], [right, BEAM + 0.2], [0, RIDGE[1] - 0.25]];
  scale([way, 1, 1]) {
    material("old-plaster") slab(0.1, 0.03) polygon(inside);
    material("timber") {
      slab(0.1, 0.12) polygon([[left - 0.1, BEAM], [right + 0.15, BEAM], [right + 0.05, BEAM + 0.28], [left + 0.15, BEAM + 0.28]]);
      slab(0.1, 0.08) intersection() {
        polygon(inside);
        union() {
          translate([-0.1, BEAM]) square([0.2, 3]);
          for (foot = [-0.7, 0.2, 1.1, 2.0]) for (side = [-1, 1]) intersection() {
            translate([side > 0 ? 0 : -4, 0]) square([4, 5]);
            translate([side * foot, BEAM + 0.2]) rotate(-side * 42) translate([-0.08, -0.5]) square([0.16, 4]);
          }
        }
      }
    }
  }
  // The boards under the edge of the tiles
  material("dark-timber") scale([way, 1, 1]) slab(0.05, 0.16) {
    polygon([[0, 3.75], [0, 3.5], [-8.25, 3.5 - 8.25 * SLOPE], [-8.25, 3.75 - 8.25 * SLOPE]]);
    polygon([[0, 3.75], [3.1, 1.1], [3.1, 0.87], [0, 3.5]]);
  }
}

module boarded_door(width, height) {
  material("timber") slab(0.08, 0) translate([-width / 2, 0]) square([width, height]);
  material("dark-timber") slab(0.08, 0.02) for (i = [1:5]) translate([-width / 2 + i * width / 6, 0]) square([0.02, height]);
}

translate([0, 0, DAM]) {
  // Walls
  openings() {
    union() {
      material("mixed-sandstone") along(SOUTH, NORTH) body(FRONT_HIGH, [0, -3.2], false);
      material("mixed-sandstone") along(SOUTH, STEP) body(FRONT_LOW, [0, -4.52], true);
    }
    // The doorway to the road, with its boarded door set back
    stand([FRONT_HIGH, NORTH], [FRONT_HIGH, STEP]) translate([NORTH - 19.1, 0, -4.95])
      opening("flat", 1.12, 1.45, depth = 0.45, fill = "black-boards", sides = "mixed-sandstone");
    // The brick panel that fills an old opening
    stand([FRONT_HIGH, NORTH], [FRONT_HIGH, STEP]) translate([NORTH - 16.2, 0, -6.6])
      opening("flat", 1.8, 2.45, depth = 0.18, fill = "old-red-brick", sides = "mixed-sandstone");
    // The low door
    stand([FRONT_LOW, STEP], [FRONT_LOW, SOUTH]) translate([STEP - 12.0, 0, -6.02])
      opening("flat", 1.15, 1.15, depth = 0.1, fill = "dark-timber", sides = "mixed-sandstone");
    // The visitors' way in, in the south end
    stand([0, SOUTH], [REAR, SOUTH]) translate([5.7, 0, -0.62])
      opening("flat", 0.9, 1.78, depth = 0.5, fill = "shadow", sides = "timber");
    // The north end: a cart door 1.86 m wide, an old mullioned window over it and a later window beside it.
    // The width and the kinds of window are from the building report. The rest is judged from photographs at a sharp angle
    stand([REAR, NORTH], [0, NORTH]) {
      translate([REAR - 5.72, 0, -3.5]) opening("flat", 1.86, 2.1, depth = 0.25, fill = "black-boards", sides = "mixed-sandstone");
      translate([REAR - 5.72, 0, -0.85]) mullioned_window(1.3, 1.2, lights = 2, stone = "weathered-sandstone", glass = "shadow");
      translate([REAR - 3.9, 0, -2.35]) opening("flat", 0.55, 1.35, depth = 0.2, fill = "window-glass", sides = "mixed-sandstone");
    }
    // The side to the dam: a small window of two lights, in the north half of a wider one that is blocked
    stand([REAR, SOUTH], [REAR, NORTH]) translate([2.9, 0, 0.45])
      mullioned_window(0.9, 0.55, lights = 2, stone = "timber", glass = "window-glass");
  }

  // Brick at the right-hand end of the low wall
  material("old-red-brick") box([FRONT_LOW - 0.02, SOUTH - 0.01, FOOT], [FRONT_LOW + 0.3, 10.35, -4.66]);

  // The pier beside the doorway, and the stone over the brick panel
  material("stained-grey-stone") box([FRONT_HIGH - 0.35, 17.55, FOOT], [FRONT_HIGH + 0.2, 18.2, -3.4]);
  material("weathered-sandstone") box([FRONT_HIGH - 0.05, 15.3, -4.15], [FRONT_HIGH + 0.2, 17.2, -3.82]);

  // Roof
  material("stone-slate") {
    along(STEP - 0.12, NORTH + 0.25) tiles(HIGH, false);
    along(SOUTH - 0.28, STEP) tiles(LOW, true);
  }
  material("lichened-stone") along(SOUTH - 0.28, NORTH + 0.25) translate(RIDGE) polygon([[-0.28, -0.2], [0, 0.07], [0.28, -0.2]]);

  // Gables
  stand([RIDGE[0], SOUTH], [RIDGE[0] + 1, SOUTH]) frame(1);
  stand([RIDGE[0], NORTH], [RIDGE[0] - 1, NORTH]) frame(-1);

  // The four louvred openings in the roof, each [x, y] where the laser points and the photographs both have it
  for (at = [[2.0, 16.75], [0.0, 13.95], [2.0, 11.25], [-1.42, 10.1]])
    translate([at[0], at[1], RIDGE[1] + (at[0] - RIDGE[0]) * SLOPE - 0.02]) rotate(-90) {
      dormer(1.05, 0.72, SLOPE, walls = "silvered-timber", roof = "stone-slate", kind = "sloping", rise = 0.3, overhang = 0.25)
        translate([0, 0, 0.1]) opening("flat", 0.8, 0.5, depth = 0.12, fill = "shadow", sides = "silvered-timber");
      material("silvered-timber") for (up = [0.17:0.11:0.55]) translate([-0.4, 0.02, up]) rotate([30, 0, 0]) cube([0.8, 0.09, 0.02]);
    }

  // Two old millstones that lean against the bank by the doorway, placed from two photographs
  for (at = [[-3.1, 20.9, 10], [-3.1, 18.95, -8]]) translate([at[0], at[1], -5.0]) rotate([0, 78, at[2]])
    material("carved-grey-stone") difference() {
      cylinder(r = 0.6, h = 0.24, center = true, $fn = 28);
      cube([0.24, 0.24, 1], center = true);
    }

  // Steps and a landing up to the doorway
  material("worn-flags") {
    box([-2.5, 18.4, FOOT], [FRONT_HIGH + 0.1, 19.9, -4.97]);
    box([-2.9, 18.6, FOOT], [-2.4, 20.3, -5.17]);
  }

  // The ground slopes up along the north wall, and is drawn here because the map keeps its own ground clear of the mill
  material("short-grass") translate([0, NORTH + 3.2, 0]) rotate([90, 0, 0]) linear_extrude(3.4)
    polygon([[-1.5, FOOT], [6.75, FOOT], [6.75, -3.75], [4.5, -4.15], [1.5, -4.75], [-1.5, -5.25]]);
}
