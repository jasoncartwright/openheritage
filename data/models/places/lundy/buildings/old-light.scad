use <openheritage-1.scad>

// The 2024 Environment Agency points put the tower at SS 13193 44282.
// x follows the covered way towards the house. The masonry tapers about
// 45 mm per metre in radius. Gallery, lantern and vane heights are laser returns.
// Profiles between them, window levels and framing follow the south and north views.
STONE = "granite-courses";
TRIM = "pale-granite";
IRON = "black-iron";
GALLERY = 22.85;
RIDGE = 8.76;
EAVES = 5.77;
function radius(z) = 3.33 - 0.044 * z;
module ring(r, thick, z, h, n = 40) {
  translate([0, 0, z]) difference() {
    cylinder(r = r, h = h, $fn = n);
    translate([0, 0, -0.02]) cylinder(r = r - thick, h = h + 0.04, $fn = n);
  }
}

part("tower") {
  openings() {
    // Shallow recessed joints interrupt the face of the tapered
    // shaft. The course heights are estimated from commons-170505134.
    beds = [for (j = [1:52]) let(h = 4.02+(21-4.02)*(j+0.065*sin(j*113))/53)
      each [[radius(h-0.018),h-0.018],[radius(h)-0.014,h-0.004],
            [radius(h)-0.014,h+0.004],[radius(h+0.018),h+0.018]]];
    material("warm-granite") turned(concat([[3.78,-0.8], [3.78,1.9], [3.91,2.03], [3.91,2.27], [3.48,2.48],
      [3.48,3.62], [3.62,3.65], [3.62,3.81], [3.16,4.02]],beds,[[radius(21),21],
      [2.6,21.06], [2.6,21.24], [2.51,21.28], [2.65,21.69], [2.9,21.99],
      [3.12,22.14], [3.12,22.32], [3.31,22.4], [3.31,22.62], [3.23,22.66], [3.23,GALLERY]]), 48);
    for (w = [[-76,4.28], [4,6.78], [-76,9.02], [144,10.93], [-125,13.94], [144,16.76]])
      rotate(w[0]) translate([0,-radius(w[1]),w[1]])
        sash_window(0.69,1.03,panes = [3,2],depth = 0.21,frame = "weathered-lead",sides = STONE,sill = TRIM);
  }
  // The hood and sill of the high west opening stand out further than the string.
  material(STONE) {
    turned([[2.7,15.49], [2.87,15.61], [2.9,15.8], [2.64,15.88]],48);
    rotate(56) translate([0,2.06,15.43]) cylinder(h = 0.244, r = 1.94, $fn = 32);
    rotate(-124) translate([0,-2.8,13.73]) cube([2.32,0.37,0.18],center = true);
  }
  material("white-paint") turned([[2.22,22.8], [2.22,24.02], [2.28,24.05], [2.28,24.17]],24);
  material("glass") translate([0,0,24.13]) cylinder(r = 2.14,h = 2.98,$fn = 20);
  material("fresh-white-paint") {
    translate([0,0,24]) cylinder(r = 0.15,h = 1.88,$fn = 8);
    translate([0,0,25.5]) cylinder(r = 0.37,h = 0.6,$fn = 12);
    for (a = [0:18:359]) rotate(a) {
      translate([2.14,0,24]) cylinder(r = 0.052,h = 3.18,$fn = 6);
      translate([3.13,0,22.8]) cylinder(r = 0.058,h = 1.13,$fn = 6);
    }
    for (z = [23.2,23.54,23.88]) ring(3.16,0.068,z,0.073);
    for (z = [25.08,26.04,27]) ring(2.18,0.1,z,0.05,20);
    ring(2.33,0.32,27.04,0.14,20);
  }
  material("green-lead") turned([[2.32,27.14],[0.45,28.62],[0.28,28.72],[0.28,29.18]],20);
  material("dark-verdigris") for (a = [0:18:359]) rotate(a)
    translate([2.31,0,27.18]) rotate([0,-51.6,0]) cylinder(h = 2.38,r = 0.038,$fn = 5);
  material("gold-paint") {
    translate([0,0,29.37]) sphere(r = 0.34,$fn = 16);
    translate([0,0,29.5]) cylinder(h = 0.86,r = 0.052,$fn = 8);
    rotate(-18) slab(0.04) polygon([[-1,30.2],[-0.62,30.33],[-0.62,30.24],[0.36,30.24],[0.4,30.4],
      [0.97,30.4],[0.86,30.19],[0.97,29.98],[0.4,29.98],[0.36,30.15],[-0.62,30.15],[-0.62,30.06]]);
  }
}

