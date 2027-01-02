use <openheritage-1.scad>

// Lundy North Light. The Environment Agency's 2024 flight gives the gallery,
// lantern, room heights and offsets in metres relative to the tower.
// Glazing, railings and openings estimated from commons-141638611.
W = "white-render";
T = "fresh-white-paint";
GALLERY = 8.82;
LANTERN = 2.23;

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
module sash() sash_window(0.91,1.42,panes = [2,2],sides = W,sill = T,lintel = T);
openings() {
  material(W) turned([[3.34,-1.04],[3.34,0.57],[3.18,0.83],[2.84,GALLERY-1.24],
    [2.98,GALLERY-1.18],[2.98,GALLERY-1.02],[3.22,GALLERY-0.57],[3.58,GALLERY-0.29],[3.58,GALLERY]],40);
  for (a = [-90,90]) rotate(a) translate([0,-3.01,GALLERY-3.72]) sash_window(0.63,1.01,panes = [2,1],sides = W,lintel = T,sill = T);
}
rail(3.43,GALLERY);
translate([0,0,GALLERY]) {
  material(T) turned([[LANTERN+0.17,-0.05],[LANTERN+0.17,1.12],[LANTERN+0.24,1.2],[LANTERN+0.24,1.33]],32);
  // Light passes through the lantern on the sea view.
  material("glass") rim(LANTERN,1.31,3.45,0.035);
  material("white-paint") translate([0,0,1.2]) cylinder(r = 0.28,h = 1.89,$fn = 16);
  material("gold-paint") translate([0,0,2.9]) cylinder(r = 0.41,h = 0.64,$fn = 16);
  material(T) {
    // Two crossing sets of bars, each built of short chords.
    for (a = [0:22.5:359], s = [-1,1], i = [0:3]) hull()
      for (j = [i,i+1]) rotate(a+s*11.25*j) translate([LANTERN,0,1.29+0.87*j]) sphere(r = 0.042,$fn = 6);
    rim(LANTERN+0.24,4.68,0.16,0.35);
  }
  material(T) translate([0,0,4.74]) dome(2.45,2.12,32,9);
  material("iron") turned([[0.42,6.68],[0.42,7.11],[0.26,7.23],[0.06,7.35],[0.06,7.67]],12);
  rail(2.31,4.8);
}

// Rectangular quarters on the uphill side and the stepped connecting passage.
openings() {
  station(-4.25,-24.28,5.71,-10.55,6.76,1.25);
  for (s = [-1,1],y = [-12.46,-16.02,-20.87]) translate([s > 0 ? 5.71 : -4.25,y,4.1]) rotate(90*s) sash();
}
station(-0.44,-26.11,1.93,-24.13,6.07,1.96);
openings() {
  union() {
    material(W) hull() {
      box([-1.03,-11.06,-0.74],[1.19,-10.98,6.37]);
      box([-1.03,-2.61,-0.74],[1.19,-2.53,4.33]);
    }
    material(T) translate([-1.16,-11,6.24]) rotate([-13.5,0,0]) cube([2.48,8.79,0.21]);
  }
  for (y = [-9.65,-7.41,-5.15]) translate([1.19,y,2.39-y*0.23]) rotate(90)
    sash_window(0.72,1.06,panes = [2,2],sides = W,sill = T,lintel = T);
}
station(-1.07,2.7,1.11,6.8,4.11);
openings() {
  station(-5.97,6.35,5.54,14.61,4.07);
  for (s = [-1,1],y = [8.23,11.68]) translate([s > 0 ? 5.54 : -5.97,y,1.17]) rotate(90*s) sash();
  translate([3.33,6.35,0.2]) opening("flat",1.88,2.32,fill = "teal-paint",sides = T);
}
material(W) translate([-1.21,14.48,-2.6]) cylinder(h = 6.7,r = 2.37,$fn = 20);
station(-3.46,14.06,1.47,21.04,5.44,-3.16);
material("window-glass") box([-3.25,21.03,0.34],[1.26,21.08,5.25]);
material(T) {
  for (i = [0:6]) translate([-3.24+i*0.745,21.09,0.28]) cube([0.07,0.06,5.03]);
  for (z = [0.5:0.8:5.31]) translate([-3.31,21.09,z]) cube([4.66,0.06,0.08]);
  for (x = [-3.3,1.29]) {
    for (y = [16:1.12:20.9]) translate([x,y,5.39]) cylinder(h = 1.35,r = 0.045,$fn = 8);
    for (z = [6.14,6.68]) translate([x,18.24,z]) cube([0.065,4.62,0.065],center = true);
  }
  for (x = [-3.3:1.13:1.3]) translate([x,20.74,5.39]) cylinder(h = 1.35,r = 0.045,$fn = 8);
  for (z = [6.14,6.68]) translate([-1,20.74,z]) cube([4.66,0.08,0.07],center = true);
  for (x = [-4.75,3.87]) translate([x,9,3.99]) cylinder(h = 0.62,r = 0.35,$fn = 12);
}

