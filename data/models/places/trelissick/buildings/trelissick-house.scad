use <openheritage-1.scad>

// Centre of the main ranges, with the south portico facing -Y.
// Heights above 39.24 m OD. Roof profiles from the three laser flights.
WALL = "stained-concrete";
TRIM = "carved-grey-stone";
ROOF = "slate";
IVORY = "white-render";
GLAZING = "window-glass";
FRAME = "white-paint";

module mass(x,y,z,dx,dy,h,m) {
  material(m) translate([x,y,z]) cube([dx,dy,h]);
}

// The return behind the south front and the smaller north ranges.
house([-15.02,-8.56],[-6.74,13.07],8.96,12.42,WALL,ROOF,along="y",hip=4.26,overhang=.031,base=-1.24);
house([-11.15,-7.3],[-4.09,10.97],8.71,11.86,WALL,ROOF,along="y",hip=4.49,overhang=.036,base=-1.12);
house([-11.36,2.1],[-3.97,10.56],9.02,12.42,WALL,ROOF,hip=1.47,overhang=.038,base=-1.2);
house([-4.15,-4.13],[4.71,9.23],7.66,9.59,WALL,ROOF,hip=2.2,overhang=.05,base=-1.11);
mass(-4.23,-4.18,-1.23,9.12,5.53,10.022,WALL);
house([4.32,-3.22],[13.46,12.92],8.49,9.54,WALL,ROOF,along="y",hip=2.55,overhang=.049,base=-1.27);
house([.57,8.94],[4.71,15.89],4.22,5.07,WALL,ROOF,along="y",hip=2.59,base=-1.5);

// The main block. A low parapet hides the foot of the slates.
house([-15.43,-12.97],[21.28,-4.04],8.04,12.51,WALL,ROOF,hip=4.51,overhang=.049,base=-1.29);
mass(-15.53,-13.02,7.77,36.89,.36,1.43,WALL);
mass(-15.66,-13.22,7.78,37.19,.56,.272,TRIM);
mass(-15.6,-13.15,9.139,37.06,.53,.108,"lead");
mass(-15.42,-13.075,4.676,36.72,.133,.16,TRIM);
mass(-15.456,-13.084,7.824,.756,26.344,1.38,WALL);
mass(-15.658,-13.143,7.74,.954,26.385,.285,TRIM);
mass(-15.54,-13.1,9.18,.94,26.35,.095,"lead");
mass(-15.54,-13.13,4.62,.75,26.317,.14,TRIM);
mass(20.96,-13.09,7.76,.39,9.08,1.44,WALL);
mass(21.05,-13.09,7.81,.427,9.11,.27,TRIM);
mass(21.18,-12.99,-1.1,.29,9.09,9.013,WALL);
mass(13.16,-6.14,-1.43,8.14,4.26,8.64,WALL);
material(ROOF) translate([13.14,-1.87,7.19]) rotate([0,0,-90])
  slab(8.22) polygon([[0,0],[4.32,0],[4.32,2.01]]);

module light(w,h,below=false,panes=[3,2]) {
  mass(-w/2-.117,-.07,-.09,w+.234,.176,h+.199,TRIM);
  translate([0,-.183,0]) sash_window(w,h,panes,below=below?[3,3]:panes,frame=FRAME,glass=GLAZING);
  mass(-w/2-.141,-.227,-.102,w+.282,.281,.107,"fine-ashlar");
}
module pair(large=false) {
  translate([0,0,.81]) light(1.235,2.952,large,large?[3,2]:[1,1]);
  translate([0,0,5.21]) light(1.22,2.045);
}
for (x=[-13.53,-10.51,-7.49,13.23,16.25,19.27]) translate([x,-12.97,0]) pair();
for (y=[-11.16,-8.02,-4.88,-1.74,1.4,4.54,7.68,10.82])
  translate([y< -4.11?-15.45:-15.05,y,0]) rotate([0,0,-90]) pair(true);
for (x=[-13.33,-10.86,-8.47,5.9,8.88,11.86])
  translate([x,x<0?13.08:12.93,0]) rotate([0,0,180]) pair(true);
for (y=[.8,4.47,8.13,11.21]) translate([13.47,y,0]) rotate([0,0,90]) pair(true);
for (x=[-15,-5.95,11.73,20.86]) material("black-iron")
  translate([x,-13.119,.08]) cylinder(7.81,r=.064,$fn=9);

