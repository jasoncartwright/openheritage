// The Tribunal, on the High Street. Lengths are in metres. The front faces minus y, on to the street, and zero is at the foot of
// its middle, 20 m above the sea. Widths, heights, roofs and chimneys are from the laser survey of 2021. The front is measured
// from a photograph that was straightened to fit the survey, and the walls that only the courtyard sees are a guess.

use <openheritage-1.scad>

STONE = "caen-stone";
TRIM = "ashlar";
WORN = "weathered-stone";  // the mouldings that the rain has darkened
RUBBLE = "limestone-rubble";
PIERS = "stained-grey-stone";  // with blue lias in it
FOOT = "stained-rubble";
TILES = "clay-tile";
GLASS = "lattice-window";

LEFT = -3.5;
RIGHT = 3.95;
PIER = 3.25;  // from here to the right the front is rubble, older than the rest
TOP = 7.5;
EAVES = 7.04;  // behind the parapet, above a lead gutter
GUTTER = 0.85;
RIDGE = [3.45, 9.7];
BACK = [5.75, 6.9];  // the eaves of the front range on the courtyard side
BAY = [[-1.62, 0], [-1.2, -0.45], [0.95, -0.45], [1.35, 0]];
SHAFTS = [-1.85, -0.61, 0.6, 1.81, 3.04];  // the shafts between the windows downstairs

module bay_sides() for (i = [0 : 2]) stand(BAY[i], BAY[i + 1]) let ($long = norm(BAY[i + 1] - BAY[i]), $i = i) children();
module bay_plan(out = 0) polygon([BAY[0] - [out, 0], BAY[1] - [out / 2, out], BAY[2] + [out / 2, -out], BAY[3] + [out, 0], [1.35 + out, 0.2], [-1.62 - out, 0.2]]);

// A moulding along the front and round the bay. It hangs out most at the top, which slopes to shed the rain.
module string(from, to, bottom, top, out, round_bay = true) {
  hull() { box([from, -out * 0.5, bottom], [to, 0.1, top]); box([from, -out, (bottom + top) / 2], [to, 0.1, top - 0.03]); }
  if (round_bay) hull() {
    translate([0, 0, bottom]) linear_extrude(top - bottom) bay_plan(out * 0.5);
    translate([0, 0, (bottom + top) / 2]) linear_extrude((top - bottom) / 2 - 0.03) bay_plan(out);
  }
}

// A slope of pantiles, `wide` along x, from [y, z] to [y, z], on rolls that stand up from the roof.
module pantiles(x0, x1, low, high) {
  count = round((x1 - x0) / 0.3);
  step = (x1 - x0) / count;
  up = high - low;
  lift = 0.05 * [-up[1], up[0]] / norm(up) * sign(up[0]);
  material(TILES) for (i = [0 : count - 1]) hull() for (end = [low, high]) {
    translate([x0 + (i + 0.5) * step, end[0] + lift[0], end[1] + lift[1]]) cube([0.03, 0.01, 0.01], center = true);
    for (s = [-0.5, 0.5]) translate([x0 + (i + 0.5 + s * 0.96) * step, end[0] - lift[0], end[1] - lift[1]]) cube([0.01, 0.01, 0.01], center = true);
  }
}

