use <openheritage-1.scad>

// The outer walls run about 30 m along the slope. The laser survey
// gives two parallel ranges with a cross wall and gaps in the west side.
// The 2024 flight fixes the gable peaks. Broken window heads are estimates from commons-117846718.
ROCK = "bare-sarsen";
JOINTS = "granite-courses";
PALE = "speckled-granite";
BASE = -2;
module stretch(a,b,profile) material(ROCK) ruined_wall(a,b,0.62,profile,base = BASE) children();
module gap(x,z = -0.21,w = 1.04) translate([x-w/2,z]) square([w,2.09-z]);
// West face from the moor. The deep lintel sits in a break in
// the wall. The internal cross wall rises above the coping behind it.
material(JOINTS) ruined_wall([-7.2,-14.4],[-7.2,14.7],0.62,
  [[0,1.43],[0.36,1.58],[0.4,1.87],[0.92,2.04],[1.26,2.31],[2,2.41],[3.25,2.45],
   [3.56,2.16],[3.74,1.99],[4.82,2.02],[5.13,2.21],[6,2.28],[7.2,2.37],
   [9,2.32],[10,2.29],[10.7,2.14],[11.42,2.41],[11.43,-0.51],[17.37,-0.51],[17.38,2.26],
   [18,2.36],[20,2.32],[22,2.37],[24,2.32],[26.2,2.34],
   [27,2.21],[29.1,2.25]],base = BASE) {
  // Low returns near y = -10.1 and the narrow entrance in
  // commons-117846718. The other opening has a raised sill.
  translate([3.78,-0.26]) square([1.11,2.01]);
  gap(10.25,1.03,0.86);
  gap(24.8,-0.45);
  gap(27,0.81,0.82);
}
// Looking east through the west doorway in commons-117846688, the sea
// shows through a doorway flanked by two low sills. In the 2024 points the
// floor continues between the piers at y = -0.50 and y = 0.75.
material(JOINTS) ruined_wall([6.9,-14.4],[6.9,14.7],0.62,[[0,1.65],[3,1.92],[5,1.66],[8,1.88],[9,1.05],[10.1,1.66],
  [10.47,2.16],[10.88,2.17],[10.93,2.32],[11.53,2.29],[12.32,2.29],[12.79,2.25],[12.81,2.09],
  [13.18,2.03],[13.2,1.92],[13.57,1.89],[13.86,1.71],[15,1.71],[15.25,1.8],[15.28,1.95],
  [15.49,1.95],[15.5,2.11],[15.92,2.18],[15.96,2.33],[16.27,2.36],[16.32,2.22],
  [17.97,2.24],[18.38,2.42],[18.76,2.33],[20,1.85],[23,1.56],[26,1.81],[29.1,1.72]],base = BASE) {
  for (x = [2.8,7,22.2,26.7]) gap(x,-0.66,1.1);
  translate([13.86,-0.87]) square([1.16,3.64]);
  for (x = [11.22,16.48]) translate([x,0.36]) square([1.06,2.49]);
}
// The two gables differ. The 2024 points fix the south peak at
// (1.02,-14.47) and the north peak at (0.38,14.83), both 4.21 m high.
// The western lengths have tops about 0.6 m across. The returns
// near the chimney breasts stand further into the rooms.
for (north = [false,true]) {
  material(north ? ROCK : JOINTS) ruined_wall([-7.7,north ? 14.15 : -14.72],[-1.4,north ? 14.15 : -14.72],0.6,
      [[0,2.19],[0.39,2.64],[2.26,2.59],[2.89,2.38],[3.32,2.45],[3.55,2.64],[5.73,2.62],[6.3,2.7]],base = BASE) {
    if (north) gap(3.75,0.64,0.9);
  }
}
// The north gable falls away east of the chimney into a broken opening.
material(ROCK) ruined_wall([-1.44,14.28],[6.9,14.28],0.67,
  [[0,2.65],[0.31,3.01],[0.63,3.24],[1,3.53],[1.31,3.8],[1.57,3.96],
   [1.82,4.21],[2.08,4.06],[2.42,3.87],[2.56,3.44],[2.77,3.4],[3.11,3.13],
   [3.52,2.47],[3.85,2.13],[4.24,1.94],[4.61,1.55],[4.84,0.86],[5.4,0.64],
   [6.82,0.4],[7.22,0.86],[7.37,2.61],[7.9,2.92],[8.34,2.44]],base = BASE);
