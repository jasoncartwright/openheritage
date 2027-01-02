// Buckingham Palace. Metres from a point in the quadrangle. Front faces -y.
// OSM r5208404, turned into the axes of the east front, gives a width of
// 108 m and an inner court 74 by 70 m. EA 2022 surface minus terrain gives
// 24–28 m on the east range, 18–21 m on the returns and 26 m on the ballroom.
// Bay counts from NHLE 1239087. Storeys and trim scaled from Commons 47978759,
// 33269382 and 113624932. Small offsets give the mouldings their relief.
use <openheritage-1.scad>

white = "portland-stone";
buff = "smooth-buff-stone";
edge = "fine-ashlar";
front = -49;
ledge = 7.6;
entablature = 21;
court = 37;
bow = 7.4;

// The picture of balusters is stretched over the whole of a box, four to each, so a long row is cut into pieces.
module balusters(x0,x1,y,z,d,h) {
  n = round((x1-x0)/2);
  for(i=[0:n-1]) material("balustrade") translate([x0+i*(x1-x0)/n,y,z]) cube([(x1-x0)/n-0.02,d,h]);
}

module block(m,x,y,z,w,d,h)
  material(m) translate([x-w/2,y,z]) cube([w,d,h]);

module pediment(w,h,m) {
  material(m) slab(0.45,0.12) polygon([[-w/2,0],[w/2,0],[0,h]]);
  for (s=[-1,1]) translate([0,-0.1,h]) rotate([0,s*atan(2*h/w),0])
    block(edge,s*w/4,-0.24,-0.12,sqrt(w*w/4+h*h)+0.4,0.48,0.25);
  block(edge,0,-0.33,-0.23,w+0.6,0.8,0.29);
}

// Shallow surrounds keep the sash pattern legible over the long elevations.
module sash(x,z,w,h,m=edge,hood=false) translate([x,0,z]) {
  if (hood || h>=3.9) block(m,0,-0.115,-0.14,w+0.36,0.18,h+0.3);
  block("sash-window",0,-0.16,0,w,0.19,h);
  block(m,0,-0.33,h+0.1,w+0.75,0.4,0.19);
  if (hood) translate([0,0,h+0.26]) material(m) slab(0.04,0.42)
    polygon([[-w/2-0.32,0],[w/2+0.32,0],[0,0.63]]);
}

// The bases have two torus mouldings. A bell, corner scrolls and a
// square abacus give the silhouette of the capitals in Commons 33269382.
module shaft(x,y,z,h,r,m) translate([x,y,z]) {
  rich = r>=0.58;
  block(m,0,-1.35*r,0,2.7*r,2.7*r,0.33);
  if(rich) material(m) turned([[1.25*r,0.3],[1.22*r,0.5],[r,0.7],[r*0.85,h-1.12],[r*1.28,h-0.37],[r*1.33,h-0.28]],10);
  else material(m) turned([[r,0.31],[r*0.85,h-0.94],[r*1.28,h-0.29]],6);
  if(rich) for(k=[-1,1]) {
    material(edge) translate([k*r,-r,h-0.52]) rotate([90,0,0]) cylinder(r=0.19,h=0.16,$fn=5);
    translate([k*0.36,-r*0.92,h-1.07])
      rotate([0,k*14,0]) material("carved-stone") slab(0.25,0.1)
        polygon([[-0.06,0],[-0.15,0.41],[0,0.68],[0.15,0.41],[0.06,0]]);
  }
  block(m,0,-1.34*r,h-0.32,2.68*r,2.68*r,0.32);
}

// A vase on a short neck between a continuous foot and coping.
module spindle() material("ashlar")
  turned([[0.112,0],[0.075,0.13],[0.128,0.26],[0.057,0.55],[0.105,0.71]],4);

module balcony(w,out) {
  block(edge,0,-out,ledge-0.52,w,out+0.2,0.55);
  block(white,0,-out-0.09,ledge-0.17,w+0.12,out+0.22,0.17);
  block(edge,0,-out,ledge+0.87,w,0.34,0.18);
  count = floor(w/(out>2?0.48:0.8));
  for(i=[1:count-1]) let(x=-w/2+i*w/count) {
    if(i%7==0) block(white,x,-out,ledge,0.36,0.35,0.94);
    else if(out>2) translate([x,-out+0.17,ledge+0.17]) spindle();
    else block("ashlar",x,-out,ledge,0.2,0.21,0.95);
  }
  if(out>1) block(edge,0,-out,ledge,w,0.34,0.18);
  for(s=[-1,1]) block(white,s*(w/2-0.15),-out,ledge,0.3,out+0.1,1);
}

// Radial joints around the carriage arches. The ground-storey masonry
// is rusticated, in contrast to the smooth pilasters of the upper floors.
module arch_stones(w) {
  for(i=[-7:7]) translate([0,0,6.1-w/2]) rotate([0,12*i,0])
    translate([0,0,w/2]) material(white) slab(0.08,0.47)
      polygon([[-w*0.049,0],[w*0.049,0],[w*0.049+0.05,0.5],[-w*0.049-0.05,0.5]]);
}

module gateway(w) {
  arch_stones(w);
  material(edge) slab(0.12,0.37) arch("round",w+1.1,6.65);
  material("black-iron") slab(0.1,0.41) arch("round",w,6.1);
  for(i=[-5:5]) block("iron",i*w/12,-0.49,0.1,0.075,0.081,5.86-w/2+sqrt(w*w/4-pow(i*w/12,2)));
  for(z=[1,3.8]) block("gold-paint",0,-0.516,z,w,0.025,0.1);
  block(edge,0,-0.56,6,0.72,0.3,0.9);
}

