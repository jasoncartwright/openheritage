use <openheritage-1.scad>

// Half the length of the ten steel spans. The masonry extends south along -x.
HALF = 256.1;
RAIL = 50.4;
RED = "red-paint";

module approach(length,count) {
  step = length/count;
  for (i = [0:count]) translate([i*step,0,0]) {
    material("granite-courses") translate([0,0,-6]) linear_extrude(height=48,scale=0.68) square([9,17],center=true);
    material("granite") translate([0,0,42]) cube([7,13,1.4],center=true);
    material("granite") translate([0,0,4]) cube([8.8,16.3,1],center=true);
    material("iron") for (y = [-3.25,3.25])
      translate([0,y,42.85]) cube([2,2,0.5],center=true);
    if (i<count) material(RED) for (y = [-3.25,3.25]) {
      bar([0,y,43],[step,y,43],1);
      for (k = [0:9]) translate([step*k/10,y,0]) {
        bar([0,0,43],[step/10,0,49],0.32);
        bar([0,0,49],[step/10,0,43],0.32);
        if (k == 0) bar([0,0,43],[0,0,49],0.75);
      }
    }
  }
}

translate([-HALF,0,0]) approach(2*HALF,10);
translate([-HALF,0,RAIL]) {
  length = 2*HALF;
  material("dark-timber") translate([0,-3.8,-1]) cube([length,7.6,1]);
  // Walkway rails and posts either side of the tracks.
  material(RED) for (y = [-3.75,3.75]) {
    bar([0,y,1.35],[length,y,1.35],0.15);
    for (x = [0:5:length]) bar([x,y,0],[x,y,1.35],0.14);
  }
  material("iron") for (y = [-2.72,-1.28,1.28,2.72]) translate([0,y,0]) cube([length,0.18,0.2]);
  material(RED) for (y = [-3.25,3.25]) {
    bar([0,y,-2],[length,y,-2],1.6);
  }
}

// Westhofen (1890), General Description and Plate III, fig. 1.
// Ten 168 ft steel spans are followed by four granite arches at 66 ft
// centres and 34 ft of abutments. The division between ends is estimated.
FT = 0.3048;
PITCH = 66*FT;
END = 17*FT;
MASONRY = 4*PITCH+2*END;
LAND = 100;  // 2021 survey: track bed consistently near 50.2 m here
WIDTH = 8.4;
BASE = 32;  // below the surveyed ground at each of the five supports
CROWN = 47.8;
CLEAR = 17.4;
RISE = 4.6;

// Local x is distance toward Dalmeny from the last steel span.
module archway(extra = 0) {
  translate([0,BASE-1])
    arch("segmental", CLEAR+2*extra, CROWN-BASE+1+extra, RISE+extra, $fn=32);
}

// Two tracks on ballast that bend from the straight line of the viaduct to where the
// map draws them on the bank, and sink to the level of the ground there.
// `ends` are the middles of the two tracks at the far end, and `drop` how far they sink.
module run_on(from, to, ends, drop) {
  STEPS = 12;
  step = (to-from)/STEPS;
  function ease(t) = t*t*(3-2*t);
  function at(i,k) = let (t = ease(i/STEPS)) [from+i*step,(k*4-2)*(1-t)+ends[k]*t,RAIL-drop*t];
  for (i = [0:STEPS-1]) {
    a = [at(i,0),at(i,1)];
    b = [at(i+1,0),at(i+1,1)];
    material("ballast") hull() for (p = [a,b])
      translate([p[0].x,p[0].y-1.72,p[0].z-0.65]) cube([0.01,p[1].y-p[0].y+3.44,0.65]);
    material("dark-timber") for (k = [0,1], s = [0.35:0.65:step-0.25])
      translate(a[k]+(b[k]-a[k])*s/step) cube([0.24,2.65,0.12],center=true);
    material("iron") for (k = [0,1], y = [-0.72,0.72]) hull() for (p = [a[k],b[k]])
      translate([p.x,p.y+y-0.09,p.z]) cube([0.01,0.18,0.2]);
  }
}

module granite_approach() {
  material("granite-courses") rotate([90,0,0])
    linear_extrude(height=WIDTH,center=true) difference() {
      translate([0,BASE]) square([MASONRY,RAIL-0.65-BASE]);
      for (i = [0:3]) translate([END+(i+0.5)*PITCH,0]) archway();
    }
  for (side = [-1,1]) {
    // Projecting arch rings, a continuous string course and low parapets.
    material("granite") for (i = [0:3])
      translate([END+(i+0.5)*PITCH,side*WIDTH/2,0]) rotate([90,0,0])
        linear_extrude(height=0.25,center=true) intersection() {
          translate([-PITCH/2,CROWN-RISE]) square([PITCH,RISE+1]);
          difference() {
            archway(0.65);
            archway();
          }
        }
    material("granite") translate([0,side*(WIDTH/2-0.18)-0.36,RAIL-0.8])
      cube([MASONRY,0.72,0.34],center=false);
    material("granite-courses") translate([0,side*(WIDTH/2-0.24)-0.24,RAIL-0.65])
      cube([MASONRY,0.48,1.58]);
    material("granite") translate([0,side*(WIDTH/2-0.24)-0.31,RAIL+0.93])
      cube([MASONRY,0.62,0.17]);
  }
  // The bank rises sharply over the last few metres. Bed the track
  // into it beyond the masonry, with the same gauge as the steel spans.
  material("granite-rubble") translate([MASONRY,-WIDTH/2,46])
    cube([LAND-MASONRY,WIDTH,RAIL-0.65-46]);
  STRAIGHT = MASONRY-14;
  material("ballast") translate([0,-3.72,RAIL-0.65]) cube([STRAIGHT,7.44,0.65]);
  material("dark-timber") for (x = [0.35:0.65:STRAIGHT-0.25], y = [-2,2])
    translate([x,y,RAIL]) cube([0.24,2.65,0.12],center=true);
  material("iron") for (y = [-2.72,-1.28,1.28,2.72])
    translate([0,y,RAIL]) cube([STRAIGHT,0.18,0.2]);
  run_on(STRAIGHT,LAND,[-2.04,2.48],0.1);
}

translate([-HALF,0,0]) mirror([1,0,0]) granite_approach();
