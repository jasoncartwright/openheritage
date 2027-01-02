use <openheritage-1.scad>

// Wall faces fitted to the 2020 and 2023 returns at Carn Galver.
// The taller gable looks south-west. The back wall is unusually deep.
LEFT = -3.15;
RIGHT = 2.45;
FRONT = -4.13;
REAR = 3.04;
EAVES = 10.06;
RIDGE = 11.99;
CENTRE = (LEFT + RIGHT)/2;
W = RIGHT-LEFT;
RUBBLE = "granite-rubble";
STONE = "old-rubble";
OPENINGS = [[2.06,1.14,2.08],[5.14,1.348,1.81],[8.405,1.42,1.971]];

material(RUBBLE) {
  ruined_wall([LEFT,FRONT], [RIGHT,FRONT],1.069,
    [[0,9.96],[0.423,10.155],[1.18,10.75],[1.46,10.79],[2.34,11.654],
     [2.702,RIDGE],[3.076,11.948],[3.627,11.49],[4.78,10.6],[4.93,10.61],
     [5.138,10.212],[W,EAVES]],base=-1.73) {
    for (r=OPENINGS) translate([W/2,r[0]]) arch("flat",r[1],r[2]);
    for (i=[-1,1]) translate([W/2+i*0.804,7.59]) arch("flat",0.471,0.376);
  }
  // Broken shoulders step down to the squared blocks of the rear wall.
  ruined_wall([RIGHT,FRONT+1.018], [RIGHT,REAR-0.858],1.039,
    [[0,9.987],[0.56,10.148],[1.42,EAVES],[2.132,10.07],[2.96,10.19],
     [3.29,10.026],[4.038,10.055],[4.164,9.45],[4.411,9.39],[4.454,8.76],[4.71,8.638],[5.121,8.64],[5.294,7.93]],
    base=-1.49) {
    translate([3.056,2.241]) arch("flat",1.21,2.046);
    translate([1.244,6.88]) arch("flat",0.616,1.197);
  }
  ruined_wall([LEFT,REAR-1.51],[LEFT,FRONT+1.018],1.061,
    [[0,8.048],[0.22,8.57],[0.339,8.61],[0.478,9.825],
     [0.722,10.106],[1.81,9.926],[2.609,9.959],[2.87,EAVES],[4.121,10.09],[4.64,9.97]],
    base=-1.91);
}

// Horizontal courses on the thick end wall and its central opening.
material("dark-rubble")
  ruined_wall([RIGHT,REAR],[LEFT,REAR],1.663,
    [[0,7.81],[1.22,7.875],[2.03,7.857],[3.809,7.806],[4.63,7.871],[W,7.809]],base=-1.74)
      translate([W/2,1.526]) arch("flat",1.235,2.482);
for (j=[0:10]) {
  z = j*0.706;
  for (i=[0:3]) {
    x = LEFT+i*1.4;
    a = z < 4.02 && z+0.705 > 1.526;
    w = a && (i==1 || i==2) ? 0.773 : 1.397;
    material((i+j)%4 ? "lichened-sarsen" : "old-rubble")
      translate([x+(i==2 ? 1.397-w : 0), REAR-0.185,z])
        cube([w,0.221+0.013*(j%2),0.69]);
  }
}
for (r=OPENINGS) {
  material(STONE) translate([CENTRE-r[1]/2-0.265,FRONT-0.048,r[0]+r[2]-0.012])
    cube([r[1]+0.53,1.043,0.262]);
  material("granite") translate([CENTRE-r[1]/2-0.101,FRONT-0.051,r[0]-0.133])
    cube([r[1]+0.202,1.057,0.151]);
}
for (i=[0:15]) {
  w = i%2 ? 0.447 : 0.72;
  for (x=[LEFT-0.031,RIGHT+0.031-w])
    material(i%3 ? STONE : "dark-rubble")
      translate([x,FRONT-0.037,i*0.612]) cube([w,1.19-w,0.594]);
}

// Short spur visible in front of the right-hand corner.
material("granite-rubble")
  ruined_wall([RIGHT,-7.34],[RIGHT,FRONT+0.25],0.633,
    [[0,0.22],[0.34,0.57],[0.655,0.518],[0.961,0.889],[2.016,1.09],
     [2.324,1.28],[2.671,1.319],[2.827,1.949],[3.46,1.992]],base=-1.01);

// The surface just inside the openings is level in both flights
// (about 138.75 m OD). The laser does not distinguish the finish.
material("dark-rubble") translate([-2.14,-3.18,-1.5]) cube([3.607,4.62,2.93]);
material("old-rubble") translate([-2.115,-3.152,1.42]) cube([3.544,4.561,0.036]);
for (i=[0:9]) {
  w = i%2 ? 0.409 : 0.533;
  for (x=[LEFT-0.015,RIGHT+0.012-w])
    material(i%2 ? "pale-granite" : "old-rubble")
      translate([x,REAR-0.62,0.743*i]) cube([w,0.701,0.728]);
}

// The photographs show the depth of the window reveals most clearly
// on the thick end wall. Shade the inner jambs in darker stone.
module reveal(x, z, w, h, depth) {
  material("basalt-rubble") translate([x,0,z]) slab(depth)
    difference() {
      translate([-w/2-0.05,-0.05]) square([w+0.10,h+0.10]);
      translate([-w/2+0.022,0.015]) square([w-0.044,h-0.04]);
    }
}
stand([RIGHT,FRONT+1.018],[RIGHT,REAR]) {
  reveal(3.056,2.241,1.21,2.046,1.028);
  reveal(1.244,6.88,0.616,1.197,1.028);
}
stand([RIGHT,REAR],[LEFT,REAR])
  reveal(W/2,1.526,1.235,2.482,1.635);
stand([LEFT,FRONT],[RIGHT,FRONT])
  for (r=OPENINGS) reveal(W/2,r[0],r[1],r[2],1.044);

// Uneven top of the deep end wall and exposed courses beside its opening.
for (i=[0:9]) {
  x=LEFT+0.289+0.555*i;
  translate([x,REAR-0.68,7.77]) rotate([1,i%3-1,0])
    material(i%3 ? "dark-rubble" : "old-rubble")
      translate([-0.276,-0.793,0]) cube([0.548,1.55,0.089+0.028*(i%4)]);
}
for (side=[-1,1], row=[0:4])
  material(row%2 ? STONE : "old-rubble")
    translate([CENTRE+0.847*side,REAR,1.548+0.491*row])
      translate([-0.201,-0.48,0]) cube([0.402,0.524,0.476]);
material("granite") translate([CENTRE-0.923,REAR-0.557,3.99]) cube([1.846,0.621,0.241]);
