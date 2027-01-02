use <openheritage-1.scad>

// Lundy South Light. The Environment Agency's 2024 flight gives the gallery,
// lantern, room heights and offsets in metres relative to the tower.
// Glazing, railings and openings estimated from commons-170504870.
W = "white-render";
T = "fresh-white-paint";
GALLERY = 7.31;
LANTERN = 2.35;

module rim(r,z,h,thick = 0.07) {
  translate([0,0,z]) difference() {
    cylinder(h = h,r = r,$fn = 32);
    translate([0,0,-0.02]) cylinder(h = h+0.04,r = r-thick,$fn = 32);
  }
}
module rail(r,z) {
  material(T) {
    for (a = [0:18:359]) rotate(a) translate([r-0.025,0,z-0.06]) cylinder(h = 1.19,r = 0.045,$fn = 6);
    for (h = [0.32,0.68,1.04]) rim(r,z+h,0.052);
  }
}
module station(x0,y0,x1,y1,h,base = -1.4) {
  material(W) box([x0,y0,base],[x1,y1,h-0.05]);
  material(T) {
    box([x0-0.13,y0-0.13,h-0.28],[x1+0.13,y1+0.13,h-0.12]);
    difference() {
      box([x0,y0,h-0.13],[x1,y1,h+0.16]);
      box([x0+0.21,y0+0.21,h-0.16],[x1-0.21,y1-0.21,h+0.2]);
    }
  }
  material("weathered-lead") box([x0+0.18,y0+0.18,h-0.1],[x1-0.18,y1-0.18,h]);
}
module sash() sash_window(0.79,1.26,panes = [2,2],sides = W,sill = T);
openings() {
  material(W) turned([[3.34,-1.04],[3.34,0.57],[3.18,0.83],[2.84,GALLERY-1.24],
    [2.98,GALLERY-1.18],[2.98,GALLERY-1.02],[3.22,GALLERY-0.57],[3.58,GALLERY-0.29],[3.58,GALLERY]],40);
  for (a = [49,131,226,314]) rotate(a) translate([0,-3.045,GALLERY-3.19]) sash_window(0.59,0.89,panes = [2,1],sides = W,lintel = T,sill = T);
}
// Projecting white hoods, one to each side of the engine house.
for (a = [49,131]) rotate(a) translate([0,-2.99,GALLERY-3.19]) material(T) {
  translate([0,-0.13,0.98]) cube([1.14,0.49,0.13],center = true);
  translate([0,-0.12,-0.05]) cube([0.96,0.35,0.12],center = true);
  for (s = [-1,1]) translate([s*0.39,-0.14,0.42]) cube([0.14,0.28,0.99],center = true);
}
rail(3.43,GALLERY);
translate([0,0,GALLERY]) {
  material(T) turned([[LANTERN+0.17,-0.05],[LANTERN+0.17,1.12],[LANTERN+0.24,1.2],[LANTERN+0.24,1.33]],32);
  material("window-glass") translate([0,0,1.31]) cylinder(r = LANTERN,h = 3.45,$fn = 32);
  material(T) {
    // Two crossing sets of bars, each built of short chords.
    for (a = [0:22.5:359], s = [-1,1], i = [0:3]) hull()
      for (j = [i,i+1]) rotate(a+s*11.25*j) translate([LANTERN,0,1.29+0.87*j]) sphere(r = 0.031,$fn = 5);
    rim(LANTERN+0.24,4.68,0.16,0.35);
  }
  material(T) turned([[2.54,4.7],[2.54,4.97],[1.31,5.03],[1.31,7.24],[1.42,7.33],[1.42,7.48],[0.38,7.56]],32);
  rail(2.13,4.94);
  // Four flared mouths sit to one side of the ventilator in the view
  // from the engine house. The end of each cone is recessed behind its rim.
  material(T) {
    for (y = [1.03,1.67]) translate([0.6,y,4.94]) cylinder(r = 0.053,h = 2.45,$fn = 8);
    for (z = [5.3,5.94,6.58,7.22]) {
      translate([0.46,1.29,z]) cube([1.27,0.18,0.13],center = true);
      translate([0.77,1.33,z]) rotate([0,89,-3]) difference() {
        cylinder(r1 = 0.09,r2 = 0.307,h = 0.93,$fn = 18);
        translate([0,0,0.19]) cylinder(r1 = 0.05,r2 = 0.265,h = 0.75,$fn = 18);
      }
    }
    for (x = [-0.66,0.71]) translate([x,-1.55,4.92]) cylinder(h = 2.41,r = 0.04,$fn = 7);
    for (z = [5.55,6.39,7.23]) translate([0,-1.55,z]) cube([1.42,0.07,0.067],center = true);
  }
  material("shadow") for (z = [5.3,5.94,6.58,7.22])
    translate([1.55,1.29,z+0.01]) rotate([0,89,-3]) cylinder(r = 0.209,h = 0.016,$fn = 18);
  material("gold-paint") {
    translate([0,0,7.48]) cylinder(h = 0.94,r = 0.045,$fn = 8);
    translate([0,0,8.29]) cube([1.3,0.08,0.14],center = true);
  }
}