// The smaller southern gable still has a lintel above the window.
material("granite") ruined_wall([-1.44,-14.74],[6.9,-14.74],0.65,
  [[0,2.63],[0.34,2.64],[0.36,2.99],[0.63,3.17],[0.93,3.33],[1.44,3.66],
   [1.84,3.76],[2.14,3.93],[2.21,4.02],[2.46,4.21],[2.51,4.09],[2.62,3.87],
   [2.82,3.8],[2.88,3.56],[3.18,3.46],[3.21,3.22],[3.51,3.2],[3.56,2.99],
   [4.6,3.03],[4.75,2.8],[5.13,2.76],[5.44,3.21],[5.94,3.38],[6.44,3.58],
   [6.87,3.47],[7.03,3.26],[7.44,3.17],[7.69,2.6],[8.34,2.69]],base = BASE)
    translate([6.36,0.07]) square([1.38,2.28]);
// Projecting chimney breasts and low stone lintels in commons-117846682.
// The recesses and surviving stone courses are estimated.
for (n = [-1,1]) translate([n < 0 ? 1.02 : 0.7,0,0]) scale([1,n,1]) {
  material(ROCK) {
    for (x = [-0.57,0.57]) translate([x,14.14,0.01]) cube([0.23,0.47,1.51],center = true);
    box([-0.69,14.07,0.88],[0.69,14.51,2.45]);
  }
  material("speckled-granite") box([-0.75,13.9,0.65],[0.75,14.46,0.92]);
}
// Above the left jamb in the view through the entrance, seven returns
// by the junction of the north walls stand between 2.17 and 2.64 m.
// The high point is west of the dividing wall at (-1.88,4.16).
stretch([-1.1,3.24],[-1.1,14.77],[[0,0.86],[0.69,2.38],[0.92,2.45],
  [1.41,2.35],[1.63,2.17],[1.8,2.27],[2.22,2.44],[2.6,2.45],[4,2.29],[5,1.61],[8,2.03],[10,2.24],[11.53,2.97]]) gap(5.24);
material(JOINTS) ruined_wall([-1.65,3.93],[-1.65,5.46],0.34,
  [[0,2.38],[0.19,2.51],[0.23,2.64],[0.72,2.59],[1.08,2.3],[1.53,2.44]],base = 1.58);
stretch([-1.3,-14.54],[-1.3,-3.3],[[0,2.09],[1,1.56],[2,0.51],[4,0.33],[6,1.29],[7.8,1.72],[8.8,2.35],[10,2.5],[11.24,1.08]]);
// Only the western ends of these two dividing walls are alike.
// The 2024 returns show a broad low bank in the north rooms, falling
// east from the upright. In the south the high remnant is to the west.
stretch([-7.36,4.49],[6.59,4.49],[[0,2.13],[0.66,2.16],[1.58,2.03],[2.14,1.81],[3.12,1.38],
  [3.54,0.43],[5.12,0.56],[5.68,2.52],[6.08,2.17],[6.25,0.77],[6.71,0.71],[7.28,0.78],
  [8.33,0.87],[8.63,0.96],[9.12,0.78],[9.6,0.69],[10.58,0.74],[11.02,0.67],[11.68,0.56],
  [12.1,0.68],[12.61,0.72],[12.91,0.66],[13.15,2.66],[13.95,2.78]]) gap(4);