// The seaward photograph shows a tilted array and a short mast inside the roof rail.
material("iron") {
  for (x = [-2.25,0.24]) translate([x,19.07,5.35]) cylinder(h = 1.83,r = 0.076,$fn = 8);
  translate([-1.55,20,5.33]) cylinder(h = 3.24,r = 0.078,$fn = 8);
  for (z = [7.08,7.59]) translate([-1.55,20,z]) cube([0.95,0.11,0.08],center = true);
}
translate([-1,18.39,6.55]) rotate([36,0,0]) {
  material("aluminium") cube([3.43,2.51,0.15],center = true);
  material("dark-blue-paint") for (i = [-1:1],j = [-1,1])
    translate([1.12*i,0.61*j,0.08]) cube([1.07,1.16,0.08],center = true);
}
material("teal-paint") {
  box([5.5,6.33,-0.52],[5.58,14.64,0.46]);
  box([-5.99,6.36,-0.52],[-5.91,14.64,0.46]);
}

// The green doors and rough retaining wall are seen on the approach in
// commons-170505508 and commons-170505608. The door widths are estimates.
material("teal-paint") {
  box([0.04,-26.18,2.82],[1.4,-26.09,5.63]);
  box([-0.51,-26.44,5.6],[2,-24.62,5.79]);
  box([3.01,-24.34,2.78],[4.15,-24.26,5.55]);
  box([2.87,-24.59,5.5],[4.32,-24.2,5.64]);
  box([5.69,-24.29,2.69],[5.75,-10.56,3.22]);
  box([1.7,6.31,-0.1],[5.55,6.38,0.34]);
}
material("granite-rubble") {
  box([6.89,-21.93,1.21],[7.34,-10.1,3.69]);
  box([3.5,-10.56,0.87],[7.33,-10.1,3.69]);
}

