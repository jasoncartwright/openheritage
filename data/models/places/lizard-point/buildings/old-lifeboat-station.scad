use <openheritage-1.scad>

// Local X points towards the yard. Datum is the landward threshold.
// Roof and slipway gradients fitted independently to both laser flights.
HALF = 7.87;
W = 3.47;
EAVES = 3.83;
RIDGE = 7.32;
IRON = "black-iron";
WALL = "cream-render";
WOOD = "dark-timber";
BASE = "stained-concrete";

module block(x, y, z, a, b, h, finish) {
  material(finish) translate([x,y,z]) cube([a,b,h]);
}
function deck(x) = -.47 + .121*x;
module ramp_beam(x, end, y, z, w, h, finish) {
  translate([x,y,deck(x)+z]) rotate([0,-6.9,0])
    block(0,0,0,(end-x)*1.0073,w,h,finish);
}

module shell() {
  // The approach slopes under the level eaves.
  block(-HALF,-W,-1.48,2*HALF,2*W,5.31,WALL);
  translate([HALF,0,EAVES-.02]) rotate([0,0,90])
    material(WALL) slab(2*HALF) polygon([[-W,0],[W,0],[0,3.46]]);
  for (s=[-1,1]) {
    translate([0,0,RIDGE-.09]) rotate([-44*s,0,0])
      for (i=[0:25]) {
        x=-7.91+i*.61;
        block(x,min(0,s*5.17),-.085,.613,5.17,.119,"grey-paint");
        block(x,min(0,s*5.17),.015,.04,5.17,.043,"weathered-concrete");
      }
    translate([0,s*W,EAVES-.31]) rotate([0,90,0])
      material(IRON) cylinder(2*HALF,r=.079,center=true,$fn=12);
    for (x=[-HALF,HALF])
      translate([x,0,RIDGE+.07]) rotate([-44*s,0,0])
        block(-.084,min(0,s*5.21),-.24,.168,5.21,.25,"warm-granite");
    for (x=[-5.27,.09,5.35]) {
      z=deck(x)+.54;
      block(x-.59,s*W-.033,z,1.18,.066,2.13,"shadow");
      for (i=[0:4]) block(x-.51+i*.205,s*W-.059,z+.095,.188,.12,1.94,WOOD);
      block(x-.67,s*W-.114,z-.105,1.34,.23,.12,BASE);
    }
  }
  block(-HALF,-.115,RIDGE-.12,2*HALF,.23,.17,"warm-granite");
  for (s=[-1,1]) {
    // Boarded doors in broad dark reveals.
    x=s*HALF;
    z=s>0?-.04:-1.35;
    block(x-.075,-2.98,z,.15,5.96,3.26-z,"shadow");
    for (i=[0:19])
      block(x-.114,-2.85+i*.286,z,.228,.27,3.18-z,i%7==0?"timber":WOOD);
    block(x-.19,-3.32,3.17,.38,6.64,.22,IRON);
    for (w=[-.9,.9]) block(x-.14,w-.072,z,.28,.144,3.15-z,IRON);
    block(x-.09,-.44,4.16,.18,.88,1.55,"shadow");
    for (j=[0:5]) block(x-.119,-.445,4.21+j*.253,.236,.89,.068,WOOD);
  }
  // A weatherboard above the doors and mismatched replacement boards.
  block(7.99,-3.39,3.33,.18,6.78,.15,"silvered-timber");
  for (j=[0:4]) block(8.008,.78+j*.24,.82,.038,.17,1.93,"dark-timber");
  for (s=[-1,1]) {
    block(7.78,s*3.41-.06,-1.42,.12,.12,5.14,IRON);
    block(-7.84,s*3.41-.06,-1.42,.12,.12,5.14,IRON);
    block(-7.89,s*3.54-.068,-1.81,15.8,.136,.21,"weathered-concrete");
  }
  for (i=[0:2]) block(8.001,-2.08+.52*i,1.24,.035,.46,.51,i==1?"ochre-limewash":"white-paint");
}

module gallery() {
  // Timber boards and three thin iron rails on the north-west side.
  for (i=[0:25]) {
    x=-7.84+.606*i;
    block(x,3.39,deck(x)-.16,.594,1.05,.18,"silvered-timber");
    if (i%3==0) block(x,4.36,deck(x),.055,.055,1.03,IRON);
  }
  for (h=[.36,.7,1.02]) ramp_beam(-7.89,7.87,4.36,h,.046,.047,IRON);
  for (i=[0:8]) {
    x=-7.84+1.82*i;
    block(x,3.31,deck(x)-.35,.11,1.22,.185,IRON);
  }
}

module foundation() {
  block(-7.88,-3.56,-10.25,15.85,7.12,8.81,BASE);
  for (s=[-1,1]) ramp_beam(-7.87,7.9,s*3.53-.075,-2.06,.15,2.04,BASE);
  for (i=[0:4]) {
    x=-18.25+i*2.08;
    block(x,-2.99,-10.3,2.1,5.98,10.04+deck(x),"old-rubble");
    for (s=[-1,1]) block(x,s*3.05-.18,-10.3,.37,.36,10.14+deck(x),BASE);
  }
  for (s=[-1,1]) {
    ramp_beam(-18.25,-7.87,s*3.02-.19,-.23,.38,.38,BASE);
    ramp_beam(-18.25,-7.87,s*3.02-.03,.91,.06,.06,IRON);
    for (x=[-18.15:1.7:-7.9]) block(x,s*3.02-.03,deck(x),.06,.06,.94,IRON);
  }
}

module slipway() {
  for (y=[-2.08,-1.31,-.65,.48,1.16,1.92]) {
    ramp_beam(-44.38,-7.8,y,-.42,.17,.43,WOOD);
    ramp_beam(-44.38,-7.8,y,.01,.17,.064,"dark-brick");
  }
  for (i=[0:44]) {
    x=-44.29+i*.811;
    block(x,-2.26,deck(x)-.34,.18,4.52,.17,"silvered-timber");
  }
  for (i=[0:6]) {
    x=-43.64+3.98*i;
    block(x,-2.32,deck(x)-.73,.36,4.64,.34,WOOD);
    for (s=[-1,1]) {
      block(x-.07,s*1.81-.19,-11.52,.47,.38,10.91+deck(x),BASE);
      block(x-.31,s*1.81-.4,-11.52,.96,.8,5.9,"dark-rubble");
      // Braces between neighbouring bents.
      translate([x+.15,s*1.81,deck(x)-.62]) rotate([0,41,0])
        block(0,-.12,-.15,5.15,.24,.29,WOOD);
      translate([x+4.13,s*1.81+.07,deck(x+3.98)-.62]) rotate([0,139,0])
        block(0,-.12,-.15,5.15,.24,.29,WOOD);
    }
  }
}
foundation();
shell();
gallery();
slipway();