material(ROCK) box([-0.43,4.88,0.47],[-0.14,5.18,1.93]);
stretch([-7.36,-5.16],[6.59,-5.16],[[0,2.13],[0.61,2.22],[1.11,2.04],[1.62,1.73],[2.11,1.55],
  [3.12,1.47],[3.36,0.43],[4.99,0.23],[5.57,3.64],[5.79,3.59],[6.11,3.18],[6.61,2.91],
  [6.82,2.88],[6.98,0.76],[7.61,0.37],[8.11,0.4],[10.12,0.34],[11.19,0.26],[11.6,1.05],
  [12.27,1.04],[12.58,1.87],[13.12,2.0],[13.95,2.34]]) gap(4);

// In the open rooms the ground falls away towards the east. The grass and
// broken stones follow the photographs. Individual fallen stones are estimates.
// Floor heights on a metre grid. Median of the seven nearest
// 2024 returns between the walls below the window heads, starting
// in the southwest corner at (-7,-14). The turf covers fallen masonry.
floor_levels = [
  [0.1,0.06,0.02,-0.18,-0.24,-0.21,0.11,0.11,0.14,0.08,-0.08,-0.24,-0.61,-0.62,-0.62],
  [0.12,0.1,0.07,-0.25,-0.27,-0.21,0.11,0.1,0.04,0.04,-0.2,-0.47,-0.61,-0.64,-0.64],
  [0.1,0.1,0.12,-0.27,-0.23,-0.11,0.23,0.1,0.04,-0.14,-0.31,-0.58,-0.67,-0.78,-0.66],
  [-0.14,0.06,-0.16,-0.22,-0.19,-0.02,0.16,0.17,0.1,-0.14,-0.31,-0.57,-0.66,-0.66,-0.66],
  [-0.16,-0.16,-0.17,-0.2,-0.2,-0.2,-0.09,-0.09,-0.15,-0.16,-0.21,-0.36,-0.44,-0.44,-0.4],
  [-0.14,-0.13,-0.1,-0.19,-0.21,-0.16,-0.03,-0.03,-0.14,-0.15,-0.22,-0.29,-0.42,-0.38,-0.38],
  [0.23,0.23,0.21,0.14,-0.21,-0.21,0.09,0.09,-0.1,-0.16,-0.25,-0.35,-0.51,-0.43,-0.43],
  [0.6,0.5,0.64,0.24,-0.19,-0.2,0.03,0.12,0.01,-0.1,-0.25,-0.34,-0.41,-0.44,-0.42],
  [0.78,0.81,0.81,0.05,-0.19,-0.13,0.06,0.22,0.22,0.05,-0.02,-0.23,-0.34,-0.29,-0.29],
  [0.78,0.6,0.23,-0.02,-0.14,-0.14,0.3,0.4,0.34,0.27,0.22,0.01,-0.11,-0.12,-0.12],
  [0.11,0.11,0.04,-0.1,-0.18,-0.16,0.35,0.39,0.28,0.03,0.06,-0.14,-0.11,-0.08,-0.08],
  [0.14,0.15,0.2,-0.18,-0.21,-0.16,0.17,0.17,0.03,-0.02,-0.05,-0.2,-0.16,-0.25,-0.22],
  [0.14,0.27,0.27,-0.2,-0.22,-0.16,0.18,0.12,-0.05,-0.19,-0.23,-0.23,-0.18,-0.22,-0.22],
  [0.05,0.03,-0.12,-0.19,-0.16,-0.01,0.21,0.04,-0.04,-0.2,-0.26,-0.3,-0.22,-0.15,-0.22],
  [0.05,0.05,0.01,-0.15,-0.12,0.08,0.13,0.04,-0.01,-0.2,-0.25,-0.29,-0.24,-0.22,-0.22],
  [0.05,0.01,-0.1,-0.14,-0.14,0,0.29,0.21,0.06,-0.14,-0.29,-0.32,-0.33,-0.28,-0.26],
  [0.27,0.51,0.52,-0.04,-0.16,-0.04,0.32,0.23,-0.03,-0.25,-0.39,-0.32,-0.31,-0.32,-0.26],
  [0.76,0.78,0.73,0.11,-0.15,0.34,0.31,0.16,-0.09,-0.25,-0.36,-0.25,-0.27,-0.11,-0.11],
  [0.51,0.55,0.44,-0,-0.12,0.09,0.39,0.29,0.36,0.22,0.2,0.18,0.11,0.18,0.11],
  [0.5,0.44,0.33,-0.01,-0,0.09,0.63,0.69,0.83,0.69,0.69,0.34,0.34,0.46,0.31],
  [0.5,0.5,0.33,-0.03,-0.08,0.2,0.33,0.33,0.46,0.62,0.4,0.28,-0.03,-0.03,-0.02],
  [0.5,0.5,0.15,-0.14,-0.15,-0.11,0.32,-0.09,-0.03,-0.03,-0.13,-0.17,-0.33,-0.35,-0.35],
  [-0.08,0.32,0.32,-0.16,-0.19,-0.18,0.18,-0.36,-0.34,-0.26,-0.29,-0.4,-0.44,-0.35,-0.35],
  [-0.1,-0.1,-0.1,-0.16,-0.2,-0.18,-0.12,-0.37,-0.41,-0.35,-0.26,-0.38,-0.32,-0.32,-0.31],
  [-0.1,-0.11,-0.13,-0.18,-0.22,-0.23,-0.3,-0.36,-0.43,-0.39,-0.32,-0.32,-0.32,-0.31,-0.31],
  [-0.06,-0.06,0.03,-0.2,-0.22,-0.19,-0.23,-0.35,-0.42,-0.37,-0.37,-0.42,-0.51,-0.5,-0.48],
  [0.13,0.22,0.22,-0.2,-0.23,-0.23,-0.29,-0.35,-0.12,-0.09,-0.34,-0.44,-0.48,-0.46,-0.48],
  [0.15,0.15,0.17,-0.18,-0.21,-0.21,-0.3,-0.31,-0.31,-0.23,-0.25,-0.32,-0.43,-0.4,-0.4],
  [0.12,0.12,0.13,0,-0.1,-0.16,-0.29,-0.25,-0.2,-0.12,-0.02,-0.18,-0.21,-0.23,-0.4]
];
// Grass in the west entrance in commons-117846688. Allow for the
// tufted surface above the sampled floor, tapering to zero by the walls.
function sod(x,y) = 0.15*max(0,min(1,3-abs(y),(x+7)/1.5,(-x-0.5)/1.5));
function turf(x,y) = let(u = x+7,v = y+14,i = min(13,floor(u)),j = min(27,floor(v)),a = u-i,b = v-j)
  sod(x,y)+(1-b)*((1-a)*floor_levels[j][i]+a*floor_levels[j][i+1])+b*((1-a)*floor_levels[j+1][i]+a*floor_levels[j+1][i+1]);
