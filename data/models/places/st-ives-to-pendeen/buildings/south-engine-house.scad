use <openheritage-1.scad>

// Local coordinates of the 2020 and 2023 returns above the 136.5 m datum.
// Heights between the returns and the sizes of the openings follow the
// photographs looking through the south-east gable and across both houses.
FRONT = -3.36;
LEFT = -3.84;
CENTRE = -1.39;
RIM = 18.39;
COLLAR = 13.37;
RUBBLE = "granite-rubble";
STONE = "old-rubble";

module lintel(z, w, h, stone=STONE) {
  material(stone) translate([CENTRE-w/2, FRONT-0.074, z]) cube([w,1.20,h]);
}

material(RUBBLE) {
  ruined_wall([LEFT,FRONT],[1.43,FRONT],1.12,
    [[0,11.09],[0.3,11.21],[0.75,11.24],[1.47,12.02],[1.68,12.05],
     [2.29,12.87],[2.63,13.12],[2.92,12.96],[3.53,12.27],[3.76,12.21],
     [4.46,11.55],[5.27,11.31]],base=-2.1) {
    translate([2.48,2.13]) arch("segmental",1.79,3.396,0.395);
    translate([2.48,6.61]) arch("flat",1.212,1.67);
    for (x=[1.72,3.24]) translate([x,9.33]) arch("flat",0.413,0.438);
    translate([2.48,10.08]) arch("flat",1.097,1.391);
  }
  // The outer wall drops away in three broad steps. The opposite one
  // breaks down much closer to the chimney.
  ruined_wall([LEFT,3.54],[LEFT,-2.27],1.022,
    [[0,0.31],[0.48,1.22],[0.61,1.22],[0.78,3.38],[1.11,3.49],
     [1.37,4.22],[2.03,4.22],[2.25,5.51],[2.89,5.77],[3.13,7.07],
     [3.71,7.23],[3.79,8.51],[4.21,8.72],[4.58,9.02],[4.97,10.82],
     [5.25,10.82],[5.54,11.129],[5.81,11.065]],base=-3.18);
  ruined_wall([1.528,-2.4],[1.528,3.1],0.939,
    [[0,11.42],[0.48,11.34],[0.81,10.81],[1.33,9.95],[1.49,9.95],
     [1.62,6.334],[2.24,5.97],[2.41,4.975],[2.94,4.85],[3.38,2.17],
     [3.87,1.71],[4.35,1.52],[5.5,0.04]],base=-2.71);
}

// Deep embrasure with individual stones following the shallow arch.
translate([CENTRE,FRONT,4.326]) {
  for (j=[-4:4]) rotate([0,10*j,0])
    material(j%2 ? STONE : "granite-rubble") slab(0.227,0.079)
      polygon([[-0.106,1.199],[0.106,1.199],[0.127,1.474],[-0.127,1.474]]);
}
lintel(8.245,1.723,0.224);
lintel(11.407,1.984,0.182,"pale-granite");
lintel(6.491,1.41,0.13,"granite");
for (j=[0:16])
  material(j%3 == 1 ? STONE : "dark-rubble")
    translate([LEFT-0.042,FRONT-0.058,j*0.628])
      cube(j%2 ? [0.709,0.461,0.605] : [0.481,0.79,0.599]);

// A round stone base built into the corner. The narrower brick shaft
// starts above a projecting ring.
translate([1.138,-3.071,0]) {
  material("granite-rubble") {
    translate([0,0,-1.35]) cylinder(h=COLLAR+1.35,r1=1.56,r2=0.864,$fn=28);
    translate([0,0,COLLAR-0.19]) cylinder(h=0.24,r=0.971,$fn=28);
  }
  material("old-red-brick") difference() {
    union() {
      translate([0,0,COLLAR]) cylinder(h=RIM-COLLAR-0.19,r1=0.813,r2=0.592,$fn=28);
      translate([0,0,RIM-0.26]) cylinder(h=0.26,r=0.649,$fn=28);
    }
    translate([0,0,RIM-1.41]) cylinder(h=1.6,r=0.401,$fn=28);
  }
}
material("old-rubble") {
  ruined_wall([2.188,-8.38],[2.188,-4.036],0.871,
    [[0,0.45],[0.75,1.34],[1.3,1.77],[1.33,2.13],[2.12,2.29],[2.51,3.31],
     [2.84,3.5],[3.09,4.46],[3.91,5.51],[4.344,5.57]],base=-1.65);
  ruined_wall([1.39,-2.22],[5.31,-2.22],0.773,
    [[0,3.45],[0.82,2.75],[1.61,2.54],[2.361,2.26],[3.23,1.85],[3.92,1.68]],base=-0.87);
}

// The open end falls away. Both flights pick up a raised strip inside
// the side walls, around 138 m OD, sloping down to the north-west.
material("old-rubble")
  ruined_wall([0.709,-2.308],[0.709,1.431],3.641,
    [[0,1.822],[0.82,1.669],[1.753,1.543],[2.54,1.424],[3.255,1.347],[3.739,1.23]],base=-1.946);
for (j=[0:6])
  material(j%2 ? "granite" : STONE)
    translate([-2.898+0.503*j,1.259,-1.68]) cube([0.484,0.356,2.917-j*0.025]);

// The photograph looking up through the arch shows rough projecting jambs
// and a more broken profile to the edge of the low wall on its right.
for (side=[-1,1], row=[0:5]) {
  width=0.267+0.095*((row+1)%2);
  material(row%2 ? "old-rubble" : "lichened-sarsen")
    translate([CENTRE+(0.902+width/2)*side,FRONT-0.091,2.13+0.481*row])
      translate([-width/2,0,0]) cube([width,0.561,0.465]);
}
for (k=[0:7]) {
  pos=[0.72,1.01,1.61,2.39,2.832,3.99,4.71,5.18];
  translate([1.694,-8.04+k*0.503,pos[k]-0.14])
    rotate([7-k,4-k,6*(k%3-1)])
      material(k%2 ? "dark-rubble" : "granite-rubble")
        translate([-0.389,-0.235,0]) cube([0.804,0.483,0.288]);
}
