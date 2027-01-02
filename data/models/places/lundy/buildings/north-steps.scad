use <openheritage-1.scad>

// The run follows the Ordnance Survey grid projection of OSM way 34167684.
// The heights are sampled from the Environment Agency ground grid at two metre
// intervals. Width, tread spacing, rail posts and the side of the rail are estimates.
// The white tube follows the rise of each flight, not each tread.
// commons-128795411 shows the rounded elbows and collars at post heads.
// Radii and clearance are estimated. The top 12 m are almost straight.
POST = 0.03;
TUBE = 0.036;
function level(j,z) = j < 0 ? 2*z[0]-z[1] :
  j >= len(z) ? 2*z[len(z)-1]-z[len(z)-2] : z[j];
function hand(j,z) = 1.13+(level(j-1,z)+2*level(j,z)+level(j+1,z))/4;
function rail(run,z,j,t) = let(
  a = hand(j,z), b = hand(j+1,z),
  slope = (b-hand(j-1,z))/2, next = (hand(j+2,z)-a)/2)
  [run*(j+t),0.67,a+(b-a)*t*t*(3-2*t)+t*(1-t)*((1-t)*slope-t*next)];
module pipe(a,b,r = TUBE,paint = "white-paint") {
  material(paint) hull() for (p = [a,b]) translate(p) sphere(r = r,$fn = 9);
}
module stairs(origin,angle,run,levels) {
  translate(origin) rotate(angle) {
    for (j = [0:len(levels)-2]) {
      a = levels[j];
      b = levels[j+1];
      steps = max(1,round(run/0.38),round(abs(b-a)/0.21));
      material("granite") for (i = [0:steps-1]) {
        h = a+(b-a)*(i+0.5)/steps+0.14;
        translate([run*(j+i/steps),-0.69,h-1.07]) cube([run/steps+0.014,1.38,1.07]);
      }
    }
    for (j = [0:len(levels)-1]) {
      h = hand(j,levels);
      material("white-paint") translate([run*j,0.67,h-1.65]) cylinder(h = 1.65,r = POST,$fn = 10);
      if (j < len(levels)-1)
        for (k = [0:2]) pipe(rail(run,levels,j,k/3),rail(run,levels,j,(k+1)/3));
      if (j > 0 && j < len(levels)-1) {
        // Sleeves at the uprights, with traces of oxide on the upper run.
        a = rail(run,levels,j-1,0.958);
        b = rail(run,levels,j,0.042);
        pipe(a,b,0.048);
        if (angle > -45 && (j == 22 || j == 24))
          pipe(a,a*0.85+b*0.15,0.049,"rail");
      }
    }
  }
}
stairs([-16.28, 24.63,0],-56.533,1.968,
  [-8.35, -7.51, -7.19, -6.76, -6.28, -5.93, -5.44, -4.92, -4.32, -3.73, -3.24, -2.38, -1.75, -0.98, -0.46, -0.0]);
stairs([0.0, 0.0,0],-39.159,1.950,
  [-0.0, 0.1, 0.11, 0.48, 1.08, 1.55, 2.04, 2.57, 3.1, 3.7, 4.62, 5.19, 5.78, 6.56, 7.57, 9.02, 9.67, 10.17, 11.23, 12.45, 14.24, 15.56, 17.48, 19.0, 20.58, 22.02, 23.34]);

// Connect the two offset runs across the turn in the path.
pipe([0.559,0.371,1.13],[0.423,0.519,1.13]);
// At 44 to 49 m from the bend the 2024 flight sees granite about
// 3 m above the treads to the right on the descent (commons-128795411).
// Heights are relative to the bend. The breaks between rocks are estimates.
// A view down the stairs shows the joints close up. The face leans
// away from the pipe at the foot and splits into three planes above it.
// Fractures and recesses are inferred from commons-128795411. The
// library calls a rough, pale block of uncut granite bare-sarsen.
crests = [[42.74,17.68],[43.48,18.69],[44,19.61],[44.34,20.88],[45,21.87],
  [46,22.83],[46.71,23.89],[47.04,24.13],[48,24.39],[49.26,24.35]];
NX = 33;
NZ = 19;
function face(i,j) = let(
  r = rands(-1,1,3,1507+i+53*j),
  x = 42.74+6.52*(i+(i == 0 || i == NX ? 0 : 0.29*r[0]))/NX,
  u = (j+(j == 0 || j == NZ ? 0 : 0.26*r[1]))/NZ,
  z = lookup(x,crests)-4.46*(1-u)+0.034*r[2],
  split = max(0,1-abs(z-20.62-0.53*(x-45.3)+0.087*cos(175*x))/0.18),
  joint = max(0,1-abs(x-44.73-0.25*(z-19.2))/0.15),
  lean = 0.65*pow(u,5)+0.29*pow(1-u,3),
  y = 1.08+lean+0.083*sin(154*x+74*z)+0.044*cos(179*z-31*x)+0.041*r[2]+0.138*split+0.164*joint)
  [x,y,z];