module floors() {
  top = [for (j = [0:28],i = [0:14]) [i-7,j-14,turf(i-7,j-14)]];
  path = concat([for (i = [0:13]) i], [for (j = [1:28]) 15*j-1],
    [for (i = [0:13]) 434-i], [for (j = [28:-1:1]) 15*j]);
  material("rough-turf") polyhedron(points = concat(top,[for (p = top) [p.x,p.y,BASE]]),
    faces = concat([for (j = [0:27],i = [0:13]) let(a = 15*j+i)
      each [[a,a+15,a+16],[a,a+16,a+1],[a+435,a+436,a+451],[a+435,a+451,a+450]]],
      [for (k = [0:len(path)-1]) let(a = path[k],b = path[(k+1)%len(path)])
        each [[a,b,435+b],[a,435+b,435+a]]]));
}
floors();

// Continue the turf across the doorway to the edge of the worn path.
// Its height here is an estimate between the room and the rising moor.
for (s = [-1,1]) scale([1,s,1]) material("rough-turf")
  ruined_wall([-8.98,0],[-6.91,0],1.23,
    [[0,0.24],[0.32,0.32],[0.76,0.23],[1.19,0.21],[1.89,0.14],[2.07,0.03]],base = -0.38);

// Low slabs with broken corners. Many lie with one side below the grass.
module fallen(size,seed,sunk) {
  v = rands(-1,1,19,seed);
  ring = [for (j = [0:5]) let(a = 60*j+12*v[j],r = 0.47+0.084*v[j+6])
    [size.x*r*cos(a),size.y*r*sin(a),0]];
  polyhedron(points = concat(
      [for (p = ring) p-[0,0,sunk]],
      [for (j = [0:5]) (0.83+v[j+6]*0.14)*ring[j]+[0,0,size.z*(0.73+0.29*v[j+12])]],
      [[size.x*v[3]*0.14,size.y*v[4]*0.13,size.z]]),
    faces = concat([[0,1,2,3,4,5]],
      [for (j = [0:5]) let(k = (j+1)%6)
        each [[k,j,j+6],[k,j+6,k+6],[k+6,j+6,12]]]));
}
for (i = [0:134]) {
  x = 6.34*sin(i*117.37+18);
  y = 13.31*cos(i*71.64+62);
  length = 0.56+0.24*cos(i*17);
  if (x > -3 || abs(y) > 1.7)
  material(i%3 == 1 ? "lichened-stone" : ROCK)
    translate([x,y,turf(x,y)-0.035]) rotate(37*i) fallen([length,0.4+0.12*sin(16*i),0.14+0.09*cos(i*43)],i+719,sunk = 0.14);
}
for (s = [-1,1], i = [0:53]) material(i%2 == 0 ? ROCK : "lichened-stone") {
  y = i*0.51-13.62+0.16*cos(127*i);
  if (abs(y) > 1.67)
    translate([s*(6.43+0.27*sin(i*61)),y,turf(s*6.62,y)]) fallen([0.86,0.66,0.17+0.08*cos(121*i)],i+245,sunk = 0.13);
}