// The flat roof at the edge of the promontory is 3.3 m below the tower
// datum. The chimney reaches -2.23 m. The sea view shows a dark opening.
translate([-9.18,36.7,0]) rotate(27) {
  openings() {
    material("granite") box([-1.71,-1.63,-8.28],[1.71,2.26,-3.5]);
    translate([1.71,0.49,-6.58]) rotate(90) opening("flat",0.99,2.17,fill = "shadow",sides = "granite");
    translate([-0.26,2.26,-5.59]) rotate(180) opening("flat",0.75,1.14,fill = "window-glass",sides = "granite");
  }
  material("lead") box([-1.93,-1.83,-3.55],[1.93,2.49,-3.33]);
  material("granite") box([-0.67,-1.06,-3.49],[-0.04,-0.44,-2.24]);
  material("pale-granite") box([-0.78,-1.16,-2.36],[0.05,-0.33,-2.21]);
}
// The shelf breaks into inclined slabs on the east and north faces.
// The 2024 flight gives heights in metres above the tower datum, on
// a 3 m grid from [-12,-27] to [51,51]. Each value is the median of
// the nearest six returns. Only the bare slopes use the grid.
// Joint spacing and the patches between rocks follow commons-141638611.
shelf = [
  [6.0,5.7,2.9,2.9,4.1,2.9,2.9,3.5,3.5,3.5,2.4,0.5,-1.6,-3.5,-5.8,-7.5,-9.2,-11.7,-13.1,-14.7,-15.7,-16.5],
  [5.8,6.1,2.9,6.8,6.8,6.9,5.8,3.2,3.1,2.7,1.4,-0.8,-2.5,-4.6,-8.2,-11.1,-13.0,-14.3,-15.8,-18.5,-19.4,-21.4],
  [5.6,5.4,2.9,6.8,6.8,6.8,6.8,2.9,2.8,1.6,0.5,-1.4,-3.4,-6.3,-9.6,-13.9,-17.0,-18.8,-18.9,-23.0,-24.4,-24.6],
  [5.4,5.1,2.9,6.8,6.8,6.8,4.8,2.5,2.3,1.1,-0.3,-2.2,-4.3,-7.1,-10.0,-14.1,-19.6,-25.4,-27.7,-28.2,-28.0,-29.8],
  [5.0,4.9,2.9,6.8,6.8,6.8,2.9,2.0,1.9,1.5,-0.7,-2.8,-5.1,-8.2,-10.3,-12.9,-17.3,-23.8,-30.9,-34.5,-36.2,-37.6],
  [4.5,5.8,2.9,6.8,6.8,6.8,2.9,1.4,1.2,0.8,-0.7,-2.7,-5.2,-7.8,-10.8,-13.0,-16.6,-19.3,-23.4,-29.1,-37.7,-42.3],
  [4.9,3.5,2.6,2.0,5.6,2.7,3.5,1.0,0.3,-0.3,-0.7,-3.0,-5.4,-7.7,-9.8,-12.4,-15.0,-18.6,-21.9,-24.6,-28.9,-41.9],
  [-0.0,0.4,0.8,1.2,5.0,2.0,1.9,0.5,-0.2,-0.6,-1.3,-3.8,-6.0,-8.3,-10.8,-12.8,-16.6,-19.9,-23.6,-26.3,-29.0,-34.2],
  [-0.1,-0.1,0.1,0.1,7.0,1.1,1.1,0.3,-0.4,-0.7,-2.6,-4.5,-7.1,-9.2,-12.2,-14.9,-17.7,-22.2,-25.0,-28.5,-30.7,-33.0],
  [0.0,0.0,0.0,7.0,15.3,13.1,0.2,0.1,-0.3,-0.9,-3.4,-5.4,-7.9,-9.9,-12.3,-15.5,-18.6,-22.6,-26.2,-32.6,-35.4,-36.7],
  [-0.1,0.0,0.1,0.2,4.7,0.0,0.3,-0.2,-0.4,-1.5,-3.9,-5.9,-8.7,-10.7,-12.9,-16.0,-18.9,-21.6,-26.1,-31.3,-30.4,-30.5],
  [-0.4,0.4,0.0,2.1,4.3,4.1,3.5,-0.5,-0.8,-2.8,-5.0,-6.7,-9.3,-11.5,-13.5,-15.8,-18.0,-20.9,-24.1,-25.9,-27.7,-30.0],
  [-0.0,0.9,1.1,4.1,4.1,4.1,3.5,-0.9,-2.0,-3.7,-6.0,-7.7,-10.2,-12.2,-14.1,-16.1,-17.8,-21.2,-22.6,-24.5,-27.0,-31.0],
  [-1.9,1.9,2.3,4.1,4.1,4.1,3.5,-1.2,-3.4,-4.9,-7.0,-8.7,-11.1,-13.0,-14.6,-16.7,-18.3,-20.0,-23.1,-25.6,-28.3,-31.1],
  [-2.9,-1.1,0.0,1.9,5.0,0.0,0.8,-1.8,-4.4,-6.1,-8.2,-9.6,-12.1,-13.9,-15.2,-17.1,-19.1,-20.7,-23.1,-25.8,-28.1,-31.1],
  [-3.8,-1.9,-0.7,5.7,5.7,-0.6,-1.1,-2.3,-4.4,-6.8,-8.9,-10.9,-12.9,-14.7,-16.3,-18.2,-19.6,-21.1,-23.3,-26.4,-28.7,-31.2],
  [-4.8,-2.6,-0.9,-0.5,-0.5,-0.7,-1.1,-2.8,-5.0,-7.3,-9.3,-11.5,-13.7,-15.6,-17.4,-19.2,-20.8,-22.4,-26.0,-28.2,-29.7,-32.1],
  [-5.3,-2.8,-0.8,-0.4,-0.5,-0.7,-1.8,-3.3,-4.9,-7.8,-10.2,-12.3,-14.4,-16.2,-18.1,-20.2,-22.0,-24.8,-29.4,-31.0,-33.4,-34.0],
  [-5.7,-2.9,-1.3,-0.6,-0.7,-1.5,-4.6,-5.0,-6.4,-7.7,-9.1,-10.1,-15.6,-16.8,-19.1,-21.1,-22.9,-26.6,-31.9,-34.7,-41.8,-41.5],
  [-5.8,-4.7,-2.6,-2.6,-1.4,-5.4,-5.9,-7.9,-8.9,-10.5,-11.9,-12.7,-15.4,-17.3,-19.7,-22.5,-23.7,-25.8,-29.2,-40.8,-46.3,-46.0],
  [-6.8,-6.3,-6.0,-6.2,-6.0,-6.8,-7.5,-9.8,-11.2,-12.8,-14.6,-16.2,-15.9,-19.6,-21.6,-23.0,-25.0,-26.2,-28.3,-35.4,-46.3,-46.2],
  [-7.2,-3.3,-6.8,-6.8,-7.6,-8.4,-9.2,-11.1,-12.4,-14.0,-15.8,-17.6,-19.7,-21.4,-23.2,-24.7,-25.5,-26.4,-28.7,-32.4,-34.5,-37.7],
  [-6.3,-4.4,-7.3,-7.8,-9.2,-9.9,-10.8,-11.9,-13.2,-15.5,-16.6,-18.9,-20.9,-21.7,-24.4,-26.1,-26.4,-28.5,-30.1,-33.1,-34.3,-37.6],
  [-5.5,-6.6,-8.2,-9.5,-10.9,-11.9,-12.8,-13.2,-15.7,-16.1,-17.7,-19.9,-21.5,-24.3,-36.1,-30.4,-30.1,-28.9,-32.3,-33.5,-34.5,-38.8],
  [-7.5,-7.6,-9.3,-11.1,-12.7,-13.9,-14.9,-16.0,-16.6,-18.4,-19.3,-20.9,-22.2,-24.6,-43.1,-35.0,-36.3,-33.5,-34.7,-34.1,-36.8,-41.5],
  [-9.0,-9.8,-11.0,-12.6,-14.2,-15.9,-17.0,-18.0,-19.2,-20.2,-21.2,-22.6,-24.1,-25.2,-27.7,-31.2,-33.5,-34.3,-35.8,-38.5,-46.0,-47.6],
  [-11.2,-11.4,-11.8,-14.1,-16.2,-17.5,-18.7,-19.6,-20.6,-21.6,-22.3,-23.1,-24.8,-26.5,-27.6,-28.2,-31.5,-33.6,-34.5,-37.3,-40.8,-44.2]
];
function cliff(x,y) = let(
  u = (x+12)/3, v = (y+27)/3, i = floor(u), j = floor(v), a = u-i, b = v-j)
  (1-b)*((1-a)*shelf[j][i]+a*shelf[j][i+1])+b*((1-a)*shelf[j+1][i]+a*shelf[j+1][i+1]);