function index(i,j) = j*(NX+1)+i;
module crag() {
  front = [for (j = [0:NZ],i = [0:NX]) face(i,j)];
  // A narrow joint between this face and the shelf behind it.
  back = [for (pt = front) [pt.x,2.02,pt.z-0.16]];
  outlines = concat([for (i = [0:NX-1]) index(i,0)], [for (j = [0:NZ-1]) index(NX,j)],
    [for (i = [NX:-1:1]) index(i,NZ)], [for (j = [NZ:-1:1]) index(0,j)]);
  n = len(front);
  surface = [for (j = [0:NZ-1],i = [0:NX-1]) let(
    a = index(i,j), b = index(i+1,j), c = index(i,j+1), d = index(i+1,j+1))
    each ((i+j)%2 ? [[a,c,b],[b,c,d]] : [[a,c,d],[a,d,b]])];
  material("bare-sarsen") polyhedron(points = concat(front,back),
    faces = concat(surface,[for (t = surface) [n+t[2],n+t[1],n+t[0]]],
      [for (k = [0:len(outlines)-1]) let(a = outlines[k], b = outlines[(k+1)%len(outlines)])
        each [[a,b,n+b],[a,n+b,n+a]]]));
  // Small tufts on the break just above the rail. All clear of the treads.
  for (i = [0:16]) {
    x = 44.41+i*0.082;
    h = 20.62+0.53*(x-45.3)-0.087*cos(175*x);
    material(i%4 ? "rough-turf" : "lichened-sarsen")
      translate([x,1.158+0.05*cos(62*i),h-0.03]) rough_stone([0.148,0.215,0.056+0.047*sin(i*81)],176+i,sunk = 0.055);
  }
}

// 2024 flight returns behind the crag. There are two exposed shelves
// divided by a cleft. The higher one continues above the last tread.
// Heights every half metre, by linear interpolation within triangles
// joining the survey points. The first row runs from (41,1.5) to (53,1.5).
shoulder = [
  [15.82,16.15,16.59,17.13,17.66,18.02,18.83,20.38,21.9,22.55,22.28,22.55,23.15,24.25,24.09,24.02,24.25,24.41,24.5,24.47,24.61,24.74,24.66,24.72,24.75],
  [15.17,15.77,16.03,16.7,17.47,18.78,20.11,21.14,21.88,22.37,22.74,22.81,23.71,24.18,24.34,24.34,24.32,24.24,24.45,24.41,24.45,24.62,24.82,24.82,24.76],
  [14.26,14.7,14.97,16.02,16.92,17.46,18.82,19.99,21.26,21.9,22.29,21.76,23.36,23.46,23.8,24.04,23.87,23.73,24.12,24.08,24.09,24.41,24.77,24.76,24.7],
  [13.21,13.67,14.16,14.67,17.06,16.93,18.74,19.03,20.18,20.08,20.27,20.91,22.56,22.93,23.19,23.15,23.05,23.19,23.44,23.49,23.69,24.15,24.66,24.64,24.63],
  [12.31,13.19,13.93,16.16,16.76,18.15,19.11,19.46,19.53,19.8,19.76,20,21.41,22.87,22.9,22.92,22.93,23.11,23.51,23.61,23.5,23.95,24.4,24.39,24.47],
  [12.46,13.58,14.1,15.4,16.96,18.86,19.15,19.29,19.23,19.26,19.46,19.58,20.25,22.06,22.77,22.8,22.84,23.5,23.72,23.74,23.85,23.16,22.98,23.21,23.59],
  [12.72,13.31,13.85,14.77,16.69,18.59,18.93,18.78,18.74,17.83,19.14,19.09,20.57,20.09,22.13,22.6,22.7,23.01,23.29,23.55,23.23,22.8,22.41,22.3,22.63],
  [11.18,12.1,13.18,14.28,15.18,16.78,18.06,18.55,18.47,18.26,18.86,19.1,19.52,19.64,19.9,21.65,22,21.89,21.96,22.64,22.96,22.66,22.35,22.11,21.91],
  [10.96,11.98,12.97,13.99,15.98,16.57,17.25,17.69,17.94,18.01,18.74,19.27,19.39,19.53,19.54,19.87,21.17,21.7,21.48,22.79,22.54,22.25,21.92,21.67,21.65],
  [11.05,11.79,12.16,12.83,15.66,15.92,16.54,16.71,17.11,17.64,18.13,18.6,18.9,19.12,19.24,19.77,20.36,21.44,21.72,21.98,22.09,21.66,21.13,21.16,21.23],
  [11.83,12.35,12.09,12.37,13.48,14.75,15.99,15.55,16.29,16.74,17.08,17.52,17.96,18.48,18.72,19.06,19.84,20.49,20.71,21.04,21.59,20.9,20.66,20.61,20.65],
  [10.88,11.83,11.94,12.12,13.23,13.74,14.44,15.04,15.41,15.92,16.28,16.64,17.14,17.52,17.62,18.1,18.67,19.45,20.11,19.75,19.87,20.36,20.33,20.24,20.27],
  [10.67,11.28,11.39,12.05,12.88,13.92,14.44,14.99,15.39,15.69,15.99,16.28,16.49,16.99,17.31,17.36,17.77,18.92,18.75,18.87,19.22,19.45,19.5,19.61,19.86],
  [10.17,10.77,11.26,11.65,12.38,13.46,14.89,14.83,15.18,15.68,16.06,16.26,16.53,16.89,17.23,17.47,17.62,18.38,18.66,18.82,18.97,19.02,19.26,19.48,19.54]
];
module granite_shelf() {
  cols = len(shoulder[0]);
  rows = len(shoulder);
  top = [for (j = [0:rows-1],i = [0:cols-1])
    [41+0.5*i,1.5+0.5*j,shoulder[j][i]]];
  n = len(top);
  foot = [for (p = top) [p.x,p.y,p.z-5]];
  path = concat([for (i = [0:cols-2]) i], [for (j = [0:rows-2]) (j+1)*cols-1],
    [for (i = [0:cols-2]) n-1-i], [for (j = [rows-1:-1:1]) cols*j]);
  triangles = [for (j = [0:rows-2],i = [0:cols-2]) let(
    a = cols*j+i,b = a+1,c = a+cols,d = c+1)
    each (abs(top[a].z-top[d].z) < abs(top[b].z-top[c].z) ?
      [[a,c,d],[a,d,b]] : [[a,c,b],[b,c,d]])];
  material("bare-rock") polyhedron(points = concat(top,foot),
    faces = concat(triangles,[for (t = triangles) [n+t.z,n+t.y,n+t.x]],
      [for (i = [0:len(path)-1]) let(a = path[i],b = path[(i+1)%len(path)])
        each [[a,b,n+b],[a,n+b,n+a]]]));
}