// The photograph through the west doorway shows scattered rubble across
// the floor near the opposite openings. The line of the threshold stays open.
for (i = [0:103]) {
  x = 1.83+3.92*sin(i*81.19+23*sin(i*47));
  y = 3.48*cos(i*134.73);
  material(i%3 == 0 ? "lichened-stone" : i%3 == 1 ? JOINTS : ROCK)
    translate([x,y,turf(x,y)-0.03]) rotate(137*i) fallen([0.42+0.23*sin(i*72.3),0.34,0.13+0.08*cos(i*29)],i+917,sunk = 0.12);
}

// The two openings on the right in commons-117846718 have different heads.
// Keep the reveals open to the rooms. The granite ends inside the openings
// are in deep shade. The lintels and projecting window sill catch the light.
module surround(w, bottom, head, depth, lintel, sill) {
  material("sooty-stone") {
    for (a = [0,w-0.055]) box([a,-0.008,bottom],[a+0.055,depth,head]);
    box([0,-0.008,head-0.06],[w,depth,head]);
  }
  material(ROCK) {
    box([-0.34,-0.145,head],[w+0.32,depth+0.07,head+lintel]);
    if (sill) box([-0.18,-0.19,bottom-0.19],[w+0.18,depth+0.06,bottom+0.03]);
    for (j = [0:6], right = [false,true]) {
      z = bottom+(head-bottom)*j/7;
      len = 0.24+0.1*cos(147*j+(right ? 12 : 70));
      translate([right ? w : -len,-0.094,z])
        cube([len,0.22,(head-bottom)/7-0.012]);
    }
  }
}
translate([4.92,-14.74,0]) surround(1.38,0.07,2.35,0.65,0.24,true);
translate([-7.82,-9.51,0]) rotate(-90) surround(1.11,-0.26,1.75,0.62,0.28,false);

