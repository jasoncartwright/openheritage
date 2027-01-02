use <openheritage-1.scad>

// Half the distance from the cantilever to the end of the mapped deck.
HALF = 146.65;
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

translate([-HALF,0,0]) approach(2*HALF,5);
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

// The bank begins just before the end of the steel, and is near 50.2 m there (2021 survey).
// A plain granite abutment holds it, and the tracks go on over it. Its shape is a guess.
translate([HALF,0,0]) {
  material("granite-courses") translate([-2.5,-4.2,38]) cube([3.5,8.4,RAIL-0.65-38]);
  run_on(0,24,[-0.3,2.9],0.3);
}