// Remains of the lower lantern. The annexe is open at the top.
part("lower-light") translate([-3.56,0,0]) {
  material(STONE) {
    ring(2.02,0.4,-0.6,1.55,24);
    for (s = [-1,1]) translate([0,s*1.82,1]) cube([1.55,0.38,2.75],center = true);
  }
  material(IRON) for (a = [115:13:245]) rotate(a) translate([1.86,0,0.93]) cylinder(h = 1.36,r = 0.045,$fn = 6);
  material("lead") ring(1.97,0.18,2.24,0.12,24);
}

module lights(n) mullioned_window(n * 0.61,1.21,lights = n,transoms = [0.62],stone = TRIM,glass = "window-glass",sill = TRIM);
part("house") {
  openings() {
    union() {
      house([6.88,-4.05],[21.12,4.05],EAVES+0.32,RIDGE,STONE,"slate",hip = 3.62,overhang = 0.15);
      house([6.86,-4.68],[12.75,4.68],EAVES,RIDGE,STONE,"slate",overhang = 0.15);
      material(STONE) box([6.9,-4.62,4.7],[10.88,4.62,5.79]);
    }
    for (s = [-1,1], bay = [[9.88,4.68,3],[14.4,4.05,3],[18.83,4.05,2]], z = [1.1,4.05])
      translate([bay[0],s*bay[1],z]) rotate(s > 0 ? 180 : 0) lights(bay[2]);
    translate([6.86,0,4.17]) rotate(-90) lights(2);
  }
  material(TRIM) {
    for (s = [-1,1]) {
      translate([7.05,4.45*s,2.56]) cube([0.45,0.45,6.46],center = true);
      for (x = [7.55:0.84:20.66]) translate([x,s*(x < 12.75 ? 4.69 : 4.06),x < 12.75 ? 5.55 : 5.87])
        cube([0.13,0.39,0.23],center = true);
    }
    // The pitched skirts show in both courtyard photographs. A shadow
    // line below each one separates the slope from the upper storey.
    for (side = [-1,1]) scale([1,side,1]) {
      for (strip = [[6.51,12.97,4.68],[12.67,21.45,4.05]]) {
        x0 = strip.x;
        x1 = strip.y;
        y = strip.z;
        hull() {
          box([x0,y-0.12,3.29],[x1,y+0.05,3.53]);
          box([x0,y+0.62,2.75],[x1,y+0.76,2.93]);
        }
        box([x0,y+0.6,2.68],[x1,y+0.79,2.83]);
      }
      hull() {
        box([6.72,1.85,3.3],[6.94,4.69,3.53]);
        box([6.12,1.85,2.72],[6.3,5.42,2.92]);
      }
    }
    box([6.77,-4.76,3.56],[12.86,4.76,3.76]);
    box([12.6,-4.14,3.56],[21.2,4.14,3.76]);
    translate([6.88,0,0]) rotate(-90) slab(0.18,0.12) difference() {
      arch("round",6.94,8.15);
      translate([0,-0.1]) arch("round",6.42,7.94);
      translate([-4,-1]) square([8,4.74]);
    }
  }
  // Pale verges of the gable and the small step in the roof above
  // the bay. The rake follows the slate and returns at the corners.
  material("speckled-granite") {
    for (s = [-1,1]) scale([1,s,1]) {
      hull() {
        box([6.68,-0.02,8.62],[7.31,0.04,8.97]);
        box([6.68,4.74,5.57],[7.31,4.84,5.88]);
      }
      box([6.67,4.68,5.64],[12.86,4.88,5.84]);
      box([12.69,4.04,5.98],[21.34,4.26,6.19]);
      box([12.65,4.14,5.66],[12.93,4.8,5.86]);
    }
    box([6.69,-0.09,8.78],[17.47,0.09,8.94]);
  }
  // Continuous shadow below the eaves and a pale fascia above the
  // brackets in commons-165699201. The lengths follow the stepped plan.
  for (side = [-1,1]) {
    for (span = [[6.75,12.86,4.81,5.74],[12.77,21.25,4.18,6.05]]) {
      material("weathered-lead") translate([span[0],span[2]*side,span[3]]) rotate([0,90,0])
        cylinder(r = 0.077,h = span[1]-span[0],$fn = 9);
      material(TRIM) translate([span[0],span[2]*side-0.071,span[3]-0.129])
        cube([span[1]-span[0],0.148,0.117]);
    }
  }
  translate([16.12,0,7.15]) chimney_stack([1.53,1.12],4.02,stone = STONE,trim = TRIM,pots = 3,pot_height = 0.19);
  openings() {
    // The passage has a pale full-width pitched covering. The 2024
    // returns put the ridge near 3.94 m and the eaves near 2.7 m.
    house([2.52,-1.99],[7.2,1.99],2.6,3.82,STONE,TRIM,overhang = 0.14);
    for (s = [-1,1]) translate([5.2,s*1.99,0]) rotate(s > 0 ? 180 : 0) {
      translate([0,0,0.2]) opening("flat",1.46,2.12,fill = "door",sides = TRIM);
      for (x = [-1.16,1.16]) translate([x,0,1.04]) sash_window(0.49,1.15,panes = [2,2],sides = TRIM);
    }
  }
}

