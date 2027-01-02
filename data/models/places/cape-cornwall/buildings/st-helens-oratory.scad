use <openheritage-1.scad>

// The two ridges of returns are about 5.7 m apart. The south gable
// carries a small stone cross. The east wall stops short of that gable.
X = 2.04;
Y = 3.23;
T = 0.69;
RUBBLE = "bare-rock";
STONE = "bare-rock";

module stone(x, y, z, w, d, h, lean=0, colour=STONE) {
  material(colour) translate([x,y,z]) rotate([4*cos(173*x+61*z),lean,5*sin(97*y+77*z)])
    translate([-w/2,-d/2,0]) linear_extrude(h, scale = 0.943)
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
  ruined_wall([X,-1.39], [X,Y-0.6], T,
    [[0,1.764],[0.41,1.646],[1.02,1.633],[1.39,1.569],[2.21,1.628],
     [3.02,1.65],[3.63,1.74],[4.02,1.77]],base=-0.81);
}

// The jamb stones are taller and smoother than the infill.
for (y = [-2.777,-1.464])
  stone(X - 0.184,y,-0.66,0.497,0.532,2.309,1.3,"lichened-sarsen");
// A ragged skin of close-set granite outside the wall core.
// Wide and narrow stones alternate around the two jambs.
for (j=[0:9], i=[0:11]) {
  y=-1.113+.382*i+.119*(j%2);
  h=.063+j*.168+.033*cos(i*57+j*64);
  if (y<3.083 && h<1.611-.121*exp(-pow(y-.36,2)/.627))
    translate([2.033+.017*sin(j*77+i*91),y,h]) rotate([0,0,6*sin(53*i+16*j)])
      material((j+2*i)%6==0?"bare-sarsen":(j+i)%3?"bare-rock":"granite")
        rough_stone([.167+.037*cos(i*74),.453+.059*cos(41*j+73*i),.173+.039*sin(24*j+71*i)],j*40+i+6,.094,.035,.157);
}
// The photographs show weathered upright granite slabs on each side.
for (y=[-2.777,-1.464])
  translate([2.038,y,.679]) rotate([0,3.8,0]) material("lichened-sarsen")
    rough_stone([.271,.462,1.219],y< -2?51:32,.078,.073,.617);
// Flat overlapping stones along the east wall. Their upper edges
// dip gently in the middle and rise as they meet the gable.
COPING = [-1.251,-.932,-.527,.036,.311,.591,1.027,1.326,1.757,2.067,2.537,2.842,3.126];
for (j=[0:len(COPING)-2]) {
  y=(COPING[j]+COPING[j+1])/2;
  h=1.727-.133*exp(-pow(y-.36,2)/.627)+.025*cos(97*j)+.045*max(0,y-1.6);
  w=COPING[j+1]-COPING[j];
  translate([1.729+.012*sin(71*j),y,h-.169])
    rotate([3*cos(81*j),4*sin(71*j),4*cos(47*j)])
      material(j%3==0?"granite":"bare-rock")
        rough_stone([.869,w+.102,.203+.041*sin(49*j)],102+j,.108,.023,.127);
}

// A few large blocks interrupt the courses around the cross.
for (q = [[-1.79,0.52,0.44,.471,7], [-1.183,0.39,0.714,.691,-3],
          [-0.598,0.38,0.462,.812,2], [-0.14,0.294,0.465,.608,3],
          [0.43,0.45,0.598,.321,-3], [1.15,0.45,0.73,0.73,4],
          [0.16,1.488,0.58,0.37,0],[-0.25,1.91,0.531,0.686,-4],
          [-0.741,1.91,0.482,0.424,6], [0.332,2.087,0.426,0.511,2]])
  translate([q[0],-Y+.061,q[1]+.137]) rotate([4,q[4],7*q[4]/4])
    material(q[0]>.24?"bare-rock":"granite")
      rough_stone([q[2]*1.106,.394,q[3]-.023],floor(94+q[0]*22),.122,.053,.224);
