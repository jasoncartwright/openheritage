use <openheritage-1.scad>

// The river front of the Palace, on the same axes as palace.scad. Plan, ridges and roof
// heights are from the 2012 laser survey and OpenStreetMap. Bays and storeys are scaled from
// Commons 150464407 (across the river), details from 173043974 and 175135740.
// Overlap pieces of two materials: a gap between them leaves the hidden faces in.
RIVER = 50; // east wall at the southern end, before the projecting ribs
SOUTH = -109.5;
NORTH = 98.5;

STONE = "pale-golden-stone";
TRIM = "smooth-buff-stone";
GLASS = "leaded-panes";
ROOF = "lead";
IRON = "iron";
GOLD = "gold-leaf";

module block(x, y, w, d, h, m = STONE, z = -0.9) {
  material(m) translate([x, y, z]) cube([w, d, h - z]);
}

// An outline drawn across and up, as thick as from `back` to `front` metres out from a wall that faces south.
module plate(back, front) translate([0, -back, 0]) rotate([90, 0, 0]) linear_extrude(front - back) children();
module light(w, z, h) translate([0, z]) arch("pointed", w, h, w * 0.7, $fn = 2);
module lozenge(w, h) polygon([[0, -h / 2], [w / 2, 0], [0, h / 2], [-w / 2, 0]]);
module octagon(r, h, top = -1) rotate(22.5) cylinder(r1 = r / cos(22.5), r2 = (top < 0 ? r : top) / cos(22.5), h = h, $fn = 8);
module fleuron(s) {
  cylinder(r1 = 0, r2 = 0.42 * s, h = 0.55 * s, $fn = 4);
  translate([0, 0, 0.55 * s]) cylinder(r1 = 0.42 * s, r2 = 0, h = 0.65 * s, $fn = 4);
}
// What stands on each buttress: a slim turret with a tall cap.
module pin(z, h, r = 0.42) translate([0, 0, z]) {
  material(TRIM) {
    octagon(r, h * 0.45);
    translate([0, 0, h * 0.4]) octagon(r * 1.3, h * 0.05);
    translate([0, 0, h * 0.45]) octagon(r * 1.05, h * 0.4, r * 0.2);
  }
  material(GOLD) translate([0, 0, h * 0.83]) fleuron(h * 0.14);
}

// ---- The fronts ----

// One front, which faces south and begins at zero. `rows` has a foot, a head and a number of lights for each storey. A string
// of moulding runs at each height in `strings`, and carved panels fill each band in `carved`.
module front(length, bays, top, rows, strings, carved = [], needles = 5.8, wide = 0.5) {
  pitch = length / bays;
  face = 0.35;
  material(STONE) plate(-0.1, face) difference() {
    translate([0, 0.5]) square([length, top - 1.7]);
    for (i = [0 : bays - 1]) translate([(i + 0.5) * pitch, 0]) {
      for (r = rows) translate([-pitch * wide / 2, r[0]]) square([pitch * wide, r[1] - r[0]]);
      for (c = carved, u = [-1 : 1]) translate([u * pitch * wide * 0.34, (c[0] + c[1]) / 2]) lozenge(pitch * wide * 0.3, (c[1] - c[0]) * 0.8);
    }
  }
  for (r = rows) {
    block(pitch * 0.1, -0.06, length - pitch * 0.2, 0.2, r[1], GLASS, r[0]);
    tall = r[1] - r[0];
    w = pitch * wide;
    one = w / r[2];
    tiers = tall > 4 ? [[0.03, 0.43], [0.5, 0.47]] : [[0.05, 0.9]];
    material(TRIM) plate(0.04, 0.2) difference() {
      for (i = [0 : bays - 1]) translate([(i + 0.5) * pitch - w / 2 - 0.02, r[0]]) square([w + 0.04, tall]);
      for (i = [0 : bays - 1], k = [0 : r[2] - 1], t = tiers) translate([(i + 0.5) * pitch - w / 2 + (k + 0.5) * one, 0])
        light(one - 0.15, r[0] + tall * t[0], tall * t[1]);
    }
  }
  // A slim shaft on each side of the larger windows.
  material(TRIM) for (i = [0 : bays - 1], s = [-1, 1]) let (low = rows[1][0] - 0.3)
    translate([(i + 0.5 + s * (wide / 2 + 0.09)) * pitch, -0.33, low]) cylinder(r = 0.15, h = top - 1.4 - low, $fn = 4);
  for (z = strings) block(0, -0.5, length, 0.55, z + 0.24, TRIM, z);
  // The buttresses between the bays.
  for (i = [0 : bays]) translate([i * pitch, -0.35, 0]) {
    material(TRIM) {
      translate([0, 0, -0.9]) octagon(0.48, top + 1.2);
      for (z = len(strings) > 2 ? [strings[0], strings[2], top - 0.1] : [top - 0.1]) translate([0, 0, z - 0.08]) octagon(0.66, 0.4);
    }
    if (needles > 0) pin(top + 0.2, needles);
  }
  // The parapet, pierced, with a small gable on each bay.
  material(TRIM) plate(-0.05, 0.3) difference() {
    union() {
      translate([0, top - 1.3]) square([length, 1.3]);
      for (i = [0 : bays - 1]) translate([(i + 0.5) * pitch, top]) polygon([[-0.9, -0.1], [0.9, -0.1], [0, 1.1]]);
    }
    for (i = [0 : bays - 1], u = [-1.5 : 1.5]) translate([(i + 0.5 + u * 0.2) * pitch, top - 0.65]) lozenge(0.62, 0.9);
  }
  material(TRIM) for (i = [0 : bays - 1]) translate([(i + 0.5) * pitch, -0.12, top + 1]) fleuron(0.7);
}

