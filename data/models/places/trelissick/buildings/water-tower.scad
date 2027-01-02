use <openheritage-1.scad>

// Metres above the lawn. Local north is up the garden towards the lane.
$fn = 44;
R = 2.61;
EAVES = 10.51;
SECOND = 3.10;
STONE = "carved-grey-stone";
EDGE = "carved-grey-stone";
ROOF = "slate";
IRON = "black-iron";

module ring(z, radius, h, finish) {
  material(finish) translate([0,0,z]) cylinder(h,r=radius);
}

// Pointed lights to the main room and narrow pointed slits to the stair.
module light(direction, z, r, width, h, pointed=false) {
  kind = "pointed";
  rotate([0,0,direction]) translate([0,-r,z]) {
    material(pointed?EDGE:"brown-granite") translate([0,-.034,-.08]) slab(.18) arch(kind,width+.17,h+.16);
    material("shadow") translate([0,-.051,0]) slab(.04) arch(kind,width,h);
    if (!pointed) {
      material("window-glass") translate([0,-.065,.047]) slab(.024) arch(kind,width-.042,h-.076);
      material("dark-rock") translate([-width/2-.078,-.211,-.074]) cube([width+.156,.241,.077]);
    }
    material("carved-grey-stone") translate([-width/2-.11,-.13,-.095]) cube([width+.22,.26,.095]);
    if (pointed) material("silvered-timber") {
      for (i=[-1:1]) translate([i*.19-.017,-.078,0]) cube([.034,.035,h-.23-abs(i)*.21]);
      for (j=[.31:.31:h-.43]) translate([-width/2,-.08,j]) cube([width,.034,.028]);
    }
  }
}

module dormer(dir) {
  rotate([0,0,dir]) translate([0,-1.864,12.16]) {
    material("silvered-timber") slab(1.45)
      polygon([[-.46,0],[.46,0],[.46,1.04],[0,1.62],[-.46,1.04]]);
    material("shadow") translate([0,-.032,.06]) slab(.06) arch("pointed",.63,1.1);
    for (side=[-1,1]) {
      material("grey-boards") translate([side*.359-.055,-.075,0]) cube([.11,.106,1.049]);
      material("silvered-timber") translate([0,-.181,1.636]) rotate([0,side*51,0])
        translate([min(0,side*.886),-.066,-.059]) cube([.886,.086,.117]);
    }
    material("carved-grey-stone") translate([-.537,-.19,-.09]) cube([1.074,.44,.144]);
    for (z=[.16,.39,.62,.85]) material("dark-timber")
      translate([-.31,-.07,z]) rotate([15,0,0]) cube([.62,.09,.05]);
    for (side=[-1,1]) material(ROOF)
      translate([0,-.19,1.65]) rotate([0,side*51,0])
        translate([min(0,side*.9),0,-.05]) cube([.9,1.65,.10]);
    material(EDGE) translate([0,-.1,1.62]) cylinder(.34,.056,.017,$fn=8);
  }
}

// Thin broken courses seen from the garden and below the stair.
// Hide the stones where the two drums meet. The layout of joints
// is illustrative. Bearings run anticlockwise from the east.
module facing(r, count, east) {
  function edge(j, n, k) = (360/n)*(j+.235*sin(360*j/n*13+127*k))+k*71;
  function level(k) = .04+.167*k+.026*sin(114*k)+.009*cos(82*k);
  function point(a,r,z) = [r*cos(a),r*sin(a),z];
  for (k=[0:59]) {
    n=count + round(5*sin(k*61));
    for (j=[0:n-1]) {
      seed=73*k+17*j;
      a=edge(j,n,k)+.094;
      b=edge(j+1,n,k)-.094;
      if (east ? cos((a+b)/2)>-.59 : cos((a+b)/2)<.9) {
        z=level(k)+.007;
        h=level(k+1)-.005;
        front=r+.018+.006*sin(47*seed);
        mat=seed%9<2?"carved-grey-stone":"granite";
        material(mat) polyhedron(
          [for (top=[0,1], at=[0:3]) let(
            u=at==0 || at==3 ? a : b,
            d=at<2 ? front+.005*cos(151*seed+81*at+121*top) : r-.084,
            v=(top?h:z)+.008*sin(19*seed+211*at+73*top))
            point(u,d,v)],
          [[0,1,2],[0,2,3],[7,6,5],[7,5,4],
           [0,4,5],[0,5,1],[1,5,6],[1,6,2],
           [2,6,7],[2,7,3],[3,7,4],[3,4,0]]);
      }
    }
  }
}