module east(w,n,project,centre=false) {
  depth = -34.5-front+project;
  bay = (w-(project>0?2.2:0))/n;
  top = project>0?24.6:22.9;
  block(white,0,0,-1,w,depth,23.1);
  for(i=[0:12]) block(edge,0,-0.105,i*0.53,w,0.18,0.45);
  for(z=[0.35,6.95,entablature,22.4,top-0.2]) block(edge,0,-0.47,z,w+0.18,0.65,0.31);
  for(i=[0:n-1]) let(x=(i-(n-1)/2)*bay) {
    if(i==floor(n/2) && (centre || !project)) translate([x,-0.1,0]) gateway(centre?4.8:4);
    else if(project && i==1) {
      // The centre of each end pavilion opens between two sashes.
      block("ashlar",x,-0.22,-0.2,2.8,0.25,4.8);
      block(edge,x,-0.41,4.58,3.3,0.5,0.27);
      for(k=[-1,1]) block(white,x+k*1.35,-0.38,0,0.35,0.41,4.66);
    }
    else {
      block("sash-window",x,-0.18,1.1,1.45,0.08,2.45);
      block("sash-window",x,-0.18,5.25,1.4,0.08,0.93);
    }
    sash(x,7.95,1.95,3.98,edge,!project);
    sash(x,14.4,1.85,3.05);
    for(z=[7.95,14.4]) {
      block(white,x,-0.36,z-0.18,2.48,0.42,0.19);
      for(k=[-1,1]) block(edge,x+k*1.06,-0.23,z,0.16,0.24,z<10?4.1:3.18);
    }
    for(k=[-1,1]) block("carved-stone",x+k*0.99,-0.43,11.67,0.21,0.45,0.46);
    if (!project) {
      block(edge,x,-0.25,18.55,3.05,0.3,0.24);
      for(k=[-1,1]) block("carved-stone",x+k*1.06,-0.29,18.77,0.39,0.33,1.45);
    }
    block("sash-window",x,-0.08,19.1,1.55,0.15,0.95);
  }
  if(centre) {
    // Moulded lintels, an apron below the main cornice and a panel in the tympanum.
    for(i=[-1:1]) block(edge,i*bay,-0.44,12.24,2.95,0.48,0.2);
    block(edge,0,-2.16,21.04,w+0.2,2.2,0.39);
    translate([0,-2,22.64]) material("carved-stone") slab(0.12,0.21)
      polygon([[-6.3,0],[6.3,0],[0,2.28]]);
    for(x=[-6,-3,0,3,6]) block(edge,x,-2.94,6.6,0.53,2.98,0.55);
  }
  if(project) {
    for(i=[0:3]) shaft((i-1.5)*bay,-1.05,ledge,13.55,0.64,white);
    for(s=[-1,1]) {
      block(white,s*(w/2-0.6),-1.75,ledge,1.25,1.9,13.6);
      if(centre) shaft(s*(1.5*bay-1.4),-1.06,ledge,13.55,0.59,white);
    }
    block(white,0,-2,21,w,2.1,1.48);
    block(edge,0,-2.36,22.18,w+0.58,2.45,0.31);
    // Dentils under each projecting cornice, visible from the forecourt.
    for(i=[-floor(w/1.48):floor(w/1.48)]) block(white,i*0.72,-2.24,21.92,0.25,0.3,0.3);
    if(!centre) translate([0,-2,22.62]) material("carved-stone") slab(0.13,0.22)
      polygon([[-4.8,0],[4.8,0],[0,2.24]]);
    // Central cartouche, scrolls and reclining forms are low-relief approximations.
    translate([0,-2.16,22.76]) scale([w/18.6,1,1]) {
      material(white) slab(0.19,0.24) polygon([[-0.85,1.57],[0.85,1.57],[0.68,0.46],[0,0],[-0.68,0.46]]);
      for(k=[-1,1]) scale([k,1,1]) {
        material(edge) slab(0.13,0.19) polygon([[0.6,0.15],[1.55,1.38],[2.12,1.21],[3.1,0.58],[5.3,0.19],[4.8,0.04],[2.33,0.25]]);
        material(white) translate([1.62,-0.14,1.51]) sphere(r=0.24,$fn=8);
        for(i=[0:4]) translate([2.31+i*0.57,-0.17,0.09]) rotate([0,28,0])
          block(white,0,-0.065,0,0.2,0.18,0.8-0.12*i);
      }
    }
    translate([0,-2,22.5]) pediment(w,3.28,white);
    balcony(w,centre?3:2);
  } else {
    for(i=[1:6]) translate([(i-3.5)*bay,0,ledge]) pilaster(0.85,13.45,"plain",white,0.32);
    balcony(w,0.76);
    block(white,0,0,22,w,0.42,1.08);
    block(edge,0,-0.1,24.1,w,0.38,0.22);
    balusters(-w/2,w/2,-0.07,22.95,0.28,1.19);
    for(i=[-3:3]) block(white,i*bay,-0.18,22.95,1.5,0.46,1.18);
  }
}

block(white,0,-51.3,21.9,18.6,1,2.7);
translate([0,-51.3,0]) east(18.6,3,2.3,true);
for(s=[-1,1]) {
  translate([s*24.9,front,0]) east(31.2,7,0);
  block(white,s*47.25,-50.4,21.9,13.5,1,2.7);
  translate([s*47.25,-50.4,0]) east(13.5,3,1.4);
  translate([s*47.25,-42,0]) block(white,0,0,-1,13.5,14,23.1);
  translate([s*54,-39.2,0]) rotate([0,0,90*s]) {
    for(x=[-7.5:5:7.5]) {
      sash(x,1.2,1.45,2.5);
      sash(x,8,1.85,4,edge,true);
      sash(x,14.4,1.85,3.1);
      sash(x,19,1.45,1);
    }
    for(x=[-10:5:10]) block(white,x,-0.39,7,0.84,0.48,14);
    for(z=[7,21,22.4,24.9]) block(edge,0,-0.4,z,22,0.62,0.37);
  }
}
material("black-iron") translate([0,-42,23]) cylinder(h=16,r=0.118,$fn=10);

