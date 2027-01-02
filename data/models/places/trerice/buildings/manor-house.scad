use <openheritage-1.scad>

// The east lawn is below the drawing. Local levels start at 36.80 m OD.
W = "granite-rubble";
S = "granite-courses";
C = "pale-granite";
D = "carved-grey-stone";
R = "slate";
G = "leaded-panes";
module block(x,y,z,a,b,h,m=W) {
  material(m) translate([x,y,z]) cube([a,b,h]);
}
module pane(x,y,z,w,h,n,t=[],m=C) {
  translate([x,y,z]) mullioned_window(w,h,n,transoms=t,stone=m,glass=G,bar=.093,sill=D,proud=.032);
}
module stack(x,y,w,b,z) {
  block(x-w/2,y-b/2,5.25,w,b,z-5.25,S);
  for(q=[-.45,-.17]) block(x-w/2-.078,y-b/2-.072,z+q,w+.156,b+.144,.138,D);
  block(x-w/2+.065,y-b/2+.069,z,w-.13,b-.138,.115,"dark-stone");
}
module door(w,h) {
  material(C) translate([0,-.013,-.27]) rotate([90,0,0]) linear_extrude(.15)
    arch("segmental",w+.38,h+.42,.36);
  material("dark-timber") translate([0,-.168,-.26]) rotate([90,0,0]) linear_extrude(.052)
    arch("segmental",w,h+.22,.31);
  for (side=[-1,1]) translate([side*(w/2+.15),-.12,0]) {
    block(-.12,-.11,-.21,.24,.21,h-.04,D);
    block(-.17,-.14,h-.36,.34,.26,.13,C);
  }
  block(-w/2-.29,-.214,h+.15,w+.58,.224,.117,C);
}

// The three projecting bays have scrolled ends. The smaller two gables between them have lower round heads.
module crest(x,y,z,tall) {
  half=tall?[[2.04,0],[2.04,.36],[1.87,.52],[1.73,.79],[1.67,1.21],[1.52,1.52],[1.32,1.67],[.92,1.76],[.72,1.92],[.65,2.1],[.7,2.3],[.99,2.5],[1.02,2.63],[.54,2.69],[.45,2.79],[.35,2.93],[0,2.93]]:
   [[1.94,0],[1.94,.39],[1.82,.73],[1.63,.93],[1.42,1.03],[1.1,1.04],[1.04,1.35],[.91,1.66],[.68,1.92],[.42,2.08],[0,2.16]];
  path=concat(half,[for(j=[len(half)-2:-1:0])[-half[j][0],half[j][1]]]);
  translate([x,y,z]) {
    material(W) translate([0,.27,0]) rotate([90,0,0]) linear_extrude(.32)
      polygon(concat([[-half[0][0],-.44],[half[0][0],-.44]],path));
    material(D) translate([0,.29,0]) rotate([90,0,0]) linear_extrude(.43)
      for (j=[0:len(path)-2]) hull() for (k=[j,j+1]) translate(path[k]) circle(r=.069,$fn=8);
    for(side=[-1,1]) {
      translate([side*(tall?1.91:1.55),-.177,tall?.5:.84])
        rotate([90,0,0]) material(C) cylinder(h=.07,r=.143,$fn=12);
    }
    top=tall?2.93:2.16;
    block(-.25,-.11,top,.5,.5,.14,D);
    material(C) translate([0,.13,top+.142]) cylinder(r1=.19,r2=.093,h=.22,$fn=8);
    material(D) translate([0,.13,top+.4]) sphere(.135,$fn=10);
  }
}
// Small recumbent lions with their paws out in front. Their carving is simplified.
module lion(x) {
  translate([x,-56.91,1.215]) {
    block(-.34,-.53,-.34,.68,1.13,.509,D);
    material(C) {
      translate([0,.09,.35]) scale([.316,.505,.262]) sphere(1,$fn=12);
      translate([0,-.224,.497]) scale([.282,.25,.365]) sphere(1,$fn=12);
      translate([0,-.371,.668]) scale([.2,.193,.231]) sphere(1,$fn=12);
      translate([0,-.497,.602]) scale([.135,.121,.092]) sphere(1,$fn=10);
      for(side=[-1,1]) {
        translate([side*.192,-.321,.205]) scale([.101,.252,.088]) sphere(1,$fn=10);
        translate([side*.14,-.348,.816]) sphere(.071,$fn=8);
        for(k=[0:2]) translate([side*.195,-.352,.442+.097*k]) sphere(.084,$fn=8);
      }
    }
  }
}
module bay(x,y,entry=false) {
  house([x-2.03,y+.15],[x+2.03,-26.44],6.17,8.92,W,R,along="y",overhang=.05,base=-1.42);
  block(x-2.05,y-.013,-1.42,4.1,.42,8.85);
  for(z=[.26,3.38,6.21]) {
    if(!entry || z>1) block(x-2.09,y-.12,z,4.18,.245,.144,D);
    for (a=[-2.1,1.97]) block(x+a,y,z,.13,2.91,.132,D);
  }
  crest(x,y,7.36,true);
  pane(x,y-.07,7.42,1.64,1.19,3);
  pane(x,y-.049,4.61,2.64,1.47,4);
  if(entry) translate([x,y,0]) {
    door(1.54,2.49);
    for(k=[-4:4])block(k*.16,-.236,.042,.016,.018,2.014,"black-iron");
    block(-1.28,-.38,-.146,2.56,.46,.184,D);
    block(-.48,-.17,6.84,.96,.19,.39,C);
    material(D) translate([0,-.19,6.82]) rotate([90,0,0]) cylinder(r=.28,h=.095,$fn=8);
  }
  else pane(x,y-.049,1.03,2.71,1.69,4);
}

