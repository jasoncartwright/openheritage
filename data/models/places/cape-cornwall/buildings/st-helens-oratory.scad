use <openheritage-1.scad>

// The two ridges of returns are about 5.7 m apart. The south gable
// carries a small stone cross. The east wall stops short of that gable.
X = 2.04;
Y = 3.23;
T = 0.69;
RUBBLE = "granite-rubble";
STONE = "lichened-sarsen";

module stone(x, y, z, w, d, h, lean=0, colour=STONE) {
  material(colour) translate([x,y,z]) rotate([0,lean,0])
    translate([-w/2,-d/2,0]) linear_extrude(h, scale = 0.964)
      polygon([[0.04,0],[w-0.04,0],[w,0.03],[w,d-0.03],
               [w-0.04,d],[0.03,d],[0,d-0.04],[0,0.04]]);
}

material(RUBBLE) {
  ruined_wall([-X,-Y], [X,-Y], T,
    [[0,1.88],[0.28,1.94],[0.63,2.24],[1.07,2.52],[1.24,2.53],
     [1.61,2.76],[1.96,2.88],[2.35,2.83],[2.87,2.55],[3.19,2.4],
     [3.24,2.27],[3.71,2.04],[4.08,1.95]],base=-0.9);
  ruined_wall([X,Y], [-X,Y], T,
    [[0,2.07],[0.26,2.14],[0.62,2.44],[0.77,2.4],[1.31,2.82],
     [1.85,3.00],[2.31,3.05],[2.65,2.88],[3.17,2.58],[3.25,2.39],
     [3.89,2.04],[4.08,2.05]],base=-1.22);
  ruined_wall([-X,Y-0.6], [-X,-Y+0.6], T,
    [[0,1.93],[0.71,1.83],[1.15,1.9],[1.77,1.91],[2.62,1.81],
     [3.31,1.91],[3.92,1.95],[4.56,1.87],[5.26,1.95]],base=-0.88);
  ruined_wall([X,-1.65], [X,Y-0.6], T,
    [[0,1.8],[0.7,1.73],[1.31,1.74],[1.73,1.66],[2.43,1.72],
     [3.02,1.65],[3.63,1.74],[4.28,1.77]],base=-0.81);
}

// The jamb stones are taller and smoother than the infill.
for (y = [-2.817,-1.468,2.846])
  stone(X - 0.184,y,-0.66,0.48,0.47, y > 0 ? 2.66 : 2.479,0.9,"pale-granite");
// Larger coursed blocks alongside the upright at each end of the east wall.
for (j = [0:3], i = [0:4]) {
  y = -1.187 + 0.732*i + 0.167*(j%2);
  stone(1.944,y,0.396 + j*0.312,0.274,0.699,0.303,(i+j)%3-1,
        (i+j)%3 == 1 ? "pale-granite" : "granite-rubble");
}
for (i = [0:5])
  stone(1.81,-1.01+i*0.64,1.641,0.56,0.617,0.133+(i%2)*0.042,1,
        i%2 ? "warm-granite" : STONE);

// A few large blocks interrupt the courses around the cross.
for (q = [[-1.79,0.52,0.44,1.33,7], [-1.183,0.39,0.714,1.28,-3],
          [-0.598,0.38,0.462,1.47,2], [-0.14,0.294,0.465,1.16,3],
          [0.43,0.45,0.598,0.86,-3], [1.15,0.45,0.73,0.73,4],
          [0.16,1.488,0.58,0.37,0],[-0.25,1.91,0.531,0.686,-4],
          [-0.741,1.91,0.482,0.424,6], [0.332,2.087,0.426,0.511,2]])
  stone(q[0],-Y+0.083,q[1],q[2],0.31,q[3],q[4]);
for (i = [-4:4]) {
  z = 2.823 - abs(i) * 0.217;
  stone(i*0.418, -2.91, z, 0.459, 0.641, 0.122+0.019*(i%3), i*6, i%2 ? "warm-granite" : STONE);
}
stone(-0.055,-2.921,2.873,0.61,0.42,0.129,-3);
material("granite") translate([-0.05,-3.054,2.951]) slab(0.254)
  polygon([[-0.133,0],[-0.092,0.225],[-0.209,0.271],[-0.208,0.394],
           [-0.108,0.416],[-0.082,0.555],[0.054,0.568],[0.104,0.43],
           [0.206,0.39],[0.188,0.241],[0.109,0.223],[0.142,0]]);

// Low outer line, seen particularly clearly in the 2026 photograph.
// Approximate course on the rising ground beyond the door.
GROUND = [0.99,1.05,1.12,1.20,1.25,1.28,1.28,1.26,1.23,
          1.20,1.16,1.11,1.05,0.98,0.92,0.86,0.78];
for (i = [0:16]) {
  a = -166 + i*8.2;
  translate([-0.5,-3.26,0]) rotate(a)
    stone(2.824,0,GROUND[i]-0.51,0.35,0.39,0.669+0.116*(i%3)/3,(i%5-2)*4,
          i%3 == 0 ? STONE : "pale-granite");
}
stone(1.979,-3.934,0.21,0.341,0.39,1.216,-5);
translate([0.564,-4.768,1.261]) rotate([-26,0,12])
  stone(0,0,-0.34,0.69,0.167,0.58,0,"pale-granite");
stone(-1.772,-4.492,0.52,0.94,0.68,0.812,-8);
stone(-1.441,-4.492,0.684,0.44,0.583,0.62,8,"warm-granite");

// A broken line of stones catches the light at the far gable and side.
// The profile under the stones follows the laser survey.
for (i=[-4:4]) {
  h=2.986-0.228*abs(i);
  stone(0.411*i,2.914,h-0.084,0.457,0.599,0.161+0.017*(i%3),-i*5,
        i%2 ? "granite-rubble" : STONE);
}
for (k=[0:9]) {
  y=-2.42+k*0.541;
  stone(-1.737,y,1.817,0.586,0.531,0.122+0.028*(k%3),k%3-1);
}
for (k=[0:3])
  stone(1.982,-1.194,0.302+k*0.35,0.256,0.413,0.337,2-k,"lichened-sarsen");