// Returns flanking the quadrangle. Lower on the north (positive x).
module range_windows(n,pitch,h) {
  for(i=[0:n-1]) let(x=(i-(n-1)/2)*pitch) {
    for(z=[1.3,7.3,h-4]) block("sash-window",x,-0.1,z,1.7,0.2,z>10?2.1:3.1);
    block(buff,x,-0.3,10.45,2.4,0.36,0.25);
  }
  for(z=[5.7,h-1]) block(buff,0,-0.36,z,n*pitch,0.46,0.35);
  for(i=[0:n-1]) block(edge,(i-(n-1)/2)*pitch,-0.23,7.03,2,0.35,0.21);
}
for(s=[-1,1]) {
  h=17.4;
  translate([s*court,0,0]) scale([s,1,1]) {
    block(buff,9,-34.6,-1,12,20,17.8);
    block(buff,s>0?9:6.9,-15,-1,s>0?12:7.8,37.1,17.8);
    block(buff,1.55,-6,-1,3.2,22,17.8);
    translate([3,-3,0]) rotate([0,0,-90]) range_windows(13,4.58,h);
    translate([0,5,0]) rotate([0,0,-90]) range_windows(5,3.9,h);
    if(s>0) {
      // Sashes in the low north gallery.
      translate([17.4,-3,0]) rotate([0,0,90]) {
        for(i=[-5:5]) sash(i*4.4,1.25,1.58,3.35,buff);
        block(buff,0,-0.33,5.85,50,0.47,0.33);
      }
      translate([15,-3,0]) rotate([0,0,90]) range_windows(10,4.7,h);
      translate([17.4,28.5,0]) rotate([0,0,90]) range_windows(3,4.2,h);
    }
    else translate([10.8,3,0]) rotate([0,0,90]) range_windows(8,4.5,h);
  }
}
// Facing the courtyard from the east and west.
translate([0,-34.5,0]) rotate([0,0,180]) {
  range_windows(15,4.9,22);
  block(white,0,-2.5,-1,18.6,2.65,20.6);
  translate([0,-2.5,0]) {
    gateway(4.8);
    for(x=[-5,0,5]) {
      sash(x,8.2,2,4.2);
      sash(x,13.9,2,2.3);
    }
  }
  // The pediment is lower than the roof behind it, in the survey.
  for(x=[-7.5:5:7.5]) shaft(x,-3.6,7,10.8,0.62,white);
  block(white,0,-4.7,17.6,18,3,1.2);
  translate([0,-4.7,18.8]) pediment(18,1.6,white);
  material("lead") translate([0,0.1,0]) rotate([90,0,0]) linear_extrude(4.6) polygon([[-9.1,18.8],[9.1,18.8],[0,20.35]]);
}
// The west side steps forward twice: the two wings of the state rooms, and
// the open portico of the Grand Entrance. Commons 91227401.
for(s=[-1,1]) {
  translate([s*34.2,42.3,0]) for(x=[-3.9,0,3.9]) {
    sash(x,8.4,2,4.3,buff);
    sash(x,14.9,1.7,1.7,buff);
  }
  translate([s*34.1,42.3,0]) block(buff,0,-0.4,17.6,12,0.5,0.6);
  translate([s*14.8,38.5,0]) {
    for(x=[-4.1,0,4.1]) {
      sash(x,8.4,2.1,4.7,buff);
      sash(x,14.9,1.8,1.7,buff);
      block(buff,x,-0.4,13.3,2.9,0.5,0.25);
    }
    block(buff,0,-0.45,17.6,12.8,0.55,0.75);
    block("carved-stone",0,-0.15,17,12.8,0.2,0.5);
  }
  translate([s*24.5,35.5,0]) {
    for(x=[-3,-2,2,3]) shaft(x,-0.65,7.6,9.5,0.45,buff);
    sash(0,8.4,2,4.2,buff);
    block(buff,0,-1.3,17.1,7.5,1.5,0.8);
    block(edge,0,-1.5,17.8,7.9,1.7,0.35);
    balusters(-3.6,3.6,-1.1,18.15,0.25,0.9);
  }
  // Iron and glass shelter along the foot of the wall.
  for(i=[0:8]) let(x=s*10.4+s*i*2.95) {
    material("glass") hull() {
      translate([x-1.42,34.6,6.1]) cube([2.84,0.05,0.06]);
      translate([x-1.42,29.6,4.7]) cube([2.84,0.05,0.06]);
    }
    block("black-iron",x-1.47,29.6,4.5,0.1,5,0.12);
    block("black-iron",x-1.47,29.6,0,0.12,0.12,4.7);
  }
  block("black-iron",s*22.5,29.5,4.5,27,0.14,0.2);
  for(i=[0:8]) let(x=s*10.4+s*i*2.95) block("sash-window",x,34.45,1,2,0.3,3.7);
  flat(min(s*8.5,s*37),max(s*8.5,s*37),34.7,42.4,-1,7.6,8.5,"f");
}
// Ground storey of the portico, glazed between its columns.
block(buff,0,26.6,-1,17,12.4,7.9);
block(buff,0,26.2,6.3,17.6,12.5,0.7);
block("portland-stone",0,26.4,6.95,17.3,12.2,0.1);
for(x=[-4.7,0,4.7]) {
  block("sash-window",x,26.5,0.3,2.9,0.2,5.3);
  for(k=[-1.9,1.9]) shaft(x+k,26.3,0,6.3,0.36,buff);
}
for(s=[-1,1]) for(y=[29.5,33]) block("sash-window",s*8.5,y,0.3,0.15,2.4,5.3);
for(z=[7,7.85]) block(buff,0,26.3,z,17,0.33,0.16);
for(i=[-15:15]) block(edge,0.55*i,26.35,7.1,0.16,0.22,0.8);
// Upper storey, open at the front and sides.
for(x=[-7.5,-6.3,-2.9,-1.7,1.7,2.9,6.3,7.5]) shaft(x,27.5,7,10.1,0.5,buff);
for(s=[-1,1]) for(y=[31,34.5,38]) shaft(s*7.5,y,7,10.1,0.5,buff);
translate([0,38.5,0]) for(x=[-4.4,0,4.4]) {
  sash(x,7.5,2.2,4.9,buff);
  sash(x,14.2,1.8,1.8,buff);
}
block(buff,0,26.8,17,17.2,11.8,1.3);
block(edge,0,26.5,18.2,17.9,12.1,0.35);
translate([0,26.9,18.5]) {
  pediment(17.4,2.9,buff);
  translate([0,-0.1,0.3]) material("carved-stone") slab(0.2,0.12) polygon([[-5.6,0],[5.6,0],[0,2.05]]);
}

// Garden side. The two strips of lower roof behind it flank a narrow light well.

