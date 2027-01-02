use <openheritage-1.scad>

// Metres above the lawn. Local north is up the garden towards the lane.
$fn = 56;
R = 2.61;
EAVES = 10.51;
SECOND = 3.10;
STONE = "granite-rubble";
EDGE = "warm-granite";
ROOF = "slate";
IRON = "black-iron";

module ring(z, radius, h, finish) {
  material(finish) translate([0,0,z]) cylinder(h,r=radius);
}

// Pointed lights to the main room and round-headed slits to the stair.
module light(direction, z, r, width, h, pointed=false) {
  kind = pointed ? "pointed" : "round";
  rotate([0,0,direction]) translate([0,-r,z]) {
    material(EDGE) translate([0,-.034,-.08]) slab(.18) arch(kind,width+.17,h+.16);
    material("shadow") translate([0,-.051,0]) slab(.04) arch(kind,width,h);
    material("carved-grey-stone") translate([-width/2-.11,-.13,-.095]) cube([width+.22,.26,.095]);
    if (pointed) material("silvered-timber") {
      for (i=[-1:1]) translate([i*.19-.017,-.078,0]) cube([.034,.035,h-.23-abs(i)*.21]);
      for (j=[.31:.31:h-.43]) translate([-width/2,-.08,j]) cube([width,.034,.028]);
    }
  }
}

module dormer(dir) {
  rotate([0,0,dir]) translate([0,-1.65,12.33]) {
    material("silvered-timber") slab(1.3)
      polygon([[-.46,0],[.46,0],[.46,1.04],[0,1.62],[-.46,1.04]]);
    material("shadow") translate([0,-.032,.06]) slab(.06) arch("pointed",.63,1.1);
    for (z=[.16,.39,.62,.85]) material("dark-timber")
      translate([-.31,-.07,z]) rotate([15,0,0]) cube([.62,.09,.05]);
    for (side=[-1,1]) material(ROOF)
      translate([0,-.15,1.65]) rotate([0,side*51,0])
        translate([min(0,side*.9),0,-.05]) cube([.9,1.52,.10]);
    material(EDGE) translate([0,-.1,1.62]) cylinder(.34,.056,.017,$fn=8);
  }
}

module main_tower() {
  ring(-.85,R,11.36,STONE);
  ring(0,R+.04,.37,"stained-rubble");
  ring(3.42,R+.068,.105,"carved-grey-stone");
  for (a=[0,-90,180]) light(a,1.13,R,.78,1.94,true);
  for (a=[-49,-139,132]) light(a,4.38,R,.84,2.03,true);
  light(-2,4.8,R,.15,.68);
  ring(9.98,R+.036,.17,EDGE);
  ring(10.19,R+.096,.16,"carved-stone");
  ring(10.35,R+.175,.16,"carved-grey-stone");
  material(ROOF) translate([0,0,EAVES]) cylinder(5.69,2.85,.22);
  for (i=[0:26]) {
    a=2.85-i*2.63/27;
    material("dark-slate") translate([0,0,EAVES+i*5.69/27]) cylinder(.036,a+.011,a-.011);
  }
  for (a=[-56,24,134,211]) dormer(a);
  material(IRON) translate([0,0,16.08]) {
    cylinder(1.48,.35,.039,$fn=16);
    cylinder(2.92,r=.031,$fn=8);
    translate([0,0,1.43]) sphere(.144,$fn=12);
    translate([-.57,0,2.09]) cube([1.17,.046,.047]);
    translate([0,0,2.09]) slab(.055) polygon([[-.71,0],[-.46,.115],[-.46,-.115]]);
    translate([.39,0,2.09]) slab(.055) polygon([[0,0],[.31,.18],[.31,-.18]]);
  }
}

module stair() {
  ring(-.68,1.75,11.95,STONE);
  ring(10.17,1.8,.15,EDGE);
  ring(10.32,1.88,.19,"carved-grey-stone");
  material(ROOF) translate([0,0,10.51]) cylinder(3.66,1.92,.18);
  for (z=[1.08,4.04,7.03,9.67]) light(87,z,1.75,.35,1.01);
  material(IRON) translate([0,0,14.11]) cylinder(.48,.05,.017,$fn=8);
}

translate([.39,.015,0]) {
// Short pitched saddle linking the turret and cone.
material(ROOF) translate([.81,0,10.56]) rotate([0,0,90])
  translate([0,-2.29,0]) slab(2.29) polygon([[-1.92,0],[1.92,0],[.12,3.69],[-.12,3.69]]);
main_tower();
translate([SECOND,-.21,0]) stair();
translate([2.33,-1.90,0]) rotate([0,0,22]) {
  material("old-rubble") translate([-.83,-.82,-.37]) cube([1.66,1.63,2.61]);
  material("dark-timber") translate([-.5,-.84,-.02]) cube([1,.08,2.02]);
  material(ROOF) translate([0,0,2.22]) rotate([0,0,22.5]) cylinder(1.13,1.23,.095,$fn=8);
}
}