// Short overlapping courses follow the fall of the two slate roofs.
// The survey fixes the pitch. The joints and laps are estimates.
module slate_cone(r, top, height, rows) {
  function radius(z) = r - z*(r-top)/height;
      function pt(a,k,inner,z,h,tip,seed) =
        let(up=k?z+h:tip,dist=radius(up)+(inner?-.061:(k?-.002:.028+.006*cos(seed))))
          [dist*cos(a),dist*sin(a),up];
  material("slate") cylinder(height,r-.02,top-.02);
  for (j=[0:rows-1]) {
    z=height*j/rows;
    h=height/rows;
    n=max(9,round(6.283*radius(z)/.388));
    for (i=[0:n-1]) rotate([0,0,(360*i/n)+j*61]) {
      seed=43*i+137*j;
      tip=z-.012+.009*sin(73*seed);
      material((i+7*j)%7 ? ROOF : "green-slate")
        polyhedron([for (k=[0,1], u=[0:3]) pt(u==0||u==3?.026:360/n-.026,k,u>=2,z,h,tip,seed)],
                   [[0,1,2,3],[7,6,5,4],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]]);
    }
  }
}

module main_tower() {
  facing(R,29,false);
  ring(-.85,R,11.36,STONE);
  ring(0,R+.04,.37,"stained-rubble");
  ring(3.42,R+.095,.117,"granite");
  for (a=[0,-90,180]) light(a,1.747,R,.78,1.572,true);
  for (a=[-49,-139,132]) light(a,4.38,R,.84,2.03,true);
  light(-2,4.8,R,.15,.68);
  ring(9.98,R+.036,.17,EDGE);
  ring(10.19,R+.096,.16,"carved-stone");
  ring(10.35,R+.175,.16,"carved-grey-stone");
  ring(10.477,R+.203,.055,"brown-granite");
  translate([0,0,EAVES]) slate_cone(2.85,.22,5.69,24);

  for (a=[-56,24,134,211]) dormer(a);
  material(IRON) translate([0,0,16.08]) {
    cylinder(1.48,.284,.031,$fn=16);
    cylinder(2.92,r=.031,$fn=8);
    translate([0,0,1.43]) sphere(.144,$fn=12);
    for (i=[1.58,1.72,2.47])
      translate([0,0,i]) cylinder(.043,r=.071,$fn=12);
    for (j=[0,90]) rotate([0,0,j])
      translate([-.363,0,1.746]) cube([.726,.029,.032]);
    translate([-.57,0,2.09]) cube([1.17,.046,.047]);
    translate([0,0,2.09]) slab(.055) polygon([[-.71,0],[-.46,.115],[-.46,-.115]]);
    translate([.39,0,2.09]) slab(.055) polygon([[0,0],[.31,.18],[.31,-.18]]);
  }
}

module stair() {
  facing(1.75,19,true);
  ring(-.68,1.75,11.95,STONE);
  ring(10.17,1.8,.15,EDGE);
  ring(10.32,1.88,.19,"carved-grey-stone");
  ring(10.477,1.918,.055,"brown-granite");
  translate([0,0,10.51]) slate_cone(1.92,.18,3.66,16);
  for (z=[1.08,4.04,7.03,9.67]) light(87,z,1.75,.267,.933);
  material(IRON) translate([0,0,14.11]) cylinder(.48,.05,.017,$fn=8);
  material("brown-granite") translate([-1.872,-.091,14.2]) cube([2.026,.182,.145]);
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

// The clipped bow round the lawn side meets the hedge that is
// mapped beside the lane. The porch stands inside.
// Local ground and hedge tops follow the survey. Ends are estimates.
hedge([[-10.37,1.18,.68],[-4.7,1.06,.53],[-3.73,.26,.56],
       [-3.59,-1.25,.62],[-3.04,-2.62,.63],[-2.06,-3.54,.56],
       [-.73,-4.13,.48],[.66,-4.36,.41],[2.12,-4.4,.31],[3.58,-4.4,.19],[4.82,-4.21,.03],[5.385,-4.156,-.198]],
      1.758,1.482,narrow=.055,round=.214,plant="yew-hedge",base=-.76);

// Side and return of the clipped hedge. The map gives the line
// of the planting. Its height between the photographs is estimated.
hedge([[5.79,-.65,-.32],[5.69,-4.48,-.41],[5.53,-10.65,-.38],[5.32,-17.36,.05],
       [-1.62,-17.79,.54],[-8.75,-18.21,.85],[-11.34,-18.36,1.05]],
       1.64,1.79,narrow=.083,round=.228,plant="yew-hedge",base=-.594);

// Garden wall to the east of the stair, broken by the arched opening.
material("sooty-rubble") translate([4.91,.146,-.91]) difference() {
  cube([6.56,.54,3.54]);
  translate([2.646,-.28,.6]) slab(1.07) arch("pointed",1.24,2.273);
}
for (j=[0:10]) material(j%3==0 ? "old-rubble" : "worn-grey-stone")
  translate([4.88+j*.6,.094,2.59]) cube([.589,.644,.159+.036*sin(j*91)]);

// The lane view shows a dark boarded gate folding away from the arch.
// Height, opening angle and the last part of the paved approach are estimates.
translate([6.944,.089,-.373]) rotate([0,0,-66]) {
  material("black-boards")
    for (j=[0:7]) translate([j*.13,0,0]) cube([.124,.068,1.63+.326*sin(24*j)]);
  material("black-iron")
    for (h=[.28,1.3]) translate([0,-.024,h]) cube([1.028,.04,.06]);
}