// Granite rubble in lime mortar. Each patch faces towards negative y.
// Wider stones sit among small pieces packed two to a course. A shallow
// ridge on each piece breaks up the light. The backing closes the joints.
// Width, bedding and chips are estimated from commons-117846688.
function joint(a,b,n,i,key) = i == 0 ? a : i == n ? b :
  a+(b-a)*(i+0.24*sin(i*137+key*43))/n;
function chip(a,b,c,d,key) =
  let(v = rands(-1,1,10,key), w = b-a, h = d-c, q = min(w,h),
      face = [[a,c+h*(0.43+0.28*v[0])],[a+w*(0.12+0.082*v[1]),c],
              [b-q*(0.15+0.114*v[2]),c],[b,d-h*(0.38+0.29*v[3])],
              [b-w*(0.12+0.09*v[4]),d],[a+q*(0.14+0.115*v[5]),d]],
      x = (a+b)/2, z = (c+d)/2, y = -0.011-0.004*v[6])
  concat([[x,0.16,z]],
         [for (i = [0:5]) let(p = face[i])
           [p.x+0.002*(x-p.x)/w,y+0.004*v[i],
            p.y+0.021*sin(273*p.x+137*p.y)+0.011*cos(488*p.x-105*p.y)+0.002*(z-p.y)/h]],
         [[x+0.12*w*v[7],y-0.004+0.004*v[8],z+0.09*h*v[9]]]);
function chips(a,b,c,d,key) =
  let(m = c+(d-c)*(0.48+0.08*cos(63*key)))
  d-c > 0.161 && key%7 < 4 ?
    [chip(a,b,c,m,key),chip(a,b,m,d,key+312)] : [chip(a,b,c,d,key)];
module masonry(pieces,stone) {
  material(stone) polyhedron(points = [for (p = pieces) each p],
    faces = [for (i = [0:len(pieces)-1], j = [0:5])
      let(k = i*8, v = k+1+j, u = k+1+(j+1)%6)
      each [[v,u,k],[u,v,k+7]]]);
}
module rubble(a,b,c,d,key,size = 0.21,light = false,exposed = false) {
  rows = max(1,round((d-c)/size));
  pieces = [for (j = [0:rows-1])
    let(k = key+j, n = max(1,round((b-a)*(0.72+0.13*cos(k*89))/size)),
        low = joint(c,d,rows,j,key), high = joint(c,d,rows,j+1,key))
    for (i = [0:n-1]) each chips(joint(a,b,n,i,k),joint(a,b,n,i+1,k),low,high,97*k+i)];
  // Most of the joints lie almost flush with the wall. Speckled faces
  // are interspersed with weathered grey pieces and patches of lichen.
  shades = exposed ? ["granite","lichened-stone"] : light ? [PALE,ROCK] : [ROCK,"lichened-sarsen"];
  for (m = [0:1]) {
    group = [for (i = [0:len(pieces)-1]) let(v = sin(137*i+29*key))
      if ((v < 0.76 ? 0 : 1) == m) pieces[i]];
    if (len(group) > 0) masonry(group,shades[m]);
  }
}

// A pair of low sills with slightly projecting stones below the two
// outer openings in commons-117846688. The door between them stays clear.
for (y = [-2.65,2.61]) {
  material(PALE) box([6.18,y-0.57,0.28],[6.95,y+0.57,0.47]);
  translate([6.28,y,0]) rotate(-90) rubble(-0.53,0.53,-0.39,0.28,681);
}