// Five bays behind the six fluted Ionic columns on the south front.
module steps(width,reach,n) {
  for (j=[0:n-1]) {
    d=.318*(n-1-j);
    mass(-width/2-d,-reach-d,-.611,width+2*d,reach+d+.056,.754+j*.15,"granite");
  }
}
translate([2.916,-13.02,0]) {
  steps(16.29,2.33,5);
  mass(-8.14,-.173,.71,16.28,.343,8.28,IVORY);
  for (x=[-5.784,-2.892,0,2.892,5.784]) {
    translate([x,-.176,.762]) light(1.224,3.023,true);
    translate([x,-.176,5.26]) light(1.174,1.813);
  }
  translate([0,0,.739]) portico(16.13,2.166,7.04,6,.47,"ionic",IVORY,rise=1.916,flutes=true);
  material("slate") translate([0,-15.08+13.02,8.938])
    slab(4.93) polygon([[-8.064,0],[8.064,0],[0,1.88]]);
  // The glazed strip above the pediment.
  mass(-5.84,-10.51+13.02,10.8,11.68,.37,1.421,"window-glass");
  for (i=[0:18]) mass(-5.85+i*.644,2.43,10.82,.066,.132,1.39,FRAME);
  mass(-5.96,2.375,12.133,11.92,2.34,.101,"lead");
}

// West entrance with a high solid base and a glazed upper screen.
translate([-15.056,-.606,0]) rotate([0,0,-90]) {
  mass(-4.19,-4.14,-1.12,8.38,4.19,3.573,IVORY);
  mass(4.182,-2.14,.72,.041,.641,.716,"shadow");
  mass(4.19,-2.18,.679,.069,.71,.085,"fine-ashlar");
  mass(2.777,-4.177,1.609,.851,.062,.36,"black-iron");
  for (i=[0:9]) mass(-4.13+i*.912,-4.137,2.42,.057,.089,1.78,FRAME);
  for (side=[-1,1],i=[0:4]) mass(4.06*side,-4.12+i*.87,2.4,.065,.072,1.83,FRAME);
  translate([0,0,.09]) portico(8.52,4.25,4.13,4,.263,"doric",IVORY,rise=1.367,flutes=true);
  material("lead") translate([0,-4.165,4.88]) slab(4.27)
    polygon([[-4.25,0],[0,1.347],[4.25,0]]);
}
for (y=[-9.36,-4.03,2.51,8.37]) translate([-14.195,y,9.718]) rotate([0,0,-90]) {
  material("white-render") slab(3.13)
    polygon([[-.892,0],[.892,0],[.892,1.21],[0,1.813],[-.892,1.21]]);
  translate([0,-.138,.08]) sash_window(1.09,1.053,[2,1]);
  translate([0,-.073,1.187]) pediment(1.963,.706,stone=FRAME,deep=3.123);
}
for (a=[[-4.448,-8.57,14.05],[10.296,-8.52,14.06],[-11.46,-5.86,14.27],
        [-11.21,1.92,14.19],[-6.58,6.11,14.19],[8.99,5.13,13.97],[16.51,-5.13,13.79]])
  translate([a.x,a.y,8.65]) chimney_stack([1.62,.752],a.z-8.92,WALL,"moulded",TRIM,pots=4,pot_height=.274);

  module end(r,h,m) {
    material(m) translate([10.681,3.763,.071]) cylinder(h,r=r,$fn=18);
  }

// Offset from the centre of the glazing and rise above the stone cornice.
// The two shoulders round up to a raised strip along the crown.
profile = [[-3.61,.012],[-2.64,.045],[-2.46,.24],[-2.09,.575],
           [-1.52,.962],[-1.01,1.161],[-.9,1.624],[-.711,1.934],
           [-.43,2.218],[0,2.37],[.43,2.218],[.711,1.934],
           [.9,1.624],[1.01,1.161],[1.52,.962],[2.09,.575],
           [2.46,.24],[2.64,.045],[3.61,.012]];
module segment(j) {
  a=profile[j]; b=profile[j+1];
  polygon([a,b,b-[0,.087],a-[0,.087]]);
}

