use <openheritage-1.scad>

// x runs down the nave towards the chancel, y towards the clock.
// Roof planes, west tower and turret measured on EA 2024 flight SS14.
// West gable and north wall from commons-171255196 and commons-107127762.
W = "granite-courses";
T = "pale-granite";
R = "slate";
NAVE = 11.86;
CHANCEL = 10.5;
BELLS = 18.96;

module pair(w = 1.68,h = 2.84) {
  tracery_window(w,h,lights = 2,depth = 0.25,stone = T,bar = 0.135,sides = T,sill = T);
}
module coped(end,w,eaves,ridge) {
  translate(end) rotate(90) gable(w,eaves,ridge,W,coping = T,up = 0.17,thick = 0.29);
}
module rose() {
  round_window(1.46,1.46,bars = "petals",count = 8,frame = T,glass = "shadow",sides = T,ring = T,ring_width = 0.18);
}
openings() {
  union() {
    house([-7.85,-4.44],[8.4,4.44],6.56,NAVE,W,R,overhang = 0.09,base = -1.1);
    house([8.2,-3.62],[17.24,3.62],5.79,CHANCEL,W,R,overhang = 0.08,base = -1.2);
    material(W) {
      box([-8,-4.56,-1.2],[8.42,4.56,1.35]);
      box([8.1,-3.76,-1.2],[17.34,3.76,0.84]);
      box([-7.92,-4.52,2.49],[8.42,4.52,2.66]);
    }
  }
  // Two lights over the north walk, the rest of the bays on the south.
  for (x = [1.39,6.1]) translate([x,4.44,2.72]) rotate(180) pair();
  for (x = [-5.72,-1.41,2.59,6.37]) translate([x,-4.44,2.72]) pair();
  for (x = [10.51,14.89]) translate([x,-3.62,2.34]) pair(1.47,2.45);
  translate([-7.85,0,0]) rotate(-90) {
    for (s = [-1,1]) translate([s*0.83,0,2.69]) opening("pointed",1.03,3.54,fill = "leaded-panes",sides = T,ring = T);
    translate([0,0,6.85]) rose();
  }
}
difference() {
  coped([-7.81,0,0],8.92,6.56,NAVE);
  material(T) translate([-7.9,0,7.58]) rotate([0,90,0]) cylinder(h = 0.94,r = 1,center = true,$fn = 32);
}
coped([8.46,0,0],8.92,6.56,NAVE);
coped([17.31,0,0],7.3,5.79,CHANCEL);
// North vestry and the little lean-to with the red door.
openings() {
  house([8.16,2.14],[13.47,8.77],4.53,8.07,W,R,along = "y",overhang = 0.12,base = -1.2);
  translate([10.82,8.77,1.31]) rotate(180) pair(1.64,2.68);
}
translate([10.82,8.82,0]) rotate(180) gable(5.35,4.53,8.07,W,coping = T,up = 0.19,thick = 0.26,finial = true);
openings() {
  union() {
    material(W) box([13.25,3.52,-1.15],[15.17,6.83,3.14]);
    material(R) translate([13.18,6.97,4.83]) rotate([0,42,0]) box([0,-3.47,0],[2.81,0,0.15]);
  }
  translate([14.24,6.83,0.41]) rotate(180) opening("flat",0.94,2.16,fill = "red-door",sides = T);
}
material("granite") for (i = [0:6]) box([13.52,6.78,-1.2],[15.06,7.06+i*0.26,0.41-i*0.17]);