// Broken west entrance. On the north side the 2024 survey reaches
// x = -6.93 at y = 1.42, well beyond the inside face of the long wall.
// The photograph shows the width of the returns and missing stones at
// the bottom. The southern reveal has a deep shadow under its head.
for (s = [-1,1]) scale([1,s,1]) {
  north = s > 0;
  top = north ? 2.32 : 2.27;
  outer = north ? 1.46 : 1.21;
  inner = north ? 1.08 : 0.95;
  core = outer+0.42;
  material(ROCK) box([-7.82,core,-1.1],[-7.2,3.02,top]);
  translate([-7.82,0,0]) rotate(-90) rubble(-3.02,-core,0.06,top,90+23*s,0.143,true);
  // Longer and shorter quoins alternate. The front recedes where
  // the corner stones have fallen out on either side of the opening.
  levels = north ? [0.06,0.26,0.43,0.64,0.84,1.14,1.43,1.68,1.94,2.16,top] :
    [0.05,0.24,0.49,0.67,0.84,0.99,1.18,1.4,1.69,2,top];
  lost = north ? [0.08,0.13,0.21,0.11,0,0.04,0,0.03,0,0.065] :
    [0.08,0.14,0.09,0.05,0.17,0.12,0.02,0,0.055,0.08];
  material(north ? "lichened-sarsen" : "granite")
    box([-7.56,outer+0.18,-0.52],[-7.19,core+0.15,top-0.05]);
  for (j = [0:9]) {
    a = levels[j];
    b = levels[j+1];
    edge = outer+lost[j];
    face = -7.825+0.032*sin(131*j+s*44)+0.42*lost[j];
    key = 233+37*j+13*s;
    material(ROCK) translate([face,edge,a])
      linear_extrude(b-a-0.007)
        polygon([[0,0.034],[0.062,0],[0.49,0],[0.5,core-edge+0.06],[0.025,core-edge+0.03]]);
    translate([face,0,0]) rotate(-90)
      if (lost[j] < 0.07 && j%3 != 0)
        masonry([chip(-core,-edge,a,b,key)],PALE);
      else rubble(-core,-edge,a,b,key,0.126,true);
  }
  // Splayed stonework inside the doorway, set back from the outer jamb.
  if (north) {
    material("lichened-sarsen") {
      box([-7.36,inner,-0.31],[-6.72,1.99,top-0.04]);
      box([-7.54,outer+0.02,-0.34],[-7.26,1.76,top-0.1]);
    }
    translate([0,inner,0]) rubble(-7.36,-6.72,0.04,top-0.04,766,0.142);
    translate([-7.36,0,0]) rotate(-90) rubble(-1.55,-inner,0.08,top-0.04,141,0.137);
  } else {
    // Shadowed return on the right in commons-117846688. The projecting
    // head bridges two broken uprights. The depth of the recess is a guess.
    material("granite") {
      box([-7.36,inner,-0.31],[-6.72,1.99,0.99]);
      box([-7.4,1.36,0.97],[-6.72,1.96,top-0.12]);
      box([-7.3,0.95,0.91],[-6.72,1.065,1.55]);
      box([-6.88,1.055,0.97],[-6.71,1.38,1.54]);
      box([-7.48,1.03,1.53],[-6.78,1.55,top-0.09]);
    }
    material("lichened-stone") {
      translate([-7.22,1.21,1.31]) rotate([0,2,-3])
        fallen([0.94,0.77,0.32],135,0.092);
      translate([-7.17,1.22,0.92]) fallen([0.67,0.61,0.1],132,0.08);
      translate([-7.16,1.33,2.09]) fallen([0.78,0.68,0.147],111,0.08);
    }
    translate([-7.36,0,0]) rotate(-90) rubble(-1.53,-inner,0.06,0.97,618,0.156,false,true);
    translate([-7.48,0,0]) rotate(-90) rubble(-1.48,-1.03,1.54,top-0.09,739,0.166,false,true);
    translate([0,inner,0]) rubble(-7.36,-6.73,0.04,0.92,815,0.14,false,true);
  }
}
// Small remnants of the broken top in commons-117846688. The fragments
// taper and overlap over the full wall thickness.
material(JOINTS) ruined_wall([-7.22,-2.24],[-7.22,-1.34],0.6,
  [[0,2.38],[0.018,2.72],[0.1,2.87],[0.24,2.84],[0.27,2.79],[0.42,2.74],
   [0.48,2.65],[0.6,2.58],[0.65,2.47],[0.76,2.43],[0.86,2.29],[0.9,2.26]],base = 2.24);