for (i = [-4:4]) {
  z = 2.823 - abs(i) * 0.217;
  translate([i*.425,-2.962,z-.063+.051*cos(61*i)]) rotate([4,i*5,7*cos(38*i)])
    material(i%2?"bare-rock":"lichened-sarsen")
      rough_stone([.501+.084*cos(17*i),.664,.162+.071*sin(78*i)],65+i,.185,.092,.147);
}
stone(-0.055,-2.921,2.873,0.61,0.42,0.129,-3);
material("lichened-sarsen") translate([-0.05,-3.054,2.951]) rotate([0,-6,0]) scale([1.101,.806,1.02]) slab(0.254)
  polygon([[-0.099,0],[-0.074,0.225],[-0.209,0.271],[-.229,.323],[-0.208,0.394],
           [-0.108,0.416],[-0.099,0.483],[-0.065,0.546],[-.012,.573],[0.054,0.553],[.093,.501],[0.104,0.43],
           [0.196,0.39],[.221,.323],[0.188,0.241],[0.078,0.223],[0.099,0]]);

// Low outer line, seen particularly clearly in the 2026 photograph.
// Approximate course on the rising ground beyond the door.
GROUND = [0.99,1.05,1.12,1.20,1.25,1.28,1.28,1.26,1.23,
          1.20,1.16,1.11,1.05,0.98,0.92,0.86,0.78];
for (i = [0:32]) {
  a = -166 + i*4.1;
  translate([-0.5,-3.26,0]) rotate(a)
    translate([2.824+.047*cos(i*99),.02,GROUND[round(i/2)]-.211+.129*sin(57*i)])
      rotate([0,18*sin(23*i),14*sin(i*49)]) material(i%3==0?"bare-rock":(i%4?"bare-sarsen":"lichened-sarsen"))
        rough_stone([.458,.348,.347+.112*sin(52*i)],i+43,.158,.047,.51);
}
stone(1.979,-3.934,0.21,0.338,0.369,1.274,-8,"lichened-sarsen");
translate([0.564,-4.768,1.119]) rotate([-49,0,12])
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
  stone(1.982,-1.061,0.302+k*0.35,0.256,0.413,0.337,2-k,"lichened-sarsen");