// The gap between the two enclosing walls faces the south approach.
part("house") translate([9.6,-24.4,0]) rotate(-31.8) {
  material("granite-rubble") for (x = [0,2.48]) translate([x,0,0.45]) cube([0.45,0.57,2.57],center = true);
  material("pale-granite") for (x = [0,2.48]) translate([x,0,1.76]) cube([0.53,0.64,0.13],center = true);
  material("timber") {
    for (z = [0.61,0.88,1.15,1.42]) box([0.14,-0.05,z],[2.32,0.05,z+0.08]);
    for (x = [0.26,2.2]) box([x,-0.08,0.48],[x+0.09,0.08,1.52]);
    translate([0.3,-0.05,0.63]) rotate([0,-24,0]) cube([2.13,0.08,0.095]);
  }
}

// A separate store beside the courtyard, OSM 233486722. The single pitch
// falls towards the yard. A plane fitted to 176 distinct returns from the 2024
// flight gives z = 3.018 + 0.299y - 0.003x in this frame.
// The tall blind wall and two end windows show in commons-165699201.
// The other face, with a door and three windows, is in commons-170891361.
part("store") translate([0,19.75,0]) rotate(57.5) {
  openings() {
    material("granite-rubble") hull() {
      box([-7.69,-2.55,-1.82],[6.7,-2.51,2.19]);
      box([-7.69,1.88,-1.82],[6.7,1.93,3.53]);
    }
    for (x = [-3.19,-0.41,4.78])
      translate([x,-2.55,0.23]) sash_window(1.07,1.31,panes = [3,2],sides = TRIM,sill = TRIM,lintel = TRIM);
    translate([2.42,-2.55,-0.51]) opening("flat",1.01,2.06,fill = "door",sides = TRIM,ring = TRIM);
    // The single white sash at the opposite end of the store is visible
    // just above the wall on the left of commons-170505134.
    translate([-7.69,-0.1,0.65]) rotate(-90)
      sash_window(1.22,1.37,panes = [3,2],frame = "fresh-white-paint",sides = TRIM,
        sill = TRIM,lintel = TRIM,ring = "pale-granite",ring_width = 0.105);
    for (y = [-1.41,0.63]) translate([6.7,y,0.32]) rotate(90)
      sash_window(0.87,1.12,panes = [2,2],sides = TRIM,sill = TRIM,lintel = TRIM);
  }
  material("weathered-slate") translate([-7.79,-2.73,2.05]) rotate([16.63,0,0]) cube([14.62,4.97,0.16]);
  material("granite-rubble") box([-7.79,1.57,-1.81],[6.82,2.11,3.56]);
  material(TRIM) box([-7.83,1.52,3.51],[6.85,2.16,3.65]);
}

// Old Light Cottage is the small gable on the left in commons-165699201.
// The 2024 points put the ridge 3.94 m above the tower datum. Its line
// differs by about two degrees from the axis of the mapped rectangle.
// The north window, coping and gutter are estimated from the photograph.
part("cottage") translate([32.53,2.73,0]) rotate(-26.81) {
  openings() {
    house([-2.12,-4.0],[2.12,4.0],2.36,3.82,"granite-rubble","slate",along = "y",overhang = 0.12,base = -0.86);
    translate([0,4.0,0.51]) rotate(180)
      sash_window(1.08,1.49,panes = [2,1],sides = TRIM,sill = TRIM,lintel = TRIM);
  }
  for (s = [-1,1]) {
    material("weathered-lead") translate([s*2.24,-4.11,2.32]) rotate([-90,0,0])
      cylinder(r = 0.081,h = 8.22,$fn = 9);
    material(TRIM) translate([0,-3.98,3.88]) rotate([0,s*34.55,0])
      translate([s*1.34,0,0]) cube([2.73,0.29,0.23],center = true);
  }
}