// The crags descend from the upper lip to the sea as one continuous
// slope. The roll of the shelf comes from the grid. Estimate smaller
// fractures along the strike and the two projecting ribs in the sea view.
// Fade into the ground at the edges and keep clear of the hut and roofs.
NX = 60;
NY = 73;
function edge(x,y) = min(max(min(y-28.7,x+6.3),x-8.7-max(0,13-y)*0.46),
  46.5-x,46.9-y,22+y);
function crag(i,j) = let(
  rand = rands(-1,1,4,i+109*j+453),
  x = -8.5+0.93*i+0.236*rand[0], y = -23+0.97*j+0.278*rand[1],
  top = cliff(x,y), distance = edge(x,y),
  spur = max(0,1-abs(y-10-0.55*x+0.81*sin(35*x))/2.7),
  joint = 0.21*sin(47*y-17*x)+0.15*cos(105*x+36*y),
  texture = 0.31*rand[2]+0.09*rand[3]+joint,
  taper = 1.55*min(0,distance-0.84),
  h = distance < 0 ? min(top-2.5,-4) : top+0.09+texture+spur*0.46+taper)
  [x,y,h];
function at(i,j) = i+(NX+1)*j;
function triangle(i,j) = let(a = at(i,j), b = at(i+1,j), c = at(i,j+1), d = at(i+1,j+1))
  sin(173*i+37*j) < 0 ? [[a,c,d],[a,d,b]] : [[a,c,b],[b,c,d]];
// The bed follows the slope. The four edges and underside lie inside the ground.
ground = [for (j = [0:NY],i = [0:NX]) crag(i,j)];
perimeter = concat([for (i = [0:NX-1]) at(i,0)], [for (j = [0:NY-1]) at(NX,j)],
  [for (i = [NX:-1:1]) at(i,NY)], [for (j = [NY:-1:1]) at(0,j)]);
N = len(ground);
material("bare-rock") polyhedron(
  points = concat(ground,[for (pt = ground) pt-[0,0,2.6]]),
  faces = concat([for (j = [0:NY-1], i = [0:NX-1]) each triangle(i,j)],
    [for (j = [0:NY-1], i = [0:NX-1], t = triangle(i,j)) [N+t[2],N+t[1],N+t[0]]],
    [for (k = [0:len(perimeter)-1]) let(a = perimeter[k], b = perimeter[(k+1)%len(perimeter)])
      each [[a,b,N+b],[a,N+b,N+a]]]));
// The curved ladder runs over the gallery and up to the cap.
material("iron") rotate(38) {
  for (s = [-1,1]) {
    translate([0.32*s,2.83,GALLERY+0.12]) cylinder(r = 0.044,h = 4.97,$fn = 7);
    for (a = [0:12:72]) hull() for (v = [a,a+12])
      translate([s*0.32,2.83*cos(v),GALLERY+5.09+2.18*sin(v)]) sphere(r = 0.044,$fn = 7);
  }
  for (z = [0.39:0.34:5.04]) translate([0,2.83,GALLERY+z]) cube([0.68,0.06,0.06],center = true);
  for (a = [0:9:81]) translate([0,2.83*cos(a),GALLERY+5.09+2.18*sin(a)]) cube([0.68,0.06,0.06],center = true);
}