translate([0,70.2,0]) rotate([0,0,180]) {
  for(s=[-1,1]) {
    for(x=[10,14.4,18.8]) {
      sash(s*x,2.1,1.55,2.8,buff);
      sash(s*x,7.2,2.25,4,buff);
      sash(s*x,17.9,1.55,1.45,buff);
    }
    translate([s*37.4,2,0]) {
      for(x=[-7:4.65:7]) {
        sash(x,1.7,1.4,2.9,buff);
        sash(x,7.2,2.05,4,buff);
        sash(x,14,1.5,1.4,buff);
      }
      for(z=[6,16.9]) block("pale-golden-stone",0,-0.48,z,19.4,0.58,0.48);
    }
    for(x=[25,50.4]) translate([s*x,0,0]) {
      block(buff,0,-0.45,-1,7.2,8,19.5);
      translate([0,-0.45,0]) {
        sash(0,7,2.5,6,buff);
        sash(0,1.58,1.8,3.15,buff);
        for(k=[-1,1]) block(buff,k*1.72,-0.26,0,0.45,0.46,6.12);
      }
      for(k=[-3,-1.9,1.9,3]) shaft(k,-1.35,6.4,10.3,0.46,"caen-stone");
      for(z=[6,16.6]) block("pale-golden-stone",0,-2.18,z,7.45,2.5,0.74);
    }
  }
  // Garden attic, carved frieze and the pair of cornices. The proportions
  // follow Commons 152362903, without the temporary event awning.
  for(z=[6,16.4,20.5]) block("pale-golden-stone",0,-0.56,z,44,0.64,0.53);
  for(z=[5.62,16.02,20.16]) block(edge,0,-0.33,z,44.2,0.58,0.19);
  for(s=[-1,1]) {
    for(x=[10,14.4,18.8]) {
      block(edge,s*x,-0.55,11.53,2.84,0.69,0.21);
      for(k=[-1,1]) block(buff,s*x+k*1.16,-0.27,7.04,0.22,0.38,4.52);
    }
    for(i=[0:10]) translate([s*(8.92+i*1.11),-0.3,13.83]) rotate([0,45,0])
      block("carved-stone",0,-0.12,-0.32,0.64,0.22,0.64);
  }
  block("carved-stone",0,-0.13,21.14,12.76,0.32,2.24);
  for(z=[21.02,23.42,24.59]) block(edge,0,-0.36,z,14.54,0.55,0.27);
  block(buff,0,0,20,14,10,4.8);
  material(buff) translate([0,0,-1]) cylinder(r=bow,h=18,$fn=40);
  material("green-lead") translate([0,0,17]) scale([1,1,0.36]) sphere(r=bow-0.5,$fn=24);
  // The dome stands behind a stone rail, Commons 152362903.
  for(z=[17.1,18.2]) material(buff) translate([0,0,z]) rotate_extrude(angle=180,start=180,$fn=40) translate([bow+0.1,0]) square([0.35,z>18?0.18:0.3]);
  for(i=[-15:15]) rotate([0,0,5.8*i]) block(buff,0,-bow-0.2,17.4,i%5==0?0.8:0.17,0.2,0.85);
  for(z=[6,16.5]) material("pale-golden-stone") translate([0,0,z]) cylinder(r=bow+0.85,h=0.58,$fn=40);
  for(z=[5.76,15.92,16.27,17.08]) material(edge) translate([0,0,z]) cylinder(r=bow+0.55,h=0.19,$fn=40);
  for(z=[6.57,7.39]) material(buff) translate([0,0,z])
    rotate_extrude(angle=180,start=180,$fn=48) translate([bow+0.46,0]) square([0.3,0.17]);
  for(i=[-23:23]) rotate([0,0,3.75*i])
    translate([0,-bow-0.6,6.71]) spindle();
  for(i=[-2:2]) rotate([0,0,36*i]) translate([0,-bow,0]) {
    sash(0,7.2,2.2,4.15,buff);
    // Oval mouldings above the bowed windows.
    translate([0,-0.09,13.99]) rotate([90,0,0]) scale([0.77,1,1]) {
      material("carved-stone") translate([0,0,-0.22]) cylinder(h=0.29,r=0.91,$fn=18);
      material(edge) rotate_extrude($fn=20) translate([0.85,0.09]) circle(r=0.11,$fn=6);
    }
    block(edge,0,-0.4,11.53,2.94,0.68,0.25);
    sash(0,1.8,1.5,2.8,buff);
  }
  for(i=[-90:36:90]) rotate([0,0,i]) shaft(0,-bow-0.1,6.5,10.1,0.58,"caen-stone");
}

// Ballroom and lower ranges along Ambassadors' Court.
translate([-66,3,0]) rotate([0,0,-90]) {
  // Six columns, the dark door behind them and the side windows, Commons 108348602.
  block("black-iron",0,4.35,-0.2,3.8,0.34,5.4);
  for(x=[-15,-11,-7,7,11,15]) translate([x,4.5,0]) sash(0,1.3,1.65,3.7,buff);
  for(x=[-5:2:5]) shaft(x,0,0,7.5,0.39,buff);
  block(buff,0,-0.7,7.45,12,6,0.7);
  translate([0,-0.7,8.1]) pediment(12,1.8,buff);
}
for(s=[-1,1]) translate([s*60.5,92,0]) rotate([0,0,180]) {
  block(buff,0,0,-1,13.2,30,8);
  for(k=[-5.8:2.32:5.8]) shaft(k,-0.8,0,7,0.34,buff);
  for(k=[-4.64:2.32:4.64]) block("glass",k,-0.1,0.8,1.9,0.2,5.9);
  for(k=[1.6:3:29]) block("glass",s*6.6,k-1,0.8,0.25,2.45,5.9);
  block(buff,0,-1.4,6.9,13.4,2,0.92);
  for(k=[1.6:3:29]) {
    block(buff,s*6.68,k-1,3.4,0.31,2.55,0.14);
    block(edge,s*6.68,k+1.54,0.38,0.56,0.38,6.62);
  }
  for(z=[0.42,6.78,7.84]) block(edge,s*6.58,-0.4,z,0.72,30.4,0.26);
  translate([0,-1.4,7.8]) pediment(13.2,1.8,buff);
}
// Roofs. Every height is from the Environment Agency surveys of 2018 and
// 2020, read in the axes of this model. What stands on them is from the
// air, Commons 91227401: lead flats behind parapets, slate on the ballroom,
// green copper on the portico and glass over the courts.
module box(m,x0,x1,y0,y1,z0,z1)
  material(m) translate([x0,y0,z0]) cube([x1-x0,y1-y0,z1-z0]);

// From the rectangle b at z0 up to the rectangle t at z1, each [x0,x1,y0,y1].
// A ridge is a rectangle with no width.
module hip(m,b,z0,t,z1) material(m) hull() {
  translate([b[0],b[2],z0]) cube([b[1]-b[0],b[3]-b[2],0.03]);
  translate([t[0]-0.02,t[2]-0.02,z1-0.03]) cube([t[1]-t[0]+0.04,t[3]-t[2]+0.04,0.03]);
}

// A lead flat on top of a wall. The parapet stands on the sides named:
// f forecourt, b garden, l south, r north.
module flat(x0,x1,y0,y1,wall,z,rail,sides="fblr",m=buff) {
  box(m,x0,x1,y0,y1,wall,z-0.1);
  box("lead",x0+0.1,x1-0.1,y0+0.1,y1-0.1,z-0.12,z);
  for(c=sides) let(
    a=c=="r"?x1-0.35:x0, b=c=="l"?x0+0.35:x1,
    d=c=="b"?y1-0.35:y0, e=c=="f"?y0+0.35:y1) {
    box(m,a,b,d,e,z-0.11,rail-0.14);
    box(edge,a-0.07,b+0.07,d-0.07,e+0.07,rail-0.15,rail);
  }
}

// Panes on a white curb, hipped at the ends.
module rooflight(x,y,w,d,z,h) {
  box("white-paint",x-w/2,x+w/2,y-d/2,y+d/2,z-0.02,z+h*0.45);
  long=max(w,d); short=min(w,d); n=max(1,round(long/short));
  e=(long-short)/2;
  hip("window-glass",[x-w/2+0.08,x+w/2-0.08,y-d/2+0.08,y+d/2-0.08],z+h*0.45,
      w>d?[x-e,x+e,y,y]:[x,x,y-e,y+e],z+h);
  if(n>1) for(i=[-n:2:n]) let(o=i*long/(2*n+1)) if(abs(o)<e+0.1)
    translate([x+(w>d?o:0),y+(w>d?0:o),0]) rotate(w>d?0:90)
      material("white-paint") hull() {
        translate([-0.05,-short/2+0.05,z+h*0.45]) cube([0.1,short-0.1,0.05]);
        translate([-0.05,-0.05,z+h]) cube([0.1,0.1,0.04]);
      }
}