// Wall tops above the tower datum, following the high returns in strips
// centred on the OSM walls. The joins and sizes of the coping are estimates.
module yard_wall(stations) {
  for (j = [0:len(stations)-2]) {
    a = stations[j];
    b = stations[j+1];
    dx = b.x-a.x;
    dy = b.y-a.y;
    span = norm([dx,dy]);
    count = round(span/0.332);
    translate([a.x,a.y,a.z]) rotate(atan2(dy,dx)) {
      material("granite-rubble") hull() {
        box([-0.056,-0.26,-2.16],[0.03,0.26,-0.18]);
        translate([span,0,b.z-a.z]) box([-0.03,-0.26,-2.16],[0.056,0.26,-0.18]);
      }
      for (i = [0:count-1]) {
        k = i+37*j;
        l = (i+(i ? 0.22*sin(k*77) : 0))*span/count;
        r = (i+1+(i+1 < count ? 0.22*sin((k+1)*77) : 0))*span/count;
        t = (l+r)/(2*span);
        h = 0.055*sin(141*k)+0.032*cos(99*k);
        material(k%5 == 1 ? "lichened-stone" : k%3 ? "pale-granite" : STONE)
          translate([(l+r)/2,0,t*(b.z-a.z)]) rotate([6*sin(29*k),10*cos(107*k),4*sin(47*k)])
            hull() {
              translate([0,0,-0.28]) cube([r-l,0.535,0.12],center = true);
              translate([0,0,-0.135]) cube([r-l-0.014,0.53+0.028*cos(35*k),0.125],center = true);
              translate([0.04*sin(91*k),0,h]) cube([(r-l)*0.77,0.397,0.055],center = true);
            }
      }
    }
  }
}
part("yard") {
  yard_wall([[-4.94,14.17,1.16],[-6.75,12.08,0.88],[-9.8,6.8,0.61],[-14,-0.47,0.6],
    [-17.13,-5.89,0.47],[-16.29,-8.59,0.65],[-9.54,-12.75,0.94],[-6.08,-14.42,1.02],
    [-2.51,-16.39,0.83],[0.52,-18.32,0.84],[3.2,-20.38,1.48],[5.57,-21.94,1.51],[9.64,-24.45,1.5]]);
  // The mapped stile, OSM node 391935933, coincides with a drop in
  // 2024 returns and a break in the north wall in commons-165699201.
  yard_wall([[32.81,7.25,1.2],[26.68,10.55,1.16],[22.14,13.64,1.24]]);
  yard_wall([[20.94,14.66,0.89],[20.02,15.05,1.16],[16.3,17.15,1.37],
    [10.98,20.78,1.18],[6.49,24.36,1.18]]);
  translate([21.51,14.22,0]) rotate(146.88) {
    material("granite-rubble") for (side = [-1,1])
      translate([side*0.641,0,-0.036]) cube([0.274,0.53,2.21],center = true);
    material("timber") {
      for (side = [-1,1]) translate([side*0.49,0,0.21]) cube([0.1,0.14,1.46],center = true);
      for (z = [-0.07,0.22]) translate([0,0,z]) cube([1.13,0.19,0.09],center = true);
    }
  }
}

// The default outline of way 233486721 has an assumed timber roof.
// The north photograph shows a low stone structure. Sixteen 2024
// returns on the flat top give a median height of 139.52 m ODN.
part("platform") translate([4.94,59.51,-3.52]) rotate(-5) {
  material("granite-rubble") box([-1.34,-1.22,-1.16],[1.34,1.22,-0.13]);
  material("granite-courses") box([-1.36,-1.24,-0.17],[1.36,1.24,0]);
  for (s = [-1,1], i = [0:5])
    material(i%3 == 1 ? "pale-granite" : "lichened-stone")
      translate([-1.1+i*0.44,s*1.18,-0.15]) rotate(7*sin(i*63))
        rough_stone([0.51,0.33,0.13+0.04*cos(i*89)],91+i,sunk = 0.25);
}
