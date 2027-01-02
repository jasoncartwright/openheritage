use <openheritage-1.scad>

// Grid origin 530260, 179500, aligned with the river front. Coordinates
// from relation 1567699 and its building parts. Ridges from the 2012 DSM.
// Its river front and Central Tower are in files of their own. The fronts on the west, north and
// south follow Commons 35141393 and 131450750, and the iron lanterns 114104406.
// Overlap pieces of two materials: a gap between them leaves the hidden faces in.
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

module wing(x,y,w,d,eaves,ridge) {
  house([x,y],[x+w,y+d],eaves,ridge,STONE,ROOF,along=w>d?"x":"y",hip=min(w,d)*0.28,overhang=0.07,base=-0.9);
}

module turret(x,y,w,d,h) {
  translate([x,y,0]) {
    block(0,0,w,d,h);
    block(0.3,0.3,w-0.6,d-0.6,h+0.1,"lead",h-0.1);
    for (z=[h-7,h-1]) block(-0.38,-0.38,w+0.76,d+0.76,z+0.6,TRIM,z);
    for (u=[0,w],v=[0,d]) translate([u,v,0]) {
      block(-0.58,-0.58,1.16,1.16,h+1.4,TRIM);
      pin(h+1,7,0.88);
    }
    for (a=[0:90:270]) translate([w/2,d/2,0]) rotate(a)
      translate([0,-(a%180==0?d:w)/2,0]) {
        for (u=[-2,0,2]) block(u-0.65,-0.13,1.3,0.25,h-1.8,GLASS,h-6);
        pin(h,4);
      }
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

ROWS = [[1.3, 4.2, 3], [5.7, 10.5, 4], [13.3, 18.2, 4]];
STRINGS = [4.7, 11, 18.7];
CARVED = [[11.3, 12.6]];

// A tower for the old ventilation, of grey iron, on a base of stone.
module lantern(x, y, h) translate([x, y, 0]) {
  base = h - 17;
  material(STONE) translate([0, 0, 15]) octagon(3.7, base - 15);
  material("shadow") translate([0, 0, base]) octagon(3, 7.4);
  material(TRIM) translate([0, 0, base - 0.4]) octagon(4, 0.5);
  material("lead") {
    for (a = [0 : 45 : 315]) rotate(a) {
      for (u = [-0.75, 0, 0.75]) translate([u - 0.07, -3.55, base]) cube([0.14, 0.5, 7.5]);
      for (z = [0.1, 2.4, 7]) translate([-1.5, -3.6, base + z]) cube([3, 0.25, 0.4]);
      for (z = [3.2 : 0.75 : 6.5]) translate([-1.4, -3.15, base + z]) cube([2.8, 0.3, 0.12]);
      rotate(22.5) translate([3.85, 0, base]) { cylinder(r = 0.2, h = 8.6, $fn = 6); translate([0, 0, 8.5]) fleuron(1.1); }
      for (u = [-0.3, 0.3]) translate([u - 0.05, -1.65, base + 10.6]) cube([0.1, 0.4, 2.7]);
      rotate(22.5) translate([1.7, 0, base + 10.4]) { cylinder(r = 0.12, h = 3.7, $fn = 4); translate([0, 0, 3.6]) fleuron(0.7); }
    }
    translate([0, 0, base + 10.5]) octagon(1.3, 3);
    translate([0, 0, base + 13.3]) octagon(1.85, 0.3);
    translate([0, 0, base + 16.3]) cylinder(r = 0.14, h = 1.6, $fn = 6);
    translate([0, 0, base + 17.6]) fleuron(1);
  }
  material(ROOF) {
    translate([0, 0, base + 7.4]) octagon(3.75, 3.2, 1.6);
    translate([0, 0, base + 13.6]) octagon(1.75, 3, 0.15);
  }
}

module courts() {
  // Chambers, cross passages and the two wings facing the bridge and gardens.
  range_roof(-123,76,18.9,[[-4,20.2],[-3,20.3],[1.3,25.45],[5.7,25.45],[11,19.1],[12,19.1]]);
  block(1.3,-122,4.4,74,25.55,"lead",25.4);
  // Commons and the north approach
  range_roof(37,39,22,[[-4,24.85],[0,24.85],[0.8,26.3],[6.5,26.3],[7.4,24.95],[11,24.95],[12,22.3]],"lead");
  flats([[-4,23,15.5,14,24.88],[-12,23,8,15.5,20.95],[-11.3,23.6,3.8,9,27.75],[11.5,28,5,7,24.9],
         [11,34.8,5.8,6,27.15],[-4,75,15,10.3,25.95],[7.7,66,3.8,10,26.55]]);
  range_roof(-47,70,23,[[0.4,23.9],[3.75,28.05],[7.2,23.85]]);
  range_roof(81,43,17,[[-8.8,18.8],[-3.4,23.65],[-0.5,23.65],[5,19.2],[6.2,17.1]]);
  range_roof(124,10,17,[[-8.8,18.8],[-4.8,23.1],[-3.4,23.1],[2,18.4]]);
  cross_roof(-4,54,18,[[119,18.2],[123.1,23.25],[127.5,18.35]]);
  cross_roof(-15,65,17,[[ -138,17.6],[-133.65,23.15],[-129.8,17.8]]);
  flats([[-15,-133.2,25.6,10.6,23.2],[-16,-122.6,12,13,13.12],[36,-134,14,4.6,22.05]]);
  wing(10,-127.6,3.25,4.8,30.4,32.4);
  translate([50,127.6,0]) rotate(180) front(54,10,21,ROWS,STRINGS,CARVED);
  translate([-15,-138,0]) front(65,11,21,ROWS,STRINGS,CARVED);
  translate([-8.8,134,0]) rotate(-90) front(52,9,21,ROWS,STRINGS,CARVED);
  // Crossings and galleries east of the two chambers.
  cross_roof(-8,44,18.7,[[74.5,19.2],[78,21.55],[82,21.45],[84.3,19.1]]);
  cross_roof(12,28.8,22.9,[[27.8,23.2],[30.4,26.85],[33.5,23.1]]);
  cross_roof(-5,46,22.6,[[-44,23.1],[-41.5,26.75],[-38.4,23]]);
  cross_roof(10,18,16.9,[[-11.6,17.2],[-9,17.5],[-5.15,27.9],[-2.8,23.6],[-1.9,17.2]]);
  flats([[15,-15.8,13,5.6,15.92],[26,-33.5,10,16,13.25],[25.5,3,4,9,9.23],
         [29.5,8.5,6.5,19.5,9.97],[25,19.5,4.5,8.5,9.9],[11,-33,3.5,60.8,9.15],
         [10,-32.8,4,17.2,9.82],[14,-32.8,11.6,1.2,9.4],[14,3.4,11.6,4.8,9.6],
         [29.5,2,6.5,6.5,8.65],[13.7,3.4,0.8,18.1,10.36],
         [13,-38.3,23,4.95,19.96],[6.8,-38.6,3,4,23.7],[10,-38,3,4,16.9],
         [7,-50.5,8,6.2,22.13],[15,-51,12,5.5,10.5],
         [11,-93,6,6,12.15],[12,-87,2.4,38,11.93],[12,41,5,33,13.04],
         [28,33,8,5,23.7],[28,38,8,7.5,20.6],[28,45.5,8,29.5,20.07],
         [29.5,55,4.7,8,21.76],[25,33,3.5,5,23.69],[27,-87,9,43,20.23]]);
  cross_roof(17,19,21.2,[[-92.9,22.1],[-90.9,26.05],[-88.5,26],[-86.5,23.2]]);
  // The river-side crossing and its lantern project above the adjacent ranges.
  range_roof(-17.5,17.8,22.8,[[27.6,23],[30,23.8],[34,27.3],[38,25],[41.5,26.3]]);
  cross_roof(27.5,17.8,23,[[-10.5,24.5],[-8,28.45],[-3,28.5],[0.3,25]]);
  flats([[35.8,-16.5,5,20.6,26.05],[34.8,15.4,6,4.8,26.45]]);
  lantern(38.1,-5.7,44);
  // West of the Commons, the passage meets Westminster Hall obliquely.
  translate([-31,79.4,0]) rotate(-4.2)
    cross_roof(0,23,18,[[-4.5,18.8],[-3,20],[0,23.35],[3.05,19.5]]);
  flats([[-30,45,9,31,13.7],[-28.8,46.6,5,8,20.25],[-28,54.6,5,8,20.25],
         [-27,63,5,12,16.65],[-9.5,41,5.5,31,13],[-8.75,21.5,3.25,2,8.45],
         [-7.6,-10,8.5,33,8.95],[-6.6,36,2.6,7,21.5]]);
  // The walks themselves are in the separate survey of r15475567.
  flats([[-35,35.35,21,2.15,13.08],[-35,37.5,5.7,6.8,13.05],
         [-29.3,37.5,13.3,2.7,9.32]]);
  wing(-24,64,3.7,11,16.6,20.4);
  translate([3.8,80.8,0]) scale([0.78,0.78,1]) lantern(0,0,39);
  lantern(-4,-40.5,43);
  lantern(-5,31,34);
}

module west() {
  range_roof(-117,106,19.25,[[-35,19.6],[-32,23.45],[-29.3,19.75],[-25.5,19.65]]);
  translate([-35,-11,0]) rotate(-90) front(106,20,21,ROWS,STRINGS,CARVED);
  flats([[-28,-110.5,3.7,16.5,14.65],[-28,-93.5,10,17,20.14],
         [-18,-93.5,8.7,7.4,14.72],[-18,-86.1,8.7,4.1,9.92],[-18,-82,8.7,5.5,14.71],[-9.3,-93.5,2.4,17,13.55],
         [-28,-75,9.5,18.5,17.06],[-26,-56.5,7.5,6.5,16.5],
         [-26,-41.6,20,8.6,12.65],[-18,-40.2,5,4,14.24],[-22,-41,4,5,13.28],[-28,-33.5,22,9.35,20.24],
         [-29,-117,10,6.5,21.84],[-19,-117,4,6.5,17.84],[-7.5,-93,3.5,45,11.92],
         [-26.5,-24.5,5.5,7,23.79],[-26,-17.5,2.6,3.8,17.45]]);
  cross_roof(-27,21,17,[[-50,17.4],[-46,23.35],[-41.4,17.5]]);
  wing(-26,-38.5,5.2,6,19.35,22.65);
  turret(-36.5,-68.5,8.7,8.4,27.65);
  translate([-36.5,-60.1,0]) rotate(-90) front(8.4,2,21,ROWS,STRINGS,CARVED,0);
  // St Stephen's Hall and porch, crossing the south end of Westminster Hall.
  // The ridge falls south by 3.8 m along the 59 m length.
  translate([-67,-1.2,0]) rotate(-3.7)
    cross_roof(0,60.5,20.4,[[-6.3,22.4],[-4.8,21.1],[0,27.2],[4.2,21.9],[5.9,22.1]]);
  flats([[-51,-9,4,11.3,26.05],[-67,-9.6,3,4,27.6],[-67,3,4,4.2,30.9]]);
  // The gable of St Stephen's Porch, with its great window over the door.
  translate([-67.9, -1.55, 0]) rotate(-90) {
    material(GLASS) plate(-0.1, 0.05) light(6.6, 9.5, 11);
    material(STONE) plate(-0.5, 0.5) difference() {
      polygon([[-7, -0.9], [7, -0.9], [7, 20.5], [0, 29], [-7, 20.5]]);
      translate([0, 9.4]) arch("pointed", 6.4, 11, 3.4, $fn = 12);
      arch("pointed", 5, 6.6, 2.2, $fn = 10);
      for (s = [-1, 1], u = [4.2, 5, 5.8], z = [1.5, 8.5, 14]) translate([s * u, 0]) light(0.5, z, 4.6);
      for (u = [-2, -1, 0, 1, 2]) translate([u * 0.9, 0]) light(0.5, 21.6, 4.6 - abs(u) * 0.95);
    }
    material("door") plate(-0.4, -0.1) arch("pointed", 5.2, 6.7, 2.2, $fn = 10);
    material(TRIM) {
      plate(0, 0.3) difference() {
        translate([0, 9.3]) arch("pointed", 6.5, 11.1, 3.4, $fn = 12);
        for (u = [-2 : 2]) translate([u * 1.24, 0]) { light(1, 9.7, 3.4); light(1, 13.5, abs(u) == 2 ? 3.2 : 4); }
        for (u = [-1.5 : 1.5]) translate([u * 1.24, abs(u) == 1.5 ? 17.3 : 18.6]) lozenge(0.8, 1.2);
      }
      for (s = [-1, 1]) bar([s * 7.2, -0.3, 20.4], [0, -0.3, 29.2], 0.5);
      for (z = [7.6, 20.3]) translate([-7, -0.7, z]) cube([14, 0.4, 0.3]);
    }
    translate([0, -0.1, 0]) pin(28.6, 8, 0.6);
    for (s = [-1, 1]) translate([s * 7.1, 0.3, 0]) { material(TRIM) translate([0, 0, -0.9]) octagon(1.1, 25); pin(24, 11, 0.9); }
  }
  translate([-64,-7.65,0]) rotate(-3.7) front(26,5,21,ROWS,STRINGS,CARVED);
}

courts();
west();