GROUND = [1.6, 3.8, 2];
LOWER = [5.7, 10.5, 4];
UPPER = [13.3, 18.2, 4];
ATTIC = [19.9, 21.9, 4];
STRINGS = [4.7, 11, 18.7];
CARVED = [[11.3, 12.6]];

// ---- Towers on the front ----

// A turret on the corner of a tower, open at the top, with a tall cap.
module turret(low, h, r = 0.95) {
  material(STONE) translate([0, 0, low]) octagon(r, h - low);
  material(TRIM) {
    for (z = [h - 5.5, h - 2.2]) translate([0, 0, z]) octagon(r + 0.2, 0.35);
    for (a = [22.5 : 45 : 360]) rotate(a) translate([r / cos(22.5), 0, h - 0.1]) cylinder(r = 0.15, h = 3, $fn = 4);
    translate([0, 0, h + 2.6]) octagon(r + 0.25, 0.4);
    translate([0, 0, h + 3]) octagon(r + 0.02, 0.9, r * 0.75);
    translate([0, 0, h + 3.9]) octagon(r * 0.75, 3, r * 0.15);
    for (a = [0 : 90 : 270]) rotate(a) translate([r + 0.05, 0, h + 2.9]) cylinder(r1 = 0.2, r2 = 0.02, h = 1.4, $fn = 4);
  }
  material("shadow") translate([0, 0, h - 0.1]) octagon(r - 0.25, 2.9);
  material(GOLD) translate([0, 0, h + 6.7]) fleuron(1.1);
}