// The range along the street, with the roof behind its parapet.
module front_range() {
  openings() {
    union() {
      material(STONE) {
        box([LEFT, 0, -0.5], [PIER, 0.4, TOP - 0.1]);
        translate([0, 0, 4]) linear_extrude(TOP - 4.1) bay_plan();
        hull() { translate([0, 0, 3.98]) linear_extrude(0.04) bay_plan(); box([-1.35, -0.1, 3.68], [1.1, 0.1, 3.72]); }
      }
      material(PIERS) box([PIER, -0.02, -0.5], [RIGHT, 0.4, 7]);
      material(STONE) box([PIER - 0.1, 0, 6.9], [3.7, 0.4, TOP - 0.1]);
      material(RUBBLE) {
        box([LEFT, 0.3, -0.5], [RIGHT, BACK[0], BACK[1] - 0.05]);
        for (x = [LEFT, RIGHT - 0.35]) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.35)
          polygon([[0.3, 6], [0.3, 6.5], [GUTTER, EAVES - 0.05], RIDGE - [0, 0.05], BACK - [0, 0.05], [BACK[0], 6]]);
      }
    }
    translate([-2.5, 0, 0.5]) opening("four-centred", 1.07, 2.12, depth = 0.35, fill = "black-boards", sides = TRIM, ring = TRIM, ring_width = 0.1, proud = 0.03, rise = 0.42);
    for (i = [0 : 3]) translate([(SHAFTS[i] + SHAFTS[i + 1]) / 2, 0, 1.66])
      mullioned_window(1.13, 1.82, lights = 2, head = "segmental", depth = 0.22, stone = TRIM, glass = GLASS, bar = 0.13);
    for (x = [-2.74, 2.38]) translate([x, 0, 4.98]) mullioned_window(1.05, 1.46, lights = 2, head = "segmental", depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.14);
    bay_sides() translate([$long / 2, 0, 5.1]) mullioned_window($i == 1 ? 2.05 : $long - 0.08, 1.52, lights = $i == 1 ? 4 : 1, head = "segmental", depth = 0.15, stone = TRIM, glass = GLASS, bar = 0.12);
    // The passage from the street comes out here, into the courtyard.
    translate([-2.85, BACK[0], 0.5]) rotate(180) opening("four-centred", 1, 2.1, depth = 0.3, fill = "dark-timber", sides = TRIM, rise = 0.35);
  }
  material(TILES) translate([LEFT + 0.05, 0, 0]) rotate([90, 0, 90]) linear_extrude(RIGHT - LEFT - 0.35)
    polygon([[GUTTER, EAVES - 0.2], [GUTTER, EAVES], RIDGE, BACK + [0.12, -0.1], BACK + [0.12, -0.25]]);
  pantiles(LEFT + 0.05, RIGHT - 0.3, [GUTTER, EAVES], RIDGE);
  pantiles(LEFT + 0.05, -2.2, BACK + [0.12, -0.1], RIDGE);
  material(TILES) translate([LEFT + 0.05, RIDGE[0], RIDGE[1]]) rotate([0, 90, 0]) cylinder(r = 0.11, h = RIGHT - LEFT - 0.35, $fn = 8);
  material("weathered-lead") box([LEFT, 0.3, 6.8], [RIGHT - 0.3, GUTTER + 0.1, 7.06]);
  // The coping of the gable on the right, with a large stone at its foot that stands out over the street.
  material(WORN) {
    translate([RIGHT - 0.38, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.44)
      polygon([[-0.12, 6.52], [-0.12, 6.72], RIDGE + [0, 0.35], [BACK[0] + 0.1, BACK[1] + 0.2], [BACK[0] + 0.1, BACK[1] - 0.05], RIDGE]);
    hull() { box([RIGHT - 0.4, -0.2, 6.68], [RIGHT + 0.07, 0.3, 6.78]); box([RIGHT - 0.4, 0.1, 6.8], [RIGHT + 0.07, 0.55, 7.15]); }
  }
}

// The mouldings, shafts and carving of the front.
module front_details() {
  material(WORN) {
    string(-3.25, PIER, 3.58, 3.74, 0.16, round_bay = false);
    string(LEFT, 3.75, 6.7, 6.88, 0.16);
    string(LEFT, 3.72, TOP - 0.16, TOP, 0.17);
  }
  material(TRIM) {
    for (x = SHAFTS) translate([x, 0, 1.6]) cylinder(r = 0.055, h = 2, $fn = 8);
    box([-1.9, -0.05, 1.56], [3.1, 0.05, 1.66]);
    for (x = [-2.74, 2.38]) box([x - 0.58, -0.05, 4.9], [x + 0.58, 0.05, 4.98]);
    // The bay: its sill, the three panels below it, and its foot.
    bay_sides() {
      box([-0.04, -0.1, 5], [$long + 0.04, 0.05, 5.1]);
      box([-0.04, -0.12, 3.98], [$long + 0.04, 0.05, 4.1]);
      for (x = $i == 1 ? [0, 0.66, 1.38, $long - 0.1] : [0, $long - 0.08]) box([x, -0.05, 4.05], [x + 0.09, 0.05, 5.02]);
    }
    // The square frame round the door, and the ledge that carries the two carvings.
    for (x = [-3.28, -1.97]) box([x, -0.05, 0.3], [x + 0.1, 0.05, 2.8]);
    box([-3.3, -0.13, 2.74], [-1.88, 0.05, 2.84]);
    for (x = [-3.3, -2.63, -1.97]) box([x, -0.06, 2.8], [x + 0.08, 0.05, 3.6]);
  }
  material("carved-stone") {
    // The royal arms, which have lost their heads: a shield and crown between two worn beasts that lean on it.
    translate([-2.94, 0, 2.86]) {
      hull() { box([-0.11, -0.1, 0.02], [0.11, 0, 0.1]); box([-0.13, -0.13, 0.36], [0.13, 0, 0.44]); }
      hull() { box([-0.07, -0.12, 0.44], [0.07, 0, 0.5]); box([-0.11, -0.12, 0.58], [0.11, 0, 0.62]); }
      for (s = [-1, 1]) {
        hull() { translate([s * 0.21, -0.05, 0.1]) sphere(r = 0.06, $fn = 8); translate([s * 0.15, -0.06, 0.42]) sphere(r = 0.055, $fn = 8); }
        hull() { translate([s * 0.27, -0.03, 0.05]) sphere(r = 0.04, $fn = 8); translate([s * 0.21, -0.04, 0.34]) sphere(r = 0.05, $fn = 8); }
      }
    }
    // The Tudor rose, one ring of petals on another.
    translate([-2.26, 0, 3.17]) rotate([90, 0, 0]) {
      for (i = [0 : 4]) { rotate(i * 72 + 18) translate([0.14, 0, 0.02]) scale([1, 1, 0.7]) sphere(r = 0.095, $fn = 10); rotate(i * 72 + 54) translate([0.075, 0, 0.06]) scale([1, 1, 0.8]) sphere(r = 0.06, $fn = 8); }
      cylinder(r = 0.13, h = 0.07, $fn = 10);
      translate([0, 0, 0.1]) sphere(r = 0.04, $fn = 8);
    }
  }
  // The planks of the door stand out from each other.
  material("black-boards") for (i = [0 : 3]) box([-2.9 + i * 0.25, 0.3, 0.55], [-2.86 + i * 0.25, 0.36, 2.35]);
  material("darkened-stone") { box([-3.03, -0.08, -0.5], [-1.95, 0.36, 0.5]); box([-3.32, -0.42, -0.5], [-1.9, 0.05, 0.27]); }
  // The foot of the wall is rougher, and sticks out a little.
  material(FOOT) for (s = [[-1.86, -0.75, 0.5], [-0.8, 0.6, 0.42], [0.55, 2.1, 0.62], [2, PIER, 0.72]]) hull() { box([s[0], -0.07, -0.5], [s[1], 0.05, s[2] - 0.08]); box([s[0], -0.01, -0.5], [s[1], 0.05, s[2]]); }
  material("black-iron") {
    box([-1.33, -0.05, 0.82], [-0.92, 0.02, 1.53]);
    box([-0.24, -0.04, 1.3], [0.14, 0.02, 1.48]);
    translate([RIGHT + 0.1, -0.08, 0]) cylinder(r = 0.045, h = 6.6, $fn = 8);
    for (z = [4.95, 5.05]) bar([LEFT + 0.02, 0, z], [LEFT + 0.02, -1.15, z], 0.035);
  }
  material("dark-blue-paint") box([LEFT, -1.1, 3.98], [LEFT + 0.05, -0.45, 4.88]);
}