// Porch, belfry and the stair turret, set against the north side.
module stage(w,z,h) {
  material(T) translate([0,0,z]) cube([w,w,h],center = true);
}
translate([-4.64,7.54,0]) {
  openings() {
    union() {
      tower([[-3.17,-3.17],[3.17,-3.17],[3.17,3.17],[-3.17,3.17]],-1.2,BELLS,19.63,20.23,W,
        thick = 0.41,merlon = 0.87,gap = 0.76);
      for (z = [1.45,7.6,11.79,18.94]) stage(6.59,z,0.19);
      stage(6.69,0.18,1.76);
    }
    translate([0,3.17,0]) rotate(180) {
      translate([0,0,0.54]) opening("pointed",2.73,3.64,depth = 1.3,fill = "shadow",sides = T,ring = T,ring_width = 0.28);
      translate([0,0,5.09]) opening("pointed",0.81,1.52,depth = 0.28,fill = "granite",sides = T,ring = T);
    }
    for (a = [0:90:270]) rotate(a) translate([0,-3.17,0]) {
      for (s = [-1,1]) translate([0.69*s,0,12.64])
        opening("pointed",1.06,4.77,depth = 0.25,fill = "shadow",sides = T,ring = T,ring_width = 0.15);
      if (a == 270) for (z = [5.41,9.33]) translate([0,0,z]) opening("flat",0.13,0.95,fill = "shadow",sides = T);
    }
  }
  for (a = [0:90:270]) rotate(a) {
    material("slate") for (s = [-1,1],z = [12.88:0.63:16.2])
      translate([s*0.69,-3.17,z]) rotate([27,0,0]) cube([1.07,0.55,0.11],center = true);
    material(T) {
      for (i = [-2:2]) translate([0.85*i,-3.19,17.95]) cube([0.4,0.19,0.28],center = true);
      translate([0,-3.19,18.16]) cube([4.21,0.23,0.16],center = true);
    }
  }
  translate([0,3.18,9.8]) rotate(180) {
    // The dial is set in a projecting stone ring below the belfry.
    // See commons-107127762 and commons-117846938.
    material("granite") rotate([90,0,0])
      turned([[1.01,-0.046],[1.01,0.01],[0.93,0.065],[0.92,0.083]],40);
    material("speckled-granite") rotate([90,0,0]) difference() {
      cylinder(h = 0.114,r = 0.879,$fn = 40);
      translate([0,0,-0.01]) cylinder(h = 0.14,r = 0.772,$fn = 40);
    }
    material("black-clock-dial") rotate([90,0,0]) cylinder(h = 0.14,r = 0.78,$fn = 40);
    translate([0,-0.16,0]) clock_hands() {
      material("white-paint") clock_hand(0.43,0.066);
      material("white-paint") clock_hand(0.62,0.043,out = 0.06);
    }
  }
  material("timber") for (i = [-6:6]) translate([i*0.19,2.03,0.54]) cube([0.1,0.08,1.38]);
  material("timber") for (z = [0.86,1.72]) translate([0,2.02,z]) cube([2.66,0.12,0.12],center = true);
  material("granite") {
    for (i = [0:4]) box([-1.57,3,-1.03],[1.57,3.6+i*0.31,0.55-0.17*i]);
    for (s = [-1,1]) translate([s*1.59,3.9,0.06]) rotate([-24,0,0]) cube([0.23,2,0.81],center = true);
  }
  translate([2.87,-2.96,0]) tower([[-0.88,-0.88],[0.88,-0.88],[0.88,0.88],[-0.88,0.88]],-0.85,20.52,21.16,21.92,W,
    thick = 0.24,merlon = 0.53,gap = 0.34,string = 18.93);
  material("white-paint") translate([1.9,-1.47,BELLS-0.1]) cylinder(h = 6.14,r = 0.047,$fn = 8);
}

// Dark stone cross set into the west gable above the rose.
material("blackened-stone") {
  box([-8.125,-0.116,8.68],[-7.92,0.116,10.96]);
  box([-8.125,-1.12,9.66],[-7.92,1.12,9.87]);
  box([-8.125,-2.04,8.64],[-7.92,2.04,8.81]);
}


// Projecting mouldings on the west lancets and the two stages of the
// rose window are visible in commons-171255196.
translate([-8.036,0,0]) rotate(-90) material(T) {
  for (s = [-1,1]) {
    translate([s*0.83,-0.02,2.69]) slab(0.12,0.079) difference() {
      arch("pointed",1.47,3.85);
      translate([0,-0.02]) arch("pointed",1.26,3.73);
    }
  }
  translate([0,0,7.58]) rotate([90,0,0]) difference() {
    cylinder(h = 0.11,r = 1.04,$fn = 32);
    translate([0,0,-0.02]) cylinder(h = 0.2,r = 0.905,$fn = 32);
  }
  translate([0,-0.03,2.56]) cube([3.41,0.27,0.19],center = true);
}