// Conservatory on the east side. The laser misses much of the glass.
translate([21.31,-12.676,0]) {
  mass(0,0,-1.22,10.76,7.555,2.136,TRIM);
  mass(0,.1,.821,10.71,7.39,4.21,"glass-wall");
  for (i=[0:25]) mass(.086+i*.421,.034,.807,.039,.127,4.22,"black-iron");
  for (z=[1.49:.672:4.92]) mass(.03,.025,z,10.632,.13,.033,"black-iron");
  for (i=[.006,3.841,6.719,10.26]) mass(i,-.079,.66,.437,.456,4.575,TRIM);
  mass(-.05,-.055,4.99,10.88,7.645,.437,WALL);
  mass(-.103,-.129,5.34,10.964,7.74,.165,TRIM);
  translate([5.47,-.063,0]) {
    steps(3.56,1.155,5);
    translate([0,0,.73]) portico(3.466,1.109,3.963,2,.212,"ionic",IVORY,rise=.894,flutes=true);
  }
  end(2.44,5.31,"glass-wall");
  end(2.49,.861,TRIM);
  // Narrow glazing bars follow the facets of the bowed end.
  for(a=[-80:20:80]) translate([10.681,3.763,.071]) rotate([0,0,a]) {
    mass(2.35,-.429,.68,.116,.135,4.511,WALL);
    mass(2.35,.31,.68,.116,.135,4.511,WALL);
    mass(2.382,-.019,.72,.066,.038,4.21,"black-iron");
    for(z=[1.29:.613:4.84]) mass(2.383,-.37,z,.06,.74,.032,"black-iron");
    mass(2.317,-.474,4.833,.209,.944,.586,"granite");
    mass(2.31,-.478,5.402,.233,.956,.107,TRIM);
  }
  translate([10.681,3.763,5.49]) {
    material("glass") dome(2.507,1.216,28,8);
    material("glass") translate([0,0,.961]) dome(1.09,1.431,20,7);
    for (a=[-90:15:90]) rotate([0,0,a]) material("dark-slate")
      translate([0,-.022,0]) slab(.044) polygon(concat(
        [for (j=[0:9]) [2.55*cos(10*j),1.247*sin(10*j)]],
        [for (j=[9:-1:0]) [2.42*cos(10*j),1.096*sin(10*j)]]));
    for (a=[-90:30:90]) rotate([0,0,a]) material("dark-slate")
      translate([0,-.023,.966]) slab(.046) polygon(concat(
        [for (j=[0:9]) [1.124*cos(10*j),1.461*sin(10*j)]],
        [for (j=[9:-1:0]) [1.04*cos(10*j),1.326*sin(10*j)]]));
    material("lead") translate([0,0,2.36]) cylinder(.151,.169,.086,$fn=12);
  }
  for (j=[0:len(profile)-2]) translate([0,3.931,5.472]) rotate([0,0,90]) {
    material("glass-wall") translate([0,-10.71,0]) slab(10.731) segment(j);
    for (i=[0:13]) material("lead") translate([0,-.821*i,.04]) slab(.064) segment(j);
  }
}

// The edge of the gravel terrace, with a pair of openings to the lawn.
// The fall is measured from the survey. Urns and furniture are estimates.
module urn() {
  material("carved-grey-stone") turned([[.212,0],[.212,.082],[.087,.115],[.084,.238],
             [.203,.272],[.278,.405],[.284,.526],[.33,.55],[.33,.614],[.262,.63]],14);
  material("bare-earth") translate([0,0,.626]) cylinder(.027,r=.24,$fn=14);
}
translate([4.3,-17.71,-.118]) rotate([1.13,-.092,0]) {
  mass(-19.69,-4.92,-.883,43.545,9.849,.883,"pale-gravel");
  for (run=[[-19.71,18.75],[3.18,20.67]]) {
    mass(run[0],-5.01,-.81,run[1],.484,1.149,WALL);
    mass(run[0]-.06,-5.11,.316,run[1]+.117,.655,.096,TRIM);
    for (x=[run[0]+.28,run[0]+run[1]-.28]) translate([x,-4.766,.419]) urn();
  }
  for (x=[-19.43,23.72]) {
    mass(x-.25,-4.772,-.804,.51,3.48,1.149,WALL);
    mass(x-.31,-4.814,.324,.62,3.62,.097,TRIM);
    translate([x,-1.424,.416]) urn();
  }
  for (x=[-10,10]) translate([x,-2.81,0]) {
    for (j=[0:4]) mass(-.923,-.261+j*.112,.448,1.846,.094,.045,"silvered-timber");
    for (j=[0:2]) mass(-.923,.257,.577+j*.122,1.846,.056,.091,"silvered-timber");
    for (side=[-1,1]) {
      mass(.773*side,-.206,-.12,.052,.061,.612,"black-iron");
      mass(.773*side,.211,-.12,.052,.067,1.054,"black-iron");
    }
  }
}
for (x=[-17,-13,-10]) translate([x,-18.31,-.093]) urn();
for (y=[-5.83,-3.69,3.47,5.06]) translate([-19.889,y,.128]) urn();

// Patches of climbing foliage around the three tall eastern windows.
for (i=[0:3]) {
  x=11.649+i*3.052;
  for (k=[0:6]) translate([x+.068*sin(49*k),-13.145,.416+k*.65])
    material((i+k)%3?"hedge":"yew-hedge")
      scale([i==0?.377:.535,.168,.675+.073*sin(61*i+33*k)]) sphere(r=1,$fn=9);
  if(i<3)for (j=[0:3]) translate([x+.58+j*.671,-13.127,4.327+.091*cos(31*i+53*j)])
    material(j%2?"hedge":"yew-hedge") scale([.72,.167,.43]) sphere(r=1,$fn=8);
}