// A chimney with a row of pots along its longer side. z1 is the top of them.
module stack(x,y,w,d,z0,z1,m=buff) {
  top=z1-0.62; long=max(w,d); n=max(1,floor(long/0.62));
  box(m,x-w/2,x+w/2,y-d/2,y+d/2,z0,top-0.2);
  box(edge,x-w/2-0.12,x+w/2+0.12,y-d/2-0.12,y+d/2+0.12,top-0.22,top);
  for(i=[0:n-1]) let(o=(i-(n-1)/2)*long/n)
    material("clay-pot") translate([x+(w>=d?o:0),y+(w>=d?0:o),top-0.02])
      cylinder(h=0.64,r1=0.17,r2=0.13,$fn=5);
}

// East range: a lead slope behind the balustrade, a flat and a fall to the court.
for(s=[-1,1]) scale([s,1,1]) {
  box("lead",9.3,40.5,-48.7,-34.5,21.9,22.2);
  material("lead") translate([9.3,0,0]) rotate([90,0,90]) linear_extrude(31.2)
    polygon([[-46,22.1],[-43,24],[-38.8,24],[-34.9,22.4],[-34.9,22.1]]);
  box(white,9.3,40.5,-34.85,-34.5,22,23);
  for(x=[15,22.8,30.2]) {
    box("white-paint",x-1.2,x+1.2,-41,-39.2,23.9,24.9);
    box("window-glass",x-1,x+1,-40.8,-39.4,24.88,24.96);
  }
  // Water tank house, panelled and open at the top.
  box(white,36.6,41,-41,-35.5,22,27.9);
  for(z=[22.8,27.3]) box(edge,36.45,41.15,-41.15,-35.35,z,z+0.28);
  box(edge,36.6,41,-41,-35.5,27.85,28.1);
  box("lead",37.2,40.4,-40.4,-36.1,28.05,28.12);
  for(x=[37.4,38.8,40.2]) box(edge,x-0.14,x+0.14,-41.08,-35.42,23,27.3);

  // End pavilion, with a hipped lead roof inside high parapets.
  flat(40.5,54,-50.3,-28,21.9,23.2,25.3,"fblr",white);
  box(white,52.9,54,-43.3,-31.5,23,26.8);
  box(edge,52.8,54.1,-43.4,-31.4,26.7,26.95);
  box(edge,40.4,54.15,-28.35,-27.9,20.9,21.3);
  hip("lead",[42.3,52.7,-47.8,-28.6],23.2,[44.2,50.4,-45.4,-30.6],26.1);
  for(y=[-41.2,-33.7]) {
    box(white,44.6,49.2,y-0.85,y+0.85,25.8,27);
    hip("lead",[44.4,49.4,y-1,y+1],26.95,[44.6,49.2,y,y],27.45);
  }
  // Return to the quadrangle.
  flat(40,52,-28,-14,16.7,18.4,19.3,"lr");
  hip("lead",[40.5,51.5,-27.8,-14.6],18.4,[46,46,-27.8,-14.6],20.1);
  for(x=[43.6,47.2,51.6]) stack(x,-26.4,2.3,1.3,18,26);
  // Flats above the two sides of the quadrangle.
  flat(40,s>0?52:47.8,-14,22,16.7,18.2,19.3,"r");
  flat(37,40.1,-6,16,16.7,18.2,19.4,"fbl");
  for(y=[-10,19]) box(buff,40,40.35,y-4,y+(y<0?4.2:3),18.1,19.3);
  rooflight(38.7,5,2.3,7,18.2,1.9);
  // Low gallery round the quadrangle, with a stone rail.
  for(y=[[-34.5,-6],[16,42.3]]) flat(36.6,40.1,y[0],y[1],6.5,7.6,8.5,"l");
}
// Centre of the east range: an attic behind the pediment, two stair houses
// either side of the flagstaff, and the roof of the porch to the court.
flat(-9.3,9.3,-50.4,-34.5,21.9,23.2,23.6,"b",white);
box(white,-9.3,9.3,-50.4,-49.6,22,27.3);
box(edge,-9.45,9.45,-50.55,-49.45,27.15,27.45);
for(s=[-1,1]) {
  box(white,min(s*8.9,s*9.3),max(s*8.9,s*9.3),-49.7,-43,22,27);
  box(edge,min(s*8.8,s*9.4),max(s*8.8,s*9.4),-49.7,-43,26.9,27.15);
  box(white,min(s*4.9,s*9.3),max(s*4.9,s*9.3),-43.2,-34.6,22,28);
  box(edge,min(s*4.75,s*9.45),max(s*4.75,s*9.45),-43.35,-34.45,27.8,28.05);
  box("lead",min(s*4.9,s*8.9),max(s*4.9,s*8.9),-49.6,-43.2,22.5,25);
  box("lead",min(s*5.2,s*9),max(s*5.2,s*9),-42.9,-34.9,28,28.12);
  box("white-paint",s*6.9-0.9,s*6.9+0.9,-40,-37.2,28,28.5);
}
material("lead") translate([-4.95,0,0]) rotate([90,0,90]) linear_extrude(9.9)
  polygon([[-46.5,23.1],[-43,24.9],[-37.5,24.9],[-34.6,23.3],[-34.6,23.1]]);

flat(52,54.4,-28,22,6.5,7.6,8.5,"r");
rooflight(50.7,-9.4,1.3,1.3,18.2,1);
rooflight(50.8,9,1.3,1.5,18.2,1);
// North side.
for(c=[[42.3,-6.1,3,1,21],[42.3,15.9,2.6,1,21],[42.8,-14.4,2,1,21.2],[46.4,-14.4,1.1,0.9,21.2],
  [49.6,-14.3,2.9,1.1,21.3],[44,-2.8,0.9,1.3,20.9],[44,0.3,0.9,1.2,20.9],[44,7,0.9,1.6,20.9],
  [44,10.3,0.9,1.3,20.9],[44,13.5,0.9,2,20.9],[44,21,0.9,1.8,20.9]])
  stack(c[0],c[1],c[2],c[3],18.1,c[4]);
// South side.
for(c=[[-45.6,-14.2,2.4,1,21.2],[-42.3,-14.2,1.8,1,21.1],[-44.5,-5.9,4,1.3,20.9],[-45.6,7,2.5,1.2,20.7],
  [-45.2,15.7,3,0.9,20.8],[-41.2,15.6,1.4,1,20.8],[-44.7,21.9,2.2,1.4,20.8],[-43.5,26.5,0.8,1,20.7],
  [-43.5,35.4,0.9,0.9,20.7],[-43.5,39.8,0.8,0.8,20.7],[-40.6,11.8,0.8,0.8,20.7]])
  stack(c[0],c[1],c[2],c[3],18.1,c[4]);