// The engine house roof has two long skylights looking down on it from the east.
station(2.23,-4.34,9.36,3.99,3.71);
for (y = [-1.96,1.68]) translate([5.7,y,3.74]) {
  material("aluminium") cube([1.64,2.82,0.17],center = true);
  material("window-glass") cube([1.54,2.71,0.22],center = true);
  material("weathered-lead") for (i = [-1,1]) translate([0,i*0.45,0.108])
    cube([1.53,0.029,0.019],center = true);
}
// The covered passage rises from the tower to the accommodation block.
material(W) hull() {
  box([-10.67,-1.26,-1.05],[-10.57,1.24,4.82]);
  box([-2.51,-1.26,-1.05],[-2.36,1.24,3.73]);
}
material(T) hull() {
  box([-10.53,-1.38,4.73],[-10.46,1.36,4.95]);
  box([-2.48,-1.38,3.62],[-2.42,1.36,3.84]);
}
openings() {
  station(-18.31,-8.37,-10.36,7.31,5.49,0.26);
  for (y = [-5.6,-2.73,2.24]) translate([-10.36,y,2.69]) rotate(90) sash();
  translate([-10.36,5.41,1.57]) rotate(90) opening("flat",1.16,2.49,fill = "blue-green-paint",sides = T);
}
station(-20.32,-1.94,-18.21,0.53,4.48,0);
material("turquoise-paint") box([-10.37,-8.39,1.53],[-10.3,7.32,2.13]);

// The open rectangle in the survey has returns at about a metre round its edges.
material("granite-rubble") {
  box([-8.36,4.63,-1.18],[-1.29,5.08,0.96]);
  box([-8.36,11.67,-1.18],[-1.29,12.08,1.04]);
  box([-1.64,4.83,-1.18],[-1.23,11.73,1.01]);
  box([-8.43,4.49,-1.18],[-8.09,11.82,1.22]);
  box([-8.47,-25.71,-1.23],[-8.08,-1.26,1.26]);
  box([-8.47,1.25,-1.23],[-8.08,19.21,1.26]);
}
// The high edge runs from about [-20,-25] to [-15,-21] at z = 3.5
// in the 2024 flight. It faces south over the cliff. The paired rows
// and light metal frame are visible in commons-126672963.
translate([-17.39,-23.73,2.7]) rotate(-50) {
  material("aluminium") for (y = [-2.46,0,2.46]) {
    translate([-0.52,y,-1.49]) cylinder(h = 2.15,r = 0.052,$fn = 8);
    translate([-0.53,y,-0.82]) rotate([0,88,0]) cylinder(h = 1.12,r = 0.04,$fn = 8);
  }
  rotate([0,49,0]) {
    material("aluminium") cube([2.15,6.57,0.096],center = true);
    material("dark-blue-paint") for (x = [-0.525,0.525],i = [-2.5:1:2.5])
      translate([x,1.08*i,0.052]) cube([1.012,1.036,0.04],center = true);
  }
}
// Stock fence flanking the panel. Returns near x = -18 and -14 reach
// about 2.8 m, 1.2 m above the turf. Spacing and wires are estimated.
for (path = [[[-18.39,-21.65],[-18.18,-16.07]],[[-14.78,-20.57],[-14.1,-17.55]],
             [[-14.76,-20.56],[-12.8,-25.2]]]) {
  stand(path[0],path[1]) {
    run = norm(path[1]-path[0]);
    posts = ceil(run/2.15);
    material("timber") for (i = [0:posts]) translate([run*i/posts,0,2.01])
      cube([0.102,0.098,1.67],center = true);
    material("iron") for (z = [1.92,2.27,2.68]) translate([0,0,z]) cube([run,0.015,0.016]);
  }
}
// Low flat roof on the higher side and a second open enclosure on the sea side.
// The flat top by the helipad is almost flush with the upper terrace.
// The survey puts it at 7.47 m. The exposed edge is estimated.
material("granite-rubble") box([19.79,-2.12,3.66],[24.29,4.43,7.42]);
material("weathered-lead") box([19.71,-2.16,7.32],[24.36,4.48,7.55]);
material("granite-rubble") {
  for (x = [1.21,5.59]) box([x,13.96,-1],[x+0.42,18.31,3.97]);
  box([1.21,13.89,-1],[5.97,14.31,3.89]);
  box([1.21,17.99,-1],[5.98,18.38,2.14]);
}
material("shadow") for (y = [-3.34,-1.91,-0.48,0.95,2.38]) box([9.35,y,0.39],[9.39,y+0.77,0.96]);

// Sills, plinth and drainpipes seen from the engine house.
material("turquoise-paint") {
  for (y = [-5.6,-2.73,2.24]) box([-10.4,y-0.47,2.56],[-10.18,y+0.47,2.73]);
  for (y = [-7.94,6.89]) translate([-10.2,y,1.41]) cylinder(h = 3.9,r = 0.066,$fn = 8);
}