// The crest of the ridge lies about 8 m to the left on the way
// down. Median of five closest laser returns at 2 m intervals. Rows
// start at [-28,-16] and end at [44,0], relative to the upper run.
ridge = [
  [-4.0,-2.8,-1.5,-0.1,1.0,0.8,0.1,0.2,0.4,0.6,0.6,0.0,-0.2,-0.3,-0.4,-0.6,-0.7,-1.3,-1.6,-1.1,-1.0,-0.5,0.9,1.5,2.2,2.7,3.3,4.1,4.8,5.9,7.6,9.2,9.4,9.8,11.2,12.2,12.7],
  [-1.4,-1.1,-0.5,0.8,1.4,1.5,0.6,0.7,1.2,1.8,1.8,1.3,1.1,1.0,0.7,0.3,0.4,-0.6,-1.0,-0.1,0.1,0.7,1.5,2.0,2.7,3.8,4.4,5.5,6.5,7.3,8.8,9.9,10.9,11.7,13.0,16.9,18.1],
  [-0.1,-0.0,-0.1,1.2,2.6,1.9,1.3,1.9,2.1,3.3,3.0,2.7,2.5,2.1,1.7,1.2,0.9,0.2,0.5,0.6,1.1,1.5,2.3,2.8,3.8,4.5,5.4,6.4,7.6,9.3,10.4,11.1,12.6,14.1,16.1,18.3,20.2],
  [-1.1,0.6,0.9,2.7,3.1,2.5,2.1,2.2,3.0,3.7,3.5,3.8,3.6,3.1,2.7,2.1,1.4,0.8,1.0,1.5,1.8,2.1,2.7,3.5,4.5,5.5,6.2,7.2,8.1,9.7,11.0,12.2,12.9,15.1,16.5,19.2,19.9],
  [-0.1,0.5,1.1,2.7,2.2,2.2,2.1,1.9,2.6,3.0,3.6,4.0,4.3,4.0,3.9,3.5,2.3,1.0,1.8,2.0,2.3,3.1,3.6,4.5,5.4,6.2,7.5,8.3,9.7,10.9,12.1,13.0,14.5,16.2,18.5,19.4,20.7],
  [-0.3,-0.1,0.3,1.3,1.8,1.2,0.9,1.1,1.4,2.0,2.6,3.2,3.5,3.8,3.6,3.3,2.4,2.3,2.2,2.6,2.9,3.5,4.6,5.2,6.0,7.4,8.0,9.5,10.1,11.2,12.7,14.3,15.4,17.1,18.4,21.3,23.3],
  [-1.2,-0.9,-0.7,-0.3,0.0,0.0,0.1,0.4,0.9,1.2,1.6,2.2,2.3,2.8,2.8,2.5,2.1,1.9,2.1,2.6,3.1,3.8,4.4,5.4,6.6,7.7,9.0,10.2,11.0,12.0,12.8,13.9,15.1,15.9,17.2,20.3,22.3],
  [-2.2,-2.2,-2.0,-0.8,-1.2,-1.3,-1.2,-0.8,-0.3,0.2,1.0,0.8,1.0,1.0,1.5,1.7,1.0,1.2,1.6,1.9,2.6,3.0,3.9,4.2,6.3,7.3,6.9,8.8,10.5,10.9,11.7,12.9,13.7,14.8,15.8,17.2,19.6],
  [-3.5,-3.3,-2.8,-2.5,-2.2,-2.4,-2.4,-2.0,-1.5,-1.2,-0.4,-0.2,-0.1,-0.1,-0.2,0.0,0.2,0.8,1.4,1.8,2.1,2.6,3.2,4.1,5.2,5.7,6.4,6.9,8.1,9.4,10.6,11.6,13.5,14.4,15.6,17.1,18.4]
];
function ridge_top(x,y) = let(
  u = (x+28)/2, v = (y+16)/2, i = floor(u), j = floor(v), a = u-i, b = v-j)
  (1-b)*((1-a)*ridge[j][i]+a*ridge[j][i+1])+b*((1-a)*ridge[j+1][i]+a*ridge[j+1][i+1]);