// The top of a tower: a storey with a window on each side, a pierced parapet, four turrets and a steep iron roof.
module crown(x, y, w, d, low, wall, peak) translate([x + w / 2, y + d / 2, 0]) {
  block(-w / 2, -d / 2, w, d, wall, STONE, low - 3);
  for (a = [0 : 90 : 270]) rotate(a) {
    across = a % 180 == 0 ? w : d;
    out = (a % 180 == 0 ? d : w) / 2;
    translate([0, -out, 0]) {
      material(GLASS) plate(-0.1, 0.05) translate([-1, low + 1]) square([2, wall - low - 2.4]);
      material(STONE) plate(-0.1, 0.25) difference() {
        translate([-across / 2, low]) square([across, wall - low]);
        for (u = [-0.55, 0.55]) translate([u, 0]) { light(0.9, low + 1, (wall - low - 2) * 0.45); light(0.9, low + 1.1 + (wall - low - 2) * 0.46, (wall - low - 2) * 0.5); }
        for (s = [-1, 1], u = [1.9, 2.6], z = [0, 1]) if (u < across / 2 - 1) translate([s * u, 0]) light(0.45, low + 0.8 + z * (wall - low) * 0.42, (wall - low) * 0.36);
      }
      material(TRIM) {
        for (z = [low, wall - 0.3]) plate(-0.1, 0.5) translate([-across / 2, z]) square([across, 0.35]);
        plate(-0.1, 0.3) difference() {
          union() {
            translate([-across / 2, wall]) square([across, 1.5]);
            for (u = [-1, 0, 1]) translate([u * across * 0.24, wall + 1.4]) polygon([[-0.7, 0], [0.7, 0], [0, 1.1]]);
          }
          for (u = [-3 : 3]) translate([u * across * 0.11, 0]) light(0.42, wall + 0.3, 1);
        }
        for (u = [-1, 0, 1]) translate([u * across * 0.24, -0.1, wall + 2.3]) fleuron(0.8);
      }
    }
  }
  for (u = [-1, 1], v = [-1, 1]) translate([u * (w / 2 - 0.2), v * (d / 2 - 0.2), 0]) turret(low - 1, wall + 2);
  // Iron plates up to a railing round the top.
  a = w / 2 - 0.7;
  b = d / 2 - 0.7;
  p = a * 0.72;
  q = b * 0.66;
  material(ROOF) polyhedron([[-a, -b, wall - 0.1], [a, -b, wall - 0.1], [a, b, wall - 0.1], [-a, b, wall - 0.1], [-p, -q, peak], [p, -q, peak], [p, q, peak], [-p, q, peak]],
    [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]);
  material(IRON) for (s = [-1, 1]) {
    translate([-p, s * q - 0.05, peak - 0.05]) cube([2 * p, 0.1, 0.5]);
    translate([s * p - 0.05, -q, peak - 0.05]) cube([0.1, 2 * q, 0.5]);
    for (i = [0 : 5]) translate([(i / 5 - 0.5) * 2 * p, s * q, peak + 0.4]) fleuron(0.6);
  }
}

// Sections through the 2012 surface, in local metres. The lead flats
// and offset ridges are distinct from the steeper slopes on the river.
module range_roof(y,length,base,profile,m=ROOF) {
  left=profile[0][0];
  right=profile[len(profile)-1][0];
  block(left,y,right-left,length,base);
  material(m) translate([0,y,0]) slab(length)
    polygon(concat([[left,base-0.08]],profile,[[right,base-0.08]]));
}

// East-west sections list northing and height. In the survey the court
// ranges often have a flat lead centre rather than a single ridge.
module cross_roof(x,length,base,profile,m=ROOF) {
  translate([x+length,0,0]) rotate(90) range_roof(0,length,base,profile,m);
}

module flats(ranges) {
  for (r=ranges) {
    block(r[0],r[1],r[2],r[3],r[4]-0.18);
    block(r[0],r[1],r[2],r[3],r[4],"lead",r[4]-0.2);
  }
}

// A small iron vent in the slope of a roof, and a railing along a ridge.
module dormer(x, y, z) translate([x, y, z]) rotate(90) {
  block(-0.4, 0, 0.8, 1.6, 0.8, ROOF, 0);
  block(-0.25, -0.05, 0.5, 0.2, 0.65, "shadow", 0.1);
  material(ROOF) translate([0, -0.15, 0]) slab(1.8) polygon([[-0.55, 0.78], [0, 1.4], [0.55, 0.78]]);
}
module cresting(x, y, length, z) {
  block(x - 0.04, y, 0.08, length, z + 0.3, IRON, z - 0.1);
  material(IRON) for (i = [0.5 : length / 1.4]) translate([x, y + i * 1.4, z + 0.25]) fleuron(0.45);
}