// Blocks at the corners towards the garden.
box(buff,40,54.4,22,60,-1,16.8);
flat(40,54.4,22,60,16.7,18.2,19.4,"r");
for(y=[22.2,42.1]) hip("lead",[47.2,53.4,y,y+(y<40?19.4:17.3)],18.1,[47.3,50.5,y+1,y+(y<40?18.4:16.3)],18.3);
box(buff,28,40.2,42.3,51.5,-1,18);
flat(28,40.2,42.3,51.5,17.9,18.4,19.4,"f");
box(buff,28,40.2,51.3,60.2,-1,14.6);
box("lead",28.1,40.1,51.4,60.1,14.5,14.8);
for(c=[[33.9,47,1.2,2.4,21.3],[38.3,47.6,1,2.8,21.3],[44.4,45.6,1.1,2.3,20.9],[46.8,27.5,1,2.4,20.9],
  [46.8,33.1,1,2.2,20.9],[46.8,39.4,1,2.8,20.9],[46.8,48.8,1.2,2,20.9],[46.8,51.8,0.8,2,20.9],
  [46.8,57.5,1,1.5,20.9],[46.8,61.1,1,2.2,20.9],[35.8,59.9,3.4,1,20.5],[43.8,59.9,0.8,0.9,20.8],[49.7,64,1,1,20.9]])
  stack(c[0],c[1],c[2],c[3],14.7,c[4]);
rooflight(31,45,1.8,1.8,18.4,1.1);
rooflight(36.2,44.6,1.8,1.8,18.4,1.1);

// Paved alley beside the south return
box("paving",-52,-47.8,-14,8,-1,2.8);
box(buff,-54.4,-40,23,60,-1,16.8);
flat(-54.4,-28,49.8,60,16.7,18.5,19,"");
box(buff,-40.2,-28,42.3,60.2,-1,18);
flat(-40.2,-28,42.3,50,17.9,18.3,19.3,"f");
// Long glazed roof from the ballroom to the state rooms.
hip("green-lead",[-63.5,-37,43,50],18.5,[-63.5,-37,46.5,46.5],20.5);
for(i=[0:3]) hip("glass",[-36.9+i*2.2,-34.8+i*2.2,43,50],18.5,[-36.9+i*2.2,-34.8+i*2.2,46.5,46.5],20.5);
box("white-render",-39,-34.3,50.3,56.6,18.4,22.5);
box("lead",-39.1,-34.2,50.2,56.7,22.45,22.65);
for(c=[[-46.8,54.2,1,3,21.8],[-46.8,66.4,0.9,1.9,20.3],[-38.5,58.2,3.1,1.4,20.3]])
  stack(c[0],c[1],c[2],c[3],18,c[4]);
rooflight(-43.3,52.3,1.5,1.5,18.5,1);

// State rooms. An attic with carved friezes stands behind the portico.
box(buff,-28,28,38.5,51.3,-1,18.5);
box("lead",-21,8.2,39,50.8,18.3,18.6);
box(buff,-21.2,21.2,38.5,39,18.4,22.6);
box(edge,-21.2,21.2,38.3,39.1,22.5,22.75);
box(buff,-28,8.4,50.7,51.3,18.4,21);
flat(8.2,28,38.8,51.3,18.4,22.5,23,"rbl");
rooflight(13,44.7,1.7,7.6,22.5,1);
rooflight(20,45,2,2,22.5,1);
for(s=[-1,1]) {
  box("carved-stone",s*14.6-5.2,s*14.6+5.2,38.36,38.55,19.9,21.8);
  for(z=[19.7,21.8]) box(edge,s*14.6-5.35,s*14.6+5.35,38.3,38.55,z,z+0.14);
  box(buff,min(s*21,s*28),max(s*21,s*28),35.5,39,-1,18.5);
  flat(min(s*21,s*28),max(s*21,s*28),35.5,49.2,18.4,22.5,23,"flr");
  translate([s*24.5,35.5,0]) sash(0,20.1,1.9,1.1,buff);
  box(edge,s*24.5-3.65,s*24.5+3.65,35.3,35.6,22.3,22.5);
  // Lift towers, with a low copper roof on a white box.
  box(buff,s*24.7-3.3,s*24.7+3.3,51.3,60.1,-1,25);
  box(edge,s*24.7-3.42,s*24.7+3.42,51.2,60.2,24.85,25.15);
  box("white-render",s*24.6-2.4,s*24.6+2.4,52.4,59,25,26.6);
  hip("green-lead",[s*24.6-2.6,s*24.6+2.6,52.2,59.2],26.55,[s*24.6-0.8,s*24.6+0.8,54.2,57.2],27.2);
}
rooflight(-23.5,44.6,1.5,1.5,22.5,0.9);
hip("glass",[-19.8,-13,41,49.2],18.6,[-16.4,-16.4,45,45.2],21.6);
hip("glass",[-12.6,-8.6,42,47],18.6,[-10.6,-10.6,44,45],21);
for(x=[-17.3,-14.4,-11.5,-5.4,-1.8,1.4,4.5]) stack(x,51.2,1.3,0.9,18.5,24.9);

// Copper over the portico, and beyond the attic.
for(y=[[26.9,38.6],[39,50.6]]) material("green-lead") translate([0,y[0],0]) rotate([90,0,0])
  mirror([0,0,1]) linear_extrude(y[1]-y[0]) polygon([[-8.9,18.5],[8.9,18.5],[0,21.4]]);

// Glass over the light well behind the garden range.
box(buff,-21.3,21.3,51.3,60.1,-1,18.1);
box("lead",-21.3,21.3,51.3,60.1,18,18.3);
for(i=[0:13]) let(x=-20.9+i*2.99) hip("glass",[x,x+2.9,53.5,58],18.3,[x,x+2.9,55.2,55.3],19.9);