module outcrops() {
  // Granite ribs and loose blocks along the skyline. The points give
  // the heights. The sizes of the individual blocks are estimates.
  for (i = [0:45], j = [0:6]) {
    key = 46*j+i+131;
    v = rands(-1,1,6,key);
    x = -24.5+1.42*i+0.87*v[0];
    y = -12.41+1.65*j+0.87*v[1];
    z = ridge_top(x,y);
    crest = abs(y+8.1-0.15*x+1.37*sin(x*23)) < 1.32;
    spread = 0.68+0.32*cos(x*33-y*27)+0.26*sin(y*91+x*17);
    if (v[2] < (crest ? 0.71 : -0.41) && (x < 14 || x > 23 || j > 2)) {
      cut = min(0.76,max(-0.82,ridge_top(x-0.61,y)-ridge_top(x+0.61,y)));
      material(v[3] < -0.61 ? "lichened-sarsen" : "bare-rock")
        translate([x,y,z-1.5]) rotate(20+39*v[4])
          rough_stone([0.65+1.82*spread+0.53*v[4],0.81+1.24*spread+0.49*v[3],1.48+0.31*spread+0.19*v[5]],key,
            taper = 0.14+0.1*v[1],slope = 0.66*cut+0.14*v[0],sunk = 1.7);
    }
  }
}
rotate(-39.159) {
  crag();
  granite_shelf();
  outcrops();
}

// Low stones along the path to the quarters in commons-126673232. The
// line is from way 34167680 and the ground grid, the spacing is approximate.
material("granite") for (p = [
  [-55.8, 65.91, -21.86],
  [-54.06, 64.72, -21.79],
  [-52.32, 63.52, -21.76],
  [-50.58, 62.32, -21.76],
  [-48.84, 61.13, -21.71],
  [-47.1, 59.93, -21.66],
  [-45.36, 58.74, -21.62],
  [-43.62, 57.54, -21.56],
  [-41.88, 56.34, -21.43],
  [-40.14, 55.15, -21.19],
  [-38.41, 53.95, -20.82],
  [-36.67, 52.76, -20.45],
  [-34.93, 51.56, -20.18],
  [-33.19, 50.36, -19.43],
  [-31.45, 49.17, -18.74],
  [-29.71, 47.97, -18.42],
  [-27.97, 46.78, -18.13],
  [-26.23, 45.58, -18.04],
  [-24.49, 44.38, -17.81],
  [-22.75, 43.19, -17.3],
  [-21.01, 41.99, -17.25],
  [-19.27, 40.8, -16.82]
]) translate(p) rotate(56) translate([0,0,-0.12]) cube([0.27,0.32,0.94],center = true);