translate([0,24.95,0]) {
  // The main ridge is off-centre. The longer roof plane falls into the back court.
  material(W) translate([-12.04,0,0]) rotate([90,0,90]) linear_extrude(29.27)
    polygon([[-29.07,-1.31],[-17.63,-1.31],[-17.63,4.81],[-24.92,10.64],[-29.07,6.66]]);
  material(R) translate([-12.12,0,0]) rotate([90,0,90]) linear_extrude(29.46)
    polygon([[-29.24,6.54],[-24.92,10.62],[-17.48,4.62],[-17.48,4.78],[-24.92,10.78],[-29.24,6.7]]);
  block(-12.15,-25.016,10.72,29.52,.194,.115,"lead");
  // Cross-wing and the narrower service range on the west.
  house([-16.71,-31.84],[-7.21,-11.63],6.88,10.58,W,R,along="y",overhang=.064,base=-2.41);
  house([-13.63,-13.21],[-7.52,.18],3.89,6.39,W,R,along="y",overhang=.074,base=-2.96);
  house([-9.33,-6.69],[-6.59,-.34],1.22,2.89,W,R,along="y",overhang=.062,base=-2.36);
  for (y=[-31.87,-11.69]) for (side=[-1,1])
    material(D) translate([-11.96,y,10.66]) rotate([0,side*37.97,0])
      translate([side<0?-6.062:0,-.12,-.01]) cube([6.062,.24,.184]);
  stack(-11.98,-31.20,1.04,.98,11.76);
  stack(-11.62,-12.36,1.58,1.28,11.41);
  stack(-1.84,-20.98,.85,1.08,12.86);
  stack(5.85,-25.31,.86,.96,12.49);
  stack(5.85,-28.43,.93,.97,12.52);
  stack(16.38,-25.05,.82,.86,12.09);
  for(z=[.3,5.92]) block(-8.57,-29.164,z,25.9,.186,.139,D);
  // The Great Hall has four rows of lights with heavier divisions between the pairs.
  pane(-1.7,-29.093,.84,5.27,4.92,8,[1.34,2.99,3.96]);
  for(a=[-1.26,0,1.26]) block(-1.77+a,-29.284,.86,.131,.118,4.87,C);
  for(a=[-1.7,9.21]) {
    block(a-1.87,-29.086,5.87,3.74,1.65,.43);
    crest(a,-29.1,6.23,false);
    pane(a,-29.165,6.46,1.72,1.09,3);
    house([a-1.7,-28.94],[a+1.7,-27.23],6.52,7.98,W,R,along="y",overhang=.014,base=5.81);
  }
  pane(9.25,-29.09,4.42,2.67,1.31,4);
  pane(9.25,-29.09,1.02,2.65,1.71,4);
  bay(-6.72,-31.98);
  bay(3.77,-32.33,true);
  bay(14.86,-32.57);
  // The pair of clipped shrubs flank the walk, with the tops at about 40.1 m OD.
  for (x=[.59,7.03]) translate([x,-36.09,-.18]) {
    material("yew-hedge") rotate_extrude($fn=18) polygon([[0,0],[.68,0],[.93,.48],[1.08,1.26],[1.07,2.85],[.99,3.37],[.85,3.48],[0,3.48]]);
  }
  lion(.89);
  lion(5.87);
  // Rear courtyard. Five dormers and the projecting stair turret.
  for(x=[-4.42,-.97,2.37,7.42,12.58]) {
    translate([x,-19.35,6.19]) rotate([0,0,180]) {
      house([-1.01,0],[1.01,2.96],1.09,1.7,S,R,along="y",hip=.99,overhang=.119,base=-.76);
      pane(0,-.03,.026,1.92,1.025,4);
    }
  }
  translate([0,-17.625,0]) rotate([0,0,180]) {
    for(x=[-13.07,-7.77,-1.44,2.4,6.3]) pane(x,0,3.11,1.63,1.12,3);
    // The lower openings have segmental heads and much paler frames than the mullions above them.
    for(x=[-11.31,-8.79,-5.76,-1.92,-.27,1.38,3.03]) translate([x,0,.21])
      sash_window(1.31,1.97,[3,3],kind="segmental",rise=.299,ring_width=.129,
        glass=x<0?"window-glass":"glass-wall",sides=D,ring=D,sill=C);
    translate([-7.26,0,-.52]) {
      material(D) translate([0,-.03,0]) rotate([90,0,0]) linear_extrude(.123) arch("segmental",1.513,2.88,.337);
      material("pale-sage-paint") translate([0,-.15,0]) rotate([90,0,0]) linear_extrude(.07) arch("segmental",1.263,2.74,.284);
      for(i=[-3:3])block(.17*i-.018,-.226,.06,.021,.027,2.31,"sage-paint");
      block(.42,-.266,1.03,.095,.074,.15,"black-iron");
    }
    translate([-3.87,0,0]) door(1.92,2.07);
  }
  translate([-5.34,-17.29,0]) {
    material(W) translate([0,0,-1.25]) cylinder(h=6.01,r=1.38,$fn=8);
    material(R) translate([0,0,4.72]) cylinder(h=1.79,r1=1.56,r2=.08,$fn=8);
    translate([0,1.34,0]) rotate([0,0,180]) for(z=[1.11,3.26]) pane(0,0,z,.54,.88,1);
  }
  // The round garden bay faces the knot garden below the lawn.
  translate([-16.46,-25.19,0]) rotate([0,0,-90]) {
    material(S) translate([0,0,-1.62]) cylinder(r=1.78,h=8.51,$fn=20);
    material(R) translate([0,0,6.89]) cylinder(h=1.52,r1=1.96,r2=.17,$fn=20);
    material(D) translate([0,0,8.57]) sphere(.25,$fn=10);
    for(z=[2.19,3.07,6.39,6.74]) material(C) translate([0,0,z]) cylinder(h=.144,r=1.868,$fn=20);
    for(a=[-72:18:54]) rotate([0,0,a+9]) pane(0,-1.776,3.71,.548,2.46,1,[1.3]);
    block(-.56,-1.84,-.64,1.12,.28,2.233,"dark-olive-paint");
    for(l=[-.241,.241]) for(v=[.647,1.065])
      block(l-.183,-1.883,v,.355,.072,.336,G);
    for(l=[-.243,.243]) block(l-.18,-1.872,-.49,.353,.054,.89,"dark-green-paint");
    for(j=[0:4]) block(-.86,-2.03-j*.31,-2.42,1.72,.462,1.817-j*.162,D);
    // Small casements and an attic light at the service end of the garden front.
    translate([-10.24,-.26,5.91]) casement_window(.91,.514,3,panes=[1,2],frame="white-paint");
    for(x=[-10.24,-6.17]) {
      translate([x,-.26,3.26]) casement_window(.84,1.087,2,panes=[2,4],frame="white-paint",glass="glass-wall");
      translate([x,-.26,.235]) casement_window(.96,.883,2,panes=[2,3],frame="white-paint");
    }
    for(x=[-3.11,3.68])for(z=[-.33,3.1])translate([x,-.26,z])
      sash_window(1.17,z<1?1.79:2.31,[3,3],frame="white-paint",glass="window-glass");
  }
  // At the inner angle the passage opens immediately beside the stair turret.
  translate([-7.182,-14.018,0]) rotate([0,0,90]) {
    translate([0,0,-.46]) door(1.59,2.4);
    for(x=[-.94,.88]) pane(x,0,2.98,1.331,1.43,2);
  }
  // Low wall between the court and the drive. The gap faces the rear doorway.
  for(q=[[-6.58,9.23],[4.92,10.05]]) {
    block(q[0],-6.57,-1.41,q[1],.57,2.021);
    for(k=[0:floor(q[1]/.47)-1]) block(q[0]+k*.47,-6.606,.57,.465,.636,.13+.017*(k%3),k%3==0?C:D);
  }
  translate([-7.47,-11.26,0]) rotate([0,0,90]) {
    for(x=[.63,3.01,5.37,8.39])pane(x,0,1.71,1.57,1.17,3);
    translate([7.03,0,-.6]) door(1.26,2.19);
  }
}