// Garden range.
box(buff,-28,28,60,70.2,-1,19.4);
for(s=[-1,1]) box(buff,min(s*28,s*54),max(s*28,s*54),60,68.2,-1,17);
flat(-28,28,60,70.2,19.3,22.25,23.3,"fblr");
for(s=[-1,1]) rooflight(s*14,65.9,10.2,2,22.25,1.5);
flat(-7.1,7.1,60,70.3,22.2,25.7,26.5,"fblr");
rooflight(0,65.9,7,1.7,25.7,1.1);
for(s=[-1,1]) {
  flat(min(s*28,s*54),max(s*28,s*54),60,68.3,16.8,18.4,19.1,"lr");
  balusters(min(s*28.6,s*46.8),max(s*28.6,s*46.8),68.05,18.3,0.25,1.1);
  box(edge,min(s*28.6,s*46.8),max(s*28.6,s*46.8),67.95,68.4,19.35,19.55);
  flat(s*50.4-3.6,s*50.4+3.6,68,72.6,18.3,18.45,19.5,"blr");
  flat(s*25-3.6,s*25+3.6,70,72.6,17.2,18.45,19.5,"blr");
  // Garden pavilions, whose roofs are glass between lead ribs.
  for(i=[0:9]) let(y=62.1+i*2.98) {
    hip("glass",[s*60.5-6.6,s*60.5+6.6,y,y+2.9],7.9,[s*60.5,s*60.5,y,y+2.9],9.8);
    hip("lead",[s*60.5-6.7,s*60.5+6.7,y+2.86,y+3.02],7.95,[s*60.5,s*60.5,y+2.86,y+3.02],9.88);
  }
}
for(x=[38.5,41.5]) stack(x,69.9,1,0.8,17,19.6);

// Ballroom, slate round a lead flat. Stone finials on the parapet, Commons 101288395.
box(buff,-85,-64,36,74,-1,22);
for(z=[20.7,22.3]) box(edge,-85.3,-63.7,35.7,74.3,z,z+0.35);
hip("slate",[-84.6,-64.4,36.4,73.4],22.6,[-77.5,-70.4,43.3,66.5],25.7);
box("lead",-77.5,-70.4,43.3,66.5,25.68,25.78);
module finial(x,y) translate([x,y,22.6]) {
  box(buff,-0.28,0.28,-0.28,0.28,0,0.55);
  material("carved-stone") turned([[0.12,0.5],[0.34,0.85],[0.36,1.1],[0.1,1.4],[0.03,1.75]],6);
}
for(x=[-84.7,-64.3]) for(i=[0:8]) finial(x,37+i*4.5);
for(i=[1:4]) finial(-84.7+i*4.1,73.6);
box(buff,-81,-68,73.9,77,-1,19.6);
hip("slate",[-81.3,-67.7,73.9,77.3],19.5,[-74.5,-74.5,73.9,77.3],21);
// Tank house and the range towards the south return.
box(buff,-85,-47.5,23,42.2,-1,18.2);
box(buff,-48,-40,23,42.2,14,18.2);
flat(-85,-47.6,22.9,42.2,17.9,18.2,19.2,"fl");
hip("slate",[-84,-43,23.6,42],18.2,[-76.5,-48.5,30,37],21.1);
box("lead",-76.5,-48.5,30,37,21,21.15);
box("weathered-lead",-77.2,-70.2,31.8,37.2,20,24.9);
hip("lead",[-77.4,-70,31.6,37.4],24.9,[-74.5,-73,34,35],25.5);
box("white-render",-58.2,-54,31.1,36,20,23.8);
hip("green-lead",[-58.4,-53.8,30.9,36.2],23.8,[-56.5,-55.7,33,34],24.3);
box(buff,-64,-54.3,36,68,-1,17);
box("lead",-63.9,-54.3,36,67.9,16.9,17.1);
for(i=[0:3]) hip("glass",[-59.8,-55.2,52+i*2.5,54.4+i*2.5],17.1,[-57.5,-57.5,52+i*2.5,54.4+i*2.5],18.7);
// Windows towards Ambassadors' Court, and the pedimented ones of the
// ballroom above Buckingham Gate, Commons 91227401 and 101288395.
translate([0,22.9,0]) for(i=[0:7]) let(x=-81.5+i*4.35) {
  sash(x,1.5,1.5,2.8,buff);
  sash(x,7.4,1.7,3.6,buff);
  sash(x,13.6,1.6,1.7,buff);
}
for(z=[5.9,16.9]) box(edge,-85.1,-47.8,22.55,23,z,z+0.3);
translate([-85,0,0]) rotate([0,0,-90]) {
  for(i=[0:6]) sash(-(41+i*4.7),15.2,1.9,3.2,edge,true);
  for(z=[13.9,19.9]) box(edge,-74,-36,-0.3,0.1,z,z+0.3);
}
translate([-74.5,77,0]) rotate([0,0,180]) for(x=[-4,0,4]) {
  material("shadow") translate([x,-0.05,14.5]) slab(0.1,0.03) arch("round",2.2,3.4);
}
// Kitchens and offices south of the ballroom.
box(buff,-109,-97,37.3,68.5,-1,11.5);
box(buff,-97,-90,57,68.5,-1,11.5);
hip("slate",[-109.3,-96.7,37,68.8],11.4,[-103.8,-99.6,42.3,63.2],14.8);
hip("slate",[-104,-89.9,56.7,68.8],11.4,[-102,-90.1,60.6,63.4],14.8);
flat(-90,-85,42,67.5,-1,13.85,14,"f");
flat(-103,-90,68.5,92,-1,7.5,8.3,"bl");
flat(-99,-90,69,76,7,9.3,9.5,"fblr");
flat(-90,-71.5,76.6,91,-1,9,9.5,"fblr");
flat(-85,-67,73,76.7,-1,7.7,7.9,"");
// Low ranges round Ambassadors' Court, with the colonnade on the forecourt side.
flat(-93,-54,-23,-15.5,-1,8.2,8.7,"bl");
flat(-61.5,-52.2,-15.5,23,-1,9.1,9.9,"lr");
for(y=[-5,13]) rooflight(-57.2,y,3.2,3.2,9.1,1.6);
for(x=[-87,-79,-71,-65]) rooflight(x,-20.3,1.6,1.6,8.2,0.9);
box("white-render",-58.1,-56.3,3.5,5.6,9,10.2);
flat(-93,-54,-27.3,-22.9,6.3,7.4,7.5,"");
box(buff,-93,-54,-23,-22.5,-1,7);
balusters(-93,-54,-27.2,7.4,0.25,1);
box(edge,-93.1,-54,-27.35,-26.8,8.35,8.55);
box(edge,-93.2,-54,-27.65,-27.1,7.05,7.35);
for(x=[-92:3.3:-55]) if(abs(x+73.5)>4.5) shaft(x,-26.9,0,6.3,0.42,buff);
for(x=[-78,-76.6,-70.4,-69]) shaft(x,-27.6,0,6.3,0.42,buff);
box(buff,-78.9,-68.1,-28.3,-26.7,6.3,8.5);
box(edge,-79.1,-67.9,-28.5,-26.7,7.1,7.4);
translate([-73.5,-27.7,8.4]) {
  material("carved-stone") slab(0.5,0.1) polygon([[-1.9,0],[1.9,0],[1.7,0.9],[0.9,1.5],[0.5,2.1],[0,2.4],[-0.5,2.1],[-0.9,1.5],[-1.7,0.9]]);
  for(k=[-1,1]) box("carved-stone",k*4.1-0.9,k*4.1+0.9,-0.4,0.4,0,0.9);
}