// Outer enclosure and spur. Local ground level in column 3. The
// surviving foot is much lower than a complete field wall.
ENCLOSURE = [
  [-0.39, 3.28, -0.436, -173],
  [-0.93, 3.21, -0.424, -173],
  [-1.46, 3.15, -0.401, -173],
  [-2.0, 3.08, -0.375, -173],
  [-2.54, 3.02, -0.349, -173],
  [-3.08, 2.95, -0.342, -173],
  [-3.61, 2.89, -0.35, -173],
  [-4.15, 2.82, -0.36, -173],
  [-4.67, 2.83, -0.37, 171],
  [-5.16, 2.9, -0.364, 171],
  [-5.64, 2.98, -0.349, 171],
  [-6.13, 3.05, -0.339, 171],
  [-6.62, 3.13, -0.335, 171],
  [-7.12, 3.2, -0.34, 171],
  [-7.61, 3.27, -0.35, 171],
  [-8.1, 3.35, -0.36, 171],
  [-8.59, 3.42, -0.371, 171],
  [-9.07, 3.5, -0.384, 171],
  [-9.57, 3.57, -0.395, 171],
  [-10.03, 3.5, -0.392, -153],
  [-10.46, 3.27, -0.383, -153],
  [-10.89, 3.05, -0.365, -153],
  [-11.32, 2.83, -0.338, -153],
  [-11.76, 2.6, -0.306, -153],
  [-12.19, 2.38, -0.277, -153],
  [-12.62, 2.15, -0.256, -153],
  [-13.03, 1.87, -0.247, -138],
  [-13.4, 1.54, -0.246, -138],
  [-13.77, 1.2, -0.231, -138],
  [-14.14, 0.86, -0.187, -138],
  [-14.52, 0.53, -0.137, -138],
  [-14.89, 0.19, -0.079, -138],
  [-15.26, -0.14, 0.014, -138],
  [-15.25, -0.51, 0.024, -45],
  [-14.85, -0.91, -0.023, -45],
  [-14.46, -1.31, -0.033, -45],
  [-14.06, -1.71, -0.034, -45],
  [-13.65, -2.03, -0.026, -29],
  [-13.22, -2.26, -0.012, -29],
  [-12.79, -2.49, 0.006, -29],
  [-12.37, -2.73, 0.015, -29],
  [-11.94, -2.96, 0.012, -29],
  [-11.52, -3.19, -0.007, -29],
  [-11.09, -3.42, -0.041, -29],
  [-10.66, -3.66, -0.047, -29],
  [-10.24, -3.89, -0.008, -29],
  [-9.81, -4.12, 0.1, -29],
  [-9.33, -4.32, 0.25, -17],
  [-8.8, -4.49, 0.399, -17],
  [-8.27, -4.66, 0.501, -17],
  [-7.73, -4.83, 0.593, -17],
  [-7.2, -5.0, 0.694, -17],
  [-6.67, -5.11, 0.79, -6],
  [-6.14, -5.17, 0.881, -6],
  [-5.62, -5.22, 0.954, -6],
  [-5.1, -5.28, 1.012, -6],
  [-4.57, -5.34, 1.062, -6],
  [-4.05, -5.28, 1.103, 20],
  [-3.54, -5.1, 1.138, 20],
  [-3.03, -4.91, 1.155, 20],
  [-4.54, 2.54, -0.35, -116],
  [-4.78, 2.04, -0.313, -116],
  [-5.02, 1.54, -0.266, -116],
  [-5.29, 1.04, -0.214, -120],
  [-5.58, 0.54, -0.166, -120],
  [-5.87, 0.03, -0.093, -120],
  [-6.05, -0.49, 0.035, -96],
  [-6.1, -1.03, 0.225, -96],
  [-6.15, -1.57, 0.36, -96],
  [-6.2, -2.11, 0.436, -96]
];

// Angular footings with two staggered sizes of rubble. The joints do
// not run up the wall and there are gaps in the top course.
for (i=[0:len(ENCLOSURE)-1]) {
  p=ENCLOSURE[i];
  translate([p.x,p.y,p.z+.091]) rotate([0,0,p[3]+sin(79*i)*8]) {
    material(i%4 ? STONE : "lichened-sarsen")
      rough_stone([.72,.572,.352+.084*sin(53*i)],142+i,.21,.091,.48);
    if ((p.y>1 || i>61) && i%5!=0)
      material(i%3 ? RUBBLE : "pale-granite")
        translate([.115,-.04,.214+.056*sin(53*i)])
          rough_stone([.443,.461,.17+.066*sin(i*67)],245+i,.17,.061,.142);
  }
}
// Irregular blocks over the east windowless wall, in both gables and
// in the triangular infill flanking the upright slabs below the cross.
for (i=[0:14]) {
  x=-1.85+i*.263;
  for (side=[-1,1]) {
    h=(side<0 ? 2.91 : 3.04)-abs(x)*.52;
    translate([x+.032*cos(83*i),side*3.026,h-.064+.065*sin(i*97)])
      material(i%4 ? "lichened-sarsen" : "wet-rock")
        rough_stone([.378,.56,.09+.072*(1+sin(93*i))],102+i+20*side,.19,.04,.194);
  }
}
for (j=[0:3], i=[0:7]) {
  x=-1.759+i*.498+.132*(j%2)+.087*sin(17*j+i*79);
  h=1.329+j*.347+.089*sin(31*i+j);
  if (h < 2.68-.51*abs(x) && (abs(x)>.57 || h>1.91))
    translate([x,-3.268+.026*cos(i*43),h]) rotate([8*sin(j*91),11*cos(i*67+j*11),6*sin(j*37+i*51)])
      material((i+j)%3 ? "bare-rock" : "granite")
        rough_stone([.568+.09*cos(j*57+i*97),.307,.226+.081*cos(83*j+33*i)],i+32*j+19,.13,.06,.133);
}