translate([-7.82,0,0]) rotate(-90) {
  rubble(1.45,2.22,2.27,2.415,134,0.186,true);
  rubble(1.62,2.22,2.415,2.55,72,0.189,true);
  rubble(1.81,2.22,2.55,2.71,491,0.16,true);
  rubble(1.99,2.16,2.71,2.822,81,0.155,true);
}
material(ROCK) translate([-7.36,1.73,2.3]) fallen([0.64,0.4,0.165],125,0.075);
for (s = [-1,1],j = [0:28]) {
  x = -7.93+0.29*cos(107*j);
  y = s*(1.89+0.68*sin(127*j));
  material(j%7 == 2 ? "lichened-stone" : "rough-turf")
    translate([x,y,0.20+0.09*(abs(y)-1)]) rotate(41*j)
      fallen([0.44,0.36,0.16+0.134*cos(71*j)],j+265,0.21);
}

// The north window in the west wall keeps its sill.
translate([-7.82,0,0]) rotate(-90) {
  for (v = [[-14.65,-13.81,2.2],[-12.99,-10.92,2.16],[-9.88,-3.02,2.22],
            [3.02,3.72,2.18],[4.58,9.51,2.17],[10.62,13.24,2.12],[13.24,14.39,1.49]])
    rubble(v.x,v.y,-0.08,v.z,580+round(17*v.x),0.294);
  rubble(3.72,4.58,-0.08,1.03,325);
  rubble(-13.81,-12.99,-0.08,0.81,281);
}
// The short end of the cottages faces south. The larger stones are down
// near the foot. The broken upper edges follow the flight points above.
translate([0,-14.74,0]) {
  rubble(-7.69,-1.44,-0.71,2.42,207,0.302);
  // A broad dark face beneath the weathered gable is visible from the moor.
  rubble(-1.44,4.92,-1.22,2.61,363,0.269,false,true);
  rubble(6.3,6.9,-1.34,2.61,393);
  rubble(4.92,6.3,-1.34,0.06,477);
  rubble(-0.97,3.2,2.61,3,19,0.21,false,true);
  rubble(-0.47,1.71,3,3.43,28,0.21,false,true);
  rubble(0.4,1.21,3.43,3.79,62,0.21,false,true);
  rubble(3.94,5.99,2.61,3.09,139,0.21,false,true);
  rubble(4.63,5.49,3.09,3.42,178,0.21,false,true);
}
// The two low sills frame the sea beyond the far doorway.
translate([6.28,0,0]) rotate(-90) {
  for (v = [[-4.1,-3.14,2.21],[-2.08,-0.62,1.79],[0.54,2.12,1.8],[3.18,3.86,2.13]])
    rubble(v.x,v.y,-0.54,v.z,210+round(91*v.y),0.235);
}


// Grass against the foot of the southern wall and the fallen stones at
// its east end. Interpolate the sloping ground in the 2022 terrain grid.
for (j = [0:41]) {
  x = -7.64+0.37*j;
  z = lookup(x,[[-7.8,-0.17],[-6,-0.26],[-3,-0.51],[1,-0.83],[5,-1.2],[7,-1.35]]);
  translate([x,-14.98+0.29*sin(j*163),z-0.075]) rotate(17*j)
    material(j > 27 && j%3 ? "lichened-stone" : "rough-turf")
      fallen([0.7+0.36*sin(j*91),0.86,0.196+0.105*sin(j*121)],j+407,0.17);
}
