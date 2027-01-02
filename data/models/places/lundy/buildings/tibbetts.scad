use <openheritage-1.scad>

// The lookout and its low circular enclosure, measured on the 2024 flight.
// The setting out of the sashes follows the list entry and the view from the south.
W = "granite-courses";
T = "pale-granite";
PARAPET = 3.91;
YARD = 9.92;
PLAN = [[-2.67,-4.05],[2.2,-4.05],[2.2,1.17],[3.66,2.03],[3.66,4.91],[-2.97,4.91],[-2.97,1.6],[-2.67,1.23]];

module sash() {
  sash_window(0.89,1.43,panes = [3,2],sides = T,sill = T,lintel = T);
}
openings() {
  union() {
    material(W) translate([0,0,-0.9]) linear_extrude(PARAPET+0.9) difference() {
      polygon(PLAN);
      offset(delta = -0.4) polygon(PLAN);
    }
    material("lead") translate([0,0,3.32]) linear_extrude(0.15) offset(delta = -0.24) polygon(PLAN);
    material(T) for (z = [3.26,3.83]) translate([0,0,z]) linear_extrude(0.15) difference() {
      offset(delta = 0.1) polygon(PLAN);
      offset(delta = -0.38) polygon(PLAN);
    }
  }
  translate([-0.19,-4.05,0.87]) sash();
  for (x = [-0.29,0.8]) translate([x,4.91,0.87]) rotate(180) sash();
  for (w = [[2.2,-2.89,90],[3.66,3.47,90],[-2.97,3.42,-90],[-2.67,-2.63,-90],[-2.67,0,-90]])
    translate([w[0],w[1],0.87]) rotate(w[2]) sash();
  stand(PLAN[2],PLAN[3]) translate([0.84,0,0.87]) sash();
  translate([2.2,-0.4,0.04]) rotate(90) opening("flat",1,2.29,fill = "door",sides = T,ring = T);
}
translate([-0.22,1.09,3.28]) chimney_stack([0.87,0.81],1.94,stone = W,trim = T,cap = "slab",bands = [1.41],pots = 1,pot_height = 0.92);
translate([0,0.63,0]) rotate(30) {
  material("granite-rubble") rotate_extrude(angle = 352,$fn = 72) translate([YARD-0.45,-1.2]) square([0.45,2.22]);
  // Low, nearly level coping in commons-53506899. Each stone bridges
  // the wall. Courses break irregularly and stop either side of the gate.
  count = 127;
  for (i = [0:count-1]) {
    a = 352*(i+0.17*sin(i*97))/count;
    b = 352*(i+1+0.17*sin((i+1)*97))/count;
    lip = 0.043+0.023*sin(i*81);
    material(i%7 == 0 ? "lichened-stone" : i%3 ? "pale-granite" : "granite-courses")
      rotate(a) rotate_extrude(angle = b-a-0.042,$fn = 24)
        translate([YARD-0.49,0.982]) polygon([[0,0],[0.49+lip,0],[0.48+lip,0.084],
          [0.45+lip,0.127+0.029*sin(63*i)],[0.053,0.122+0.028*cos(111*i)],[0,0.079]]);
  }
}

// The pale projecting lintels are distinct from the narrow window frames.
module surround() material(T) {
  box([-0.66,-0.23,1.43],[0.66,0.08,1.63]);
  box([-0.61,-0.2,-0.14],[0.61,0.06,0]);
  for (x = [-0.55,0.55]) translate([x,-0.06,0.71]) cube([0.15,0.17,1.46],center = true);
}
translate([-0.19,-4.05,0.87]) surround();
for (w = [[2.2,-2.89,90],[3.66,3.47,90],[-2.97,3.42,-90],[-2.67,-2.63,-90],[-2.67,0,-90]])
  translate([w[0],w[1],0.87]) rotate(w[2]) surround();
stand(PLAN[2],PLAN[3]) translate([0.84,0,0.87]) surround();
translate([0,0.63,0]) rotate(30) {
  material("timber") rotate(-4) {
    for (y = [-0.62,0.62]) translate([9.65,y,0.26]) cube([0.16,0.16,2.12],center = true);
    for (z = [0.31,0.66,1]) translate([9.65,0,z]) cube([0.088,1.36,0.076],center = true);
  }
}
