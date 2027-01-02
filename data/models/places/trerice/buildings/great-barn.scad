use <openheritage-1.scad>

// The yard slopes down to the left of the projecting cart entrance.
// Heights start at 37.42 m OD on the approach.
W="granite-rubble";
J="warm-granite";
C="pale-granite";
S="slate";
P="sage-paint";
module mass(x,y,z,a,b,h,m=W) {
  material(m) translate([x,y,z]) cube([a,b,h]);
}
module opening(x,y,z,w,h,bars=0) {
  mass(x-w/2,y-.042,z,w,.071,h,"dark-timber");
  mass(x-w/2-.121,y-.116,z+h,w+.242,.174,.144,J);
  mass(x-w/2-.073,y-.085,z-.084,w+.146,.119,.099,C);
  if(bars>0) for(i=[0:bars])mass(x-w/2+(w-.049)*i/bars,y-.104,z,.049,.112,h,P);
}
module vent(x,y,z,w,h) {
  opening(x,y,z,w,h);
  for(i=[0:7]) mass(x-w/2,y-.115,z+i*h/8,w,.108,.053,P);
}
module pier(x,y) {
  for(i=[0:12]) mass(x-.402+(i%3)*.016,y-.19-(i%2)*.027,-.58+i*.449,.778+(i%2)*.057,.62,.444,
    i%5==1?C:i%3==2?J:"grey-sandstone");
}
translate([0,-28.55,0]) {
  // The lower lean-to uses the long plane of the west half of the roof.
  house([-12.03,24.38],[19.39,32.51],5.03,8.52,W,S,base=-3.71,overhang=.087);
  material(W) translate([-11.85,0,0]) rotate([90,0,90]) linear_extrude(13.45)
    polygon([[20.16,-3.04],[24.57,-3.04],[24.57,5.08],[20.16,2.77]]);
  material(S) translate([-12.04,0,0]) rotate([90,0,90]) linear_extrude(13.64)
    polygon([[20.01,2.736],[25.73,5.918],[25.73,6.055],[20.01,2.876]]);
  mass(-12.13,28.343,8.602,31.63,.196,.075,"lead");
  // Opposite ranges of the court.
  house([-11.96,16.76],[-6.3,25.58],3.02,5.26,W,S,along="y",overhang=.116,base=-3.25);
  house([-11.42,5.72],[-7.03,17.05],.29,1.94,W,S,along="y",overhang=.098,base=-3.24);
  house([11.92,8.14],[19.63,28.41],4.84,7.82,W,S,along="y",overhang=.112,base=-.68);
  // Raised entrance on each side of the barn.
  house([1.54,20.56],[6.71,27.47],5.15,7.26,W,S,along="y",base=-1.24,overhang=.106);
  house([1.36,30.28],[6.16,36.03],4.71,6.91,W,S,along="y",base=-1.49,overhang=.12);
  for(x=[1.93,6.29])pier(x,20.56);
  mass(2.27,20.312,3.319,3.721,.441,.31,J);
  mass(2.32,20.475,-.35,3.6,.128,3.67,"black-iron");
  mass(3.77,20.403,-.29,2.17,.085,3.57,P);
  for(i=[0:10])mass(3.802+.203*i,20.379,-.23,.014,.026,3.49,"dark-timber");
  opening(4.14,20.55,5.27,1.09,.929,8);
  for(side=[-1,1])translate([4.1,20.466,7.391])rotate([0,side*39.12,0])
    mass(side<0?-3.501:0,-.055,0,3.501,.19,.082,"lead");
  // The left pier stands at the head of the raised cobbled approach.
  // Capping falls from 38.1 m to 37.2 m as the wall runs downhill.
  translate([1.98,5.92,-.23]) rotate([4.14,0,0]) {
    mass(-.263,0,-1.98,.526,14.58,1.87);
    for(j=[0:29]) mass(-.29+(j%3)*.008,j*.486,-.144,.566,.478,.181+.018*(j%3),j%4==0?J:"grey-sandstone");
  }
  // The painted panels are deliberately blank.
  mass(4.06,20.33,1.03,1.47,.07,1.13,"dark-timber");
  mass(4.127,20.288,1.102,1.343,.05,.99,"red-paint");
  mass(8.35,20.813,1.43,.897,.127,1.23,"white-paint");
  // Small ventilated room and the sliding doors on the lower side.
  house([6.46,20.99],[9.64,24.49],3.16,4.59,W,S,hip=1.56,overhang=.17,base=-.53);
  mass(6.57,20.946,.045,2.83,.083,2.97,P);
  for(x=[7.72,8.48,9.17])vent(x,20.87,.369,.436,.78);
  mass(-2.87,20.111,.773,1.293,.134,1.959,P);
  opening(-2.258,20.108,-1.691,1.218,2.05);
  for(x=[-5.01,.328])vent(x,20.15,-1.051,.788,.904);
  opening(.374,20.15,1.657,.704,.887,4);
  opening(10.318,24.37,.64,1.456,2.993,4);
  // Narrow paved ramp and its two rails beside the cart entrance.
  translate([9.64,20.18,.03]) rotate([8.11,0,0]) {
    mass(0,0,-.75,1.414,4.35,.75,"grey-sandstone");
    for(j=[0:6])mass(0,j*.611,-.091,1.413,.607,.123,C);
    for(z=[.57,.96])mass(1.34,.04,z,.056,4.17,.052,"pale-sage-paint");
    for(i=[0:3])mass(1.34,.057+i*1.35,0,.057,.058,.978,"pale-sage-paint");
  }
  translate([11.922,8.21,0])rotate([0,0,-90]) {
    for(x=[-3.1,-8.4,-12.1])opening(x,.005,.939,1.24,2.131,3);
  }
  translate([-6.295,17.24,0])rotate([0,0,90])opening(1.09,.005,.03,1.107,1.34,4);
  translate([0,32.53,0])rotate([0,0,180])for(x=[-15.67,-9.6,2.71,7.07,9.82])vent(x,0,1.51,.72,.971);
}