// The range behind, which has a courtyard on its left. It stands about 5 degrees askew.
module back_range() translate([0.86, 6, 0]) rotate(5) {
  half = 2.85;
  end = 7.78;
  openings() {
    house([-half, -2.3], [half, end], 6.75, 9.75, RUBBLE, TILES, along = "y", overhang = 0);
    translate([0, end, 0.95]) rotate(180) mullioned_window(1.9, 1.5, lights = 4, head = "segmental", depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.13);
    translate([0, end, 4.3]) rotate(180) mullioned_window(1.5, 1.3, lights = 3, depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.13);
    for (z = [1.1, 4.3]) stand([-half, end], [-half, 0]) translate([4.2, 0, z]) mullioned_window(1.5, 1.3, lights = 3, depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.13);
  }
  for (s = [-1, 1]) scale([s, 1, 1]) rotate(-90) pantiles(-end + 0.35, 0.5, [-half, 6.87], [0, 9.87]);
  material(TILES) translate([0, end - 0.3, 9.87]) rotate([90, 0, 0]) cylinder(r = 0.11, h = 8.5, $fn = 8);
  stand([half, end], [-half, end]) translate([half, 0, 0]) gable(2 * half, 6.75, 9.75, RUBBLE, coping = WORN, up = 0.25, thick = 0.4);
  // The stack on the point of the gable, and the larger one of the fireplace in the great chamber.
  translate([0.05, end - 0.32, 9.3]) chimney_stack([0.65, 0.55], 1.1, stone = RUBBLE, cap = "slab", trim = WORN, pots = 0);
  translate([2.5, 5.9, 6]) chimney_stack([0.6, 1.1], 4.2, stone = RUBBLE, cap = "slab", trim = WORN, pots = 0);
}

// The kitchen, a house of its own across the courtyard.
module kitchen() translate([4.98, 17, 0]) rotate(7.4) {
  half = 2.75;
  ends = [-3.3, 3.75];
  openings() {
    house([-half, ends[0]], [half, ends[1]], 5.85, 8.4, RUBBLE, TILES, along = "y", overhang = 0.08);
    stand([-half, ends[1]], [-half, ends[0]]) {
      translate([5.6, 0, 0.6]) opening("four-centred", 1, 2, depth = 0.25, fill = "dark-timber", sides = TRIM, rise = 0.3);
      translate([3, 0, 1.3]) mullioned_window(1.5, 1.2, lights = 3, depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.13);
      translate([3, 0, 4]) mullioned_window(1.5, 1.1, lights = 3, depth = 0.2, stone = TRIM, glass = GLASS, bar = 0.13);
    }
  }
  for (s = [-1, 1]) scale([s, 1, 1]) rotate(-90) pantiles(-ends[1], -ends[0], [-half - 0.08, 5.9], [0, 8.52]);
  translate([-0.25, ends[1] - 0.6, 7]) chimney_stack([1.2, 0.75], 2.4, stone = RUBBLE, cap = "slab", trim = WORN, pots = 0);
}

front_range();
front_details();
translate([3.55, 3.3, 7.5]) chimney_stack([0.6, 0.85], 3.85, stone = "old-red-brick", cap = "stepped", pots = 0);
back_range();
kitchen();
// The flagstones of the pavement reach the wall, and climb with the street.
material("paving") hull() for (e = [[-3.5, 0.1], [3.96, 0.48]]) box([e[0] - 0.01, -1.5, -0.6], [e[0], 0.05, e[1]]);