// Frieze panels. The terrace below has a file of its own.
for(s=[-1,1]) {
  block("carved-stone",s*14.5,70.15,13,12.1,0.27,1.52);
  block(buff,s*14.5,70.1,14.55,12.55,0.42,0.22);
}
// Long low front towards Ambassadors' Court.
translate([-73,-15.5,0]) rotate([0,0,180]) {
  for(x=[-16:4:16]) sash(x,1.1,1.82,3.8,buff);
  for(z=[0.6,6.15]) block(buff,0,-0.38,z,38,0.58,0.38);
}
// Lamps on the stone piers and a curved return at Constitution Hill.
// Commons 133992827 and 138046228. Centres in local metres from OSM 153405712.
module lantern() {
  material("black-iron") turned([[0.41,0],[0.2,0.35],[0.099,0.43],[0.085,1.32],[0.25,1.46]],6);
  material("window-glass") translate([0,0,1.45]) cylinder(h=0.68,r1=0.21,r2=0.36,$fn=6);
  material("black-iron") translate([0,0,2.11]) cylinder(h=0.36,r1=0.46,r2=0.075,$fn=6);
}
module side_pier() {
  block(white,0,-0.56,-1.45,1.12,1.12,5.38);
  block(edge,0,-0.77,3.78,1.54,1.54,0.32);
  translate([0,0,4.1]) lantern();
}
return_line=[[72,-88.6],[72,-82.3],[77.3,-79.2],[82.8,-72.9],[85.8,-65],[85.8,-61],[92,-61],[92,-28]];
south_line=[[-72,-88.6],[-72,-82.6],[-76.9,-81.3],[-82.5,-76.2],[-86.5,-69.1],[-87.3,-63.9],[-92,-63.9],[-92,-28]];
for(line=[return_line,south_line],i=[1:len(line)-1]) let(a=line[i-1],b=line[i],v=b-a,w=norm(v)) {
  translate([a[0],a[1],0]) rotate([0,0,atan2(v[1],v[0])]) {
    block(white,w/2,-0.26,-1.5,w,0.52,1.8);
    for(z=[0.6,2.85]) block("black-iron",w/2,-0.16,z,w,0.09,0.14);
    block("gold-paint",w/2,-0.16,3.02,w,0.09,0.09);
    for(k=[0:floor(w/0.66)]) material("black-iron")
      translate([k*0.66,0,0.21]) cylinder(r=0.065,h=3,$fn=3);
  }
}
for(line=[return_line,south_line],i=[1,5,6,7]) translate([line[i][0],line[i][1],0]) side_pier();

// Crown, shield, crossed palm branches and pierced iron bands.
// Commons 27394922. Heraldic figures are represented by their outlines.
module gate_badge() {
  gold="gold-leaf";
  material(gold) slab(0.19,0.05) polygon([[-0.48,0.52],[0.48,0.52],[0.41,-0.14],[0.25,-0.43],[0,-0.6],[-0.25,-0.43],[-0.41,-0.14]]);
  material("green-bronze") slab(0.09,0.08) polygon([[-0.4,0.45],[0.4,0.45],[0.34,-0.14],[0.2,-0.37],[0,-0.49],[-0.2,-0.37],[-0.34,-0.14]]);
  block(gold,0,-0.11,-0.48,0.065,0.05,0.94);
  block(gold,0,-0.11,-0.02,0.74,0.05,0.068);
  material(gold) slab(0.12,0.09) polygon([[-0.29,0.57],[-0.42,0.93],[-0.16,0.77],[0,1.12],[0.16,0.77],[0.42,0.93],[0.29,0.57]]);
  for(k=[-1,1]) scale([k,1,1]) {
    material("green-bronze") slab(0.19,0.01) polygon([[0.42,0.26],[0.67,0.64],[0.87,0.65],[1,0.26],[0.74,-0.35],[0.52,-0.52],[0.69,0.02]]);
    for(i=[0:7]) rotate([0,-9*i,0]) translate([0,0,-1.23]) rotate([0,34,0])
      material(gold) slab(0.15,0.035) polygon([[0,0],[0.095,0.27],[0,0.57],[-0.065,0.25]]);
  }
}

// Forecourt frontage along OSM way 153405712. The gilding, finials
// and upright spacing are simplified from Commons 39416501 and 27394922.
translate([0,-88.6,0]) {
  for(s=[-1,1]) {
    for(span=[[4.4,43.6],[48.7,72]]) let(w=span[1]-span[0],x=s*(span[0]+w/2)) {
      block(white,x,-0.35,-1.2,w,0.7,1.34);
      for(z=[0.35,2.7]) block("black-iron",x,-0.18,z,w,0.122,0.13);
      block("gold-paint",x,-0.19,2.96,w,0.13,0.09);
      for(i=[0:floor(w/0.48)]) material("black-iron")
        translate([s*(span[0]+i*0.48),0,0.1]) cylinder(r=0.057,h=3.1,$fn=3);
    }
    for(x=[4.25,44,48.5,72]) translate([s*x,0,0]) {
      block(white,0,-0.61,-1.25,1.25,1.22,5.25);
      for(z=[0,3.8]) block(edge,0,-0.79,z,1.58,1.58,0.34);
      block(edge,0,-0.68,3.23,1.38,1.36,0.17);
      material("carved-stone") translate([0,-0.58,2.61]) rotate([90,0,0]) cylinder(r=0.35,h=0.18,$fn=12);
      if(x!=72) translate([0,0,4.1]) lantern();
      else material("black-iron") translate([0,0,4.14]) cylinder(r1=0.46,r2=0.24,h=0.76,$fn=8);
      if(x==72) material("gold-leaf") translate([0,0,4.89]) sphere(r=0.19,$fn=6);
    }
  }
  for(x=[-46.25,0,46.25]) let(w=x==0?7.4:3.4) {
    if(x==0) {
      for(k=[-1,1]) translate([k*1.84,-0.33,2.07]) gate_badge();
      for(i=[-10:10]) translate([i*0.335,-0.17,3.44]) rotate([90,0,0])
        material("black-iron") linear_extrude(0.1) difference() {
          circle(r=0.175,$fn=10);
          circle(r=0.117,$fn=10);
        }
      block("black-iron",0,-0.26,3.58,w,0.13,0.1);
    }
    for(i=[-8:8]) block("black-iron",x+i*w/16,-0.06,-0.43,0.1,0.12,4.9-abs(i)*0.11);
    for(z=[-0.1,0.4,3.2]) block("black-iron",x,-0.21,z,w+0.12,0.14,0.15);
    for(s=[-1,1]) translate([x,0,4.32]) rotate([0,s*atan(1.7/w),0])
      block("gold-leaf",s*w/4,-0.21,0,sqrt(w*w+2.89)/2,0.14,0.16);
  }
}