// The back and interior are a closely bedded mass of smaller stones.
// Keep the joints shallower than on the exposed outer edges.
module facing(length,top,seed,base) {
  for (j=[0:14],i=[0:floor(length/.37)]) {
    k=seed+31*i+127*j;
    x=-length*.5+.164+.364*i+.092*(j%2)+.052*sin(31*k);
    z=base+.209*j+.033*cos(k*17);
    if (z<top-(top>2?.489*abs(x):0) && x<length*.5-.088)
      translate([x,.013*cos(67*k),z]) rotate([5*cos(k*39),5*sin(71*k),4*sin(73*k)])
        material(k%5==1?"granite":(k%7==3?"lichened-sarsen":"bare-rock"))
          translate([0,0,-.091]) linear_extrude(.189+.051*sin(37*k),scale=.881)
            polygon([[-.197,-.037],[.158,-.054],[.196+.041*cos(19*k),0],[.165,.046],[-.124,.062],[-.214,.015]]);
  }
}
translate([0,Y-.006,0]) facing(4.044,2.994,209,-.338);
translate([-X+.013,0,0]) rotate([0,0,90]) facing(5.33,1.885,337,-.273);
translate([0,Y-T+.007,0]) facing(2.733,2.966,162,.012);
translate([0,-Y+T-.004,0]) facing(2.731,2.822,241,.032);
translate([-X+T-.011,0,0]) rotate([0,0,90]) facing(4.815,1.809,513,-.112);
translate([X-T+.008,.611,0]) rotate([0,0,90]) facing(3.664,1.559,713,.148);

// The ground just within the opening darkens under the return wall.
// The path, threshold and course of turf beside the arc are estimates.
// Worn paving, nearly flush with the path.
translate([1.731,-2.139,.359]) rotate([5,4,0]) material("bare-rock")
  rough_stone([1.381,.859,.088],88,.078,.024,.036);
for (i=[0:34]) {
  a=-166+3.68*i;
  translate([-.5,-3.26,0]) rotate(a)
    translate([2.579+.132*sin(33*i),0,GROUND[round(i*.45)]+.057])
      material(i%3?"rough-turf":"sea-turf")
        scale([.25+.06*sin(i*97),.238,.143+.06*cos(71*i)]) sphere(r=1,$fn=8);
}

// The side view shows broken smaller stones around the foot of the
// jamb and in the gaps below the coping, with a ragged hollow midway.
for (i=[0:16]) {
  y=-1.306+.263*i;
  if (i%5!=1) translate([2.099,y,.281-.124*y])
    material(i%3?"lichened-sarsen":"bare-rock")
      rough_stone([.336,.365,.128+.045*sin(51*i)],268+i,.254,.067,.37);
}

// Smaller stones run up the south wall on either side of the cross.
// The crowns are broken and lie below the long upright doorway slabs.
for (i=[0:9],j=[0:10]) {
  k=51*i+17*j;
  x=-1.846+.394*i+.109*(j%2)+.052*cos(17*k);
  z=.717+.188*j+.044*cos(123*k);
  if (z<2.791-.499*abs(x) && x<1.793)
    translate([x,-3.347+.023*cos(41*k),z]) rotate([7*cos(37*k),7*sin(91*k),4])
      material(i%4==j%4?"bare-sarsen":((j+i)%5?"bare-rock":"granite"))
        rough_stone([.457+.041*cos(19*k),.168,.183+.057*sin(39*k)],k,.173,.019,.098);
}