module river_front() {
  // Lower flanks and the raised library range.
  for (b = [[SOUTH, -45, 12, 20.2, RIVER], [-36.8, 25.8, 11, 24.4, 50.4], [34, NORTH, 12, 20.2, 50.6]]) {
    length = b[1] - b[0];
    middle = b[2] == 11;
    if (middle) range_roof(b[0], length, 19, [[36, 19.5], [37, 19.5], [45.4, 28.2], [b[4], 22.7]]);
    else range_roof(b[0], length, 18.3, [[36, 23.6], [40, 23.85], [41, 24.25], [42, 24.25], [43, 23.85], [45.5, 23.7], [b[4], 19.15]]);
    cresting(middle ? 45.4 : 45.5, b[0] + 0.5, length - 1, middle ? 28.15 : 23.65);
    block(b[4] - 0.6, b[0], 0.6, length, b[3] - 1.4, STONE, -0.9);
    for (i = [0 : b[2] - 1]) dormer(b[4] - 2.4, b[0] + (i + 0.5) * length / b[2], middle ? 25 : 21.6);
    translate([b[4], b[0], 0]) rotate(90)
      front(length, b[2], b[3], middle ? [GROUND, LOWER, UPPER, ATTIC] : [GROUND, LOWER, UPPER], STRINGS, CARVED);
  }
  // The two towers on the front.
  for (y = [-45, 25.8]) {
    block(40, y, 11, 8.2, 24);
    translate([51, y, 0]) rotate(90) front(8.2, 1, 24.4, [GROUND, [LOWER[0], LOWER[1], 6], [UPPER[0], UPPER[1], 6], [ATTIC[0], ATTIC[1], 6]], STRINGS, CARVED, 0);
    crown(40, y, 11, 8.2, 24.3, 31.65, 35.5);
  }
  // The two pavilion courts have different inner ranges. Narrow
  // ridges run north-south between the four corner towers.
  range_roof(-130,13,18,[[36,18.1],[39.8,22.1],[41.2,22],[42.6,19.3]]);
  range_roof(105,15,18,[[36.5,18.2],[39,21.3],[41.7,19]]);
  flats([[42,-130,5,13,13.65],[42,105,6,4,21.5],[42,98.5,8,6.5,11.8],
         [36,-117.5,7,8,25.55],[43,-117.5,7,8,22.2],[36,98.5,6,6.5,26.4]]);
  // A pavilion at each end, with two towers joined by a lower range.
  for (y = [SOUTH - 29, NORTH]) {
    range_roof(y + 7, 15, 18.6, [[52.5, 19], [55.6, 25.9], [56.3, 25.9], [61.2, 21]]);
    cresting(56, y + 8.8, 11.4, 25.85);
    block(60.6, y + 8.6, 0.6, 11.8, 21.5);
    for (v = [y, y + 20.4]) {
      block(50, v, 11.65, 8.6, 21.5);
      translate([61.65, v, 0]) rotate(90) front(8.6, 1, 21.2, [GROUND, [LOWER[0], LOWER[1], 6], [UPPER[0], UPPER[1], 6]], STRINGS, CARVED, 0);
      crown(50, v, 11.65, 8.6, 21.3, 28.6, 32.85);
    }
    translate([61.2, y + 8.6, 0]) rotate(90) front(11.8, 3, 21.2, [GROUND, LOWER, UPPER], STRINGS, CARVED, 4.6);
    for (s = [0, 1]) translate([50 + s * 11.65, y + s * 29, 0]) rotate(180 * s) front(11.65, 2, 21.2, [GROUND, LOWER, UPPER], STRINGS, CARVED, 0);
  }
  // The wall steps out at the end pavilions. The central promenade
  // ends at x=61.5 in the 2012 surface, with a clear strip by the parapet.
  block(49.7,SOUTH,11.8,NORTH-SOUTH,0.83,"worn-flagstone",-4.9);
  for (r=[[SOUTH,NORTH,61.5,38],[-138.5,SOUTH,62.15,5],[NORTH,127.5,62.45,5]]) {
    length=r[1]-r[0];
    block(r[2]-0.73,r[0],0.73,length,1.94,"balustrade",0.76);
    block(r[2]-1.9,r[0],1.9,length,0.86,"stone",-5);
    for (i=[0:r[3]]) block(r[2]-0.85,r[0]+i*length/r[3],1,0.55,2.1,TRIM,0.75);
  }
  // Two runs of striped awnings, as in Commons 175135731.
  awning(-108,45,4.7,"maroon-paint");
  awning(-43,50,4.45,"sage-paint");
}

module awning(y,length,h,colour) {
  material("cream-paint") translate([0,y,0]) slab(length)
    polygon([[52,3.44],[55.2,h],[58.3,3.44],[58.3,3.25],[55.2,h-0.18],[52,3.25]]);
  block(58.22,y,0.12,length,3.45,colour,3.03);
  for (i=[0:length/5]) {
    block(58.18,y+i*5,0.12,0.12,3.39,"white-paint",0.82);
    block(52,y+i*5,0.12,0.12,3.39,"white-paint",0.82);
  }
  for (i=[0:length/2.5-1]) material(colour)
    translate([0,y+i*2.5,0]) slab(0.55)
      polygon([[55.2,h+0.025],[58.32,3.47],[58.32,3.4],[55.2,h-0.04]]);
}

river_front();
