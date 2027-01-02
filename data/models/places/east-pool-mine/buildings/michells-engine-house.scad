use <openheritage-1.scad>

// The beam end looks along local +x. The floor is at 109.86 m OD.
// Environment Agency 2020 and 2023 flights give ridge 124.13, deck 119.02,
// chimney lip 131.69 m OD. The flywheel plane is close to y = 2.6 m.
M="rubble";
C="granite";
S="pale-granite";
O="red-paint";
R="dark-red-paint";
B="black-iron";
G="army-green-paint";
module stone(x,y,z,a,b,h,m=M) {
  material(m) translate([x,y,z]) cube([a,b,h]);
}
module bar(a,b,r,m=B,n=10){
  v=b-a;
  material(m) translate(a)rotate([0,acos(v.z/norm(v)),atan2(v.y,v.x)])
    cylinder(r=r,h=norm(v),$fn=n);
}
module xrail(span,n) {
  w=span/n;
  for(k=[0:n])bar([k*w,0,0],[k*w,0,1.025],.042,O);
  bar([0,0,1.025],[span,0,1.025],.044,O);
  for(k=[0:n-1]){
    bar([k*w,0,.03],[(k+1)*w,0,1.017],.022,O);
    bar([(k+1)*w,0,.03],[k*w,0,1.017],.022,O);
  }
}
module light(x,z){
  translate([x,0,z])sash_window(.89,1.68,[3,3],kind="round",fan=4,
    sides="granite-courses",ring="old-red-brick",ring_width=.139,sill="granite-courses",glass="glass-wall");
}
module door(x,z){
  translate([x,0,z]) {
    material("brick") rotate([90,0,0])linear_extrude(.123)arch("round",1.77,3.012);
    material(R)translate([0,-.116,0])rotate([90,0,0])linear_extrude(.055)arch("round",1.474,2.833);
    stone(-.52,-.193,.024,1.04,.061,2.132,O);
    for(q=[-1,1])stone(q*.61-.099,-.221,.342,.198,.056,1.82,"glass-wall");
    for(i=[-3:3])stone(i*.128,-.258,.03,.012,.018,2.035,R);
    for(i=[.63,1.78,2.12])stone(-.53,-.266,i,1.055,.019,.066,R);
    stone(.31,-.302,1.14,.074,.061,.17,B);
  }
}
// Tall winding house and the two rows of three arched windows.
house([-4.15,-3.052],[4.204,3.052],11.95,14.211,M,"dark-slate",along="x",base=-.68,overhang=.245);
stone(-4.493,-.086,14.121,8.981,.172,.177,"lead");
for(q=[-1,1]) {
  stone(-4.37,q*3.179-.066,11.771,8.863,.133,.178,"dark-timber");
  for(k=[0:15])stone(3.43+(k%2)*.145,q*2.821-.257,k*.741,.799-(k%2)*.145,.514,.735,k%4==0?S:C);
}
// Dressed stones alternate in length at the corners. The face is rougher
// and darker in short patches, particularly below the sill courses.
for(j=[0:19])let(h=.586*j,l=j%2==0?.596:.392){
  stone(-4.178,-3.077,h,l,.442,.581,j%3?C:"granite-courses");
  stone(4.178,2.284,h,.046,.74,.581,j%3?C:"granite-courses");
}
for (row=[0:19])for (i=[0:8])let(
  z=.546*row+.148,
  x=-3.711+.772*i+.281*(row%2),
  side=abs(abs(x)-1.426),
  clear=side>1.031 || z<1.713 || (z>4.26 && z<4.96) || (z>7.586 && z<8.24) || z>10.824
){
  if(clear && ((i*3+row*7)%11)<4)
    stone(x-.229,3.035,z,.466,.034,.238,(i+row)%3==0?"granite-courses":C);
}
for (row=[0:18])for (i=[0:2])let(z=.598*row+.147,x=-2.612+.493*i+.152*(row%2)){
  if ((i+row)%3==1)stone(-4.171,x,z,.042,.413,.239,row%2==0?C:"granite-courses");
}
translate([0,3.066,0])rotate([0,0,180]){
  for(x=[-1.42,1.43])for(z=[2.342,5.571,8.883])light(x,z);
  for(q=[-2.389,2.342])bar([q,-.096,-.25],[q,-.096,11.898],.062,R);
}
translate([-4.161,0,0])rotate([0,0,-90]){
  light(0,7.127);
  light(0,10.506);
  door(0,2.859);
  for(k=[0:15]){
    stone(-.72,-.63-.193*k,2.83-.186*k,1.44,.246,.186,"dark-stone");
  }
  for(q=[-.724,.724])bar([q,-.41,3.768],[q,-3.491,.866],.034,B);
}
// The entrance and stairs sit against the back gable, beside the tapering stack.
translate([-3.87,2.889,0]) {
  material(C)cylinder(h=11.961,r1=1.647,r2=1.149,$fn=32);
  material("dark-red-brick")translate([0,0,11.908])cylinder(h=8.296,r1=1.161,r2=.777,$fn=32);
  material("dark-red-brick")translate([0,0,20.18])cylinder(h=1.578,r1=.788,r2=.72,$fn=32);
  for(z=[20.337,21.57])material("brick")translate([0,0,z])cylinder(h=.171,r=.801,$fn=32);
  material(B)translate([0,0,21.751])cylinder(h=.041,r=.565,$fn=32);
}
// Low boiler house. The long southern roof falls about 2.8 m to the eaves.
translate([-4.153,0,0])rotate([90,0,90]){
  material(M)linear_extrude(8.213)polygon([[-9.468,-.44],[-3.01,-.44],[-3.01,5.165],[-9.468,2.232]]);
  material("dark-slate")translate([0,0,-.076])linear_extrude(8.441)
    polygon([[-9.68,2.138],[-2.989,5.147],[-2.989,5.287],[-9.68,2.278]]);
}
// At the far end a short return forms a second gable beside the stairs.
translate([-6.67,0,0])rotate([90,0,90]){
  material(M)linear_extrude(2.518)
    polygon([[-9.468,-.44],[-1.056,-.44],[-1.056,1.492],[-5.916,3.83],[-9.468,2.232]]);
  material("dark-slate")translate([0,0,-.166])linear_extrude(2.718)
    polygon([[-9.68,2.138],[-5.916,3.83],[-.918,1.426],[-.918,1.566],[-5.916,3.97],[-9.68,2.278]]);
}
bar([-6.854,-9.68,2.2],[-6.854,-5.916,3.937],.076,O);
bar([-6.854,-5.916,3.937],[-6.854,-.918,1.466],.076,O);
stone(-6.697,-9.579,2.084,10.903,.156,.136,"brick");
stone(-6.71,-7.022,-.34,.116,1.272,2.325,R);
stone(-6.762,-7.162,1.979,.153,1.551,.145,S);
stone(4.01,-7.455,-.28,.156,1.403,2.355,R);
for(y=[-5.017,-8.347])stone(4.04,y,1.44,.155,.558,.386,"glass-wall");
// Red timber above the deck. A narrow green beam runs out between rails.
translate([4.164,0,0])rotate([0,0,90]){
  material(R)rotate([90,0,0])linear_extrude(.149)
    polygon([[-2.496,9.083],[2.496,9.083],[2.496,12.284],[0,14.14],[-2.496,12.284]]);
  for(j=[-16:16])let(x=j*.151)stone(x-.072,-.176,9.11,.144,.04,4.92-abs(x)*.745,O);
  stone(-.685,-.213,9.06,1.37,.161,1.565,B);
  for(q=[-1,1])translate([0,-.181,14.175])rotate([0,q*36.54,0])
    stone(q<0?-4.116:0,-.089,-.041,4.116,.17,.138,R);
  door(0,2.837);
}
for (y=[-1.934,1.934])stone(4.126,y-.129,8.754,4.712,.258,.355,B);
for(x=[4.4:.453:8.8])stone(x,-2.337,8.898,.193,4.674,.194,B);
for(x=[4.242:.142:8.814])stone(x,-2.32,9.071,.14,4.64,.097,"timber");
for(y=[-2.24,2.24]){
  translate([4.364,y,9.161])xrail(4.463,4);
  translate([8.822,y<0?-2.24:.56,9.161])rotate([0,0,90])xrail(1.68,2);
}
for(y=[-.682,.682]){
  for(x=[4.399,5.844,7.29,8.739])bar([x,y,9.155],[x,y,9.972],.021,O);
  for(z=[9.535,9.965])bar([4.391,y,z],[8.788,y,z],.024,O);
}
material("green-paint")translate([0,.33,0])rotate([90,0,0])linear_extrude(.66)
  polygon([[4.33,9.105],[9.28,9.31],[9.28,9.98],[4.33,10.64]]);
for(y=[-.335,.335]){
  bar([4.33,y,10.594],[9.28,y,9.934],.049,O);
  bar([4.33,y,9.136],[9.28,y,9.341],.044,O);
}
bar([4.33,0,10.625],[9.28,0,9.966],.079,B);
for(x=[5.255,6.69,9.081])let(z=9.81-.044*(x-5.255)){
  bar([x,-.388,z],[x,.388,z],x>8?.35:.15,B,20);
  bar([x,-.448,z],[x,.448,z],x>8?.138:.059,O,16);
}
bar([8.756,-1.296,3.588],[9.113,-.335,9.549],.119,B,14);
// Winding drums, flywheel and crank. The face towards the road has eight spokes.
// Slots in the masonry below the rims.
module plinth(x,y,w,d) {
  stone(x,y,-.451,w,d,2.305,C);
  stone(x,y,1.789,w,d,.153,"dark-stone");
}
plinth(4.04,-3.038,2.664,5.339);
plinth(6.704,-3.038,4.529,2.495);
plinth(9.944,-.543,1.289,2.844);
plinth(11.233,-3.038,1.477,6.865);
plinth(4.04,3.013,7.193,.814);
plinth(4.04,2.301,1.038,.712);
plinth(9.665,-.543,.279,2.844);
stone(6.704,-.543,-.443,2.961,2.844,1.84,M);
for(j=[0:34])stone(4.11+.248*j,-3.08,1.571,.235,.075,.265,j%3?C:M);
for(y=[-.825,2.123]){
  stone(6.766,y-.171,1.937,2.866,.342,.302,M);
  stone(7.548,y-.16,2.23,1.39,.328,.522,B);
}
module wheel(y,r,w,m) {
  material(m)translate([8.197,y,2.885])rotate([90,0,0])rotate_extrude($fn=64)
    translate([r-.144,-w/2])square([.144,w]);
}
wheel(2.651,2.855,.247,G);
wheel(2.651,2.714,.191,B);
for(j=[0:7])let(th=45*j){
  bar([8.197,2.65,2.885],[8.197+2.691*cos(th),2.65,2.885+2.691*sin(th)],.091,B);
}
bar([8.197,-1.303,2.885],[8.197,2.949,2.885],.203,B,24);
bar([8.197,2.451,2.885],[8.197,2.842,2.885],.398,O,24);
// The two flanged drums share a spindle. Their end plates have openings.
for(y=[-.335,.672,1.72]) {
  wheel(y,1.353,.16,B);
  wheel(y,1.221,.153,B);
  for(th=[0:60:359])let(x=8.197+1.136*cos(th),z=2.885+1.136*sin(th)){
    bar([8.197,y,2.885],[x,y,z],.146,B);
    bar([x,y-.109,z],[x,y+.108,z],.051,B);
  }
  bar([8.197,y-.09,2.885],[8.197,y+.09,2.885],.392,B,24);
}
bar([8.197,-.167,2.885],[8.197,1.665,2.885],1.062,"dark-timber",36);
for(th=[0:15:359])let(x=8.197+1.085*cos(th),z=2.885+1.085*sin(th))
  bar([x,-.31,z],[x,1.72,z],.081,B);
// Counterweight, crankpin and the pair of light rails at the end of the bed.
bar([8.197,-1.095,2.885],[8.756,-1.095,3.588],.176,B);
bar([8.756,-1.43,3.588],[8.756,-.914,3.588],.171,B,20);
material(B)translate([8.197,-1.016,2.885])rotate([90,0,0])linear_extrude(.247)
  polygon([[.615,.531],[.42,.824],[-.918,.319],[-1.126,.137],[-1.159,-.283],[-1.043,-.566],[-.856,-.608]]);
for(y=[-1.771,.126,2.012])bar([11.84,y,1.915],[11.84,y,2.902],.021,B);
for(z=[2.459,2.887])bar([11.84,-1.871,z],[11.84,2.129,z],.018,B);

// Raised lettering on the green face. Stroke widths and spacing are estimates.
module cast(letters,h) {
  for(j=[0:len(letters)-1])let(p=letters[j])if(len(p)>1)
    for(i=[1:len(p)-1])let(a=p[i-1],b=p[i])
      bar([6.983+j*.123+.014*a[0],-.344,h+.014*a[1]],
          [6.983+j*.123+.014*b[0],-.344,h+.014*b[1]],.009,O,6);
}
F0=[[0,0],[0,8],[5,8],[0,8],[0,4],[4,4]];
M0=[[0,0],[0,8],[3,3],[6,8],[6,0]];
I0=[[2,0],[2,8]];
C0=[[5,7],[4,8],[1,8],[0,7],[0,1],[1,0],[4,0],[5,1]];
H0=[[0,8],[0,0],[0,4],[5,4],[5,8],[5,0]];
E0=[[5,8],[0,8],[0,4],[4,4],[0,4],[0,0],[5,0]];
L0=[[0,8],[0,0],[5,0]];
N0=[[0,0],[0,8],[5,0],[5,8]];
G0=concat(C0,[[5,4],[3,4]]);
R0=[[0,0],[0,8],[4,8],[5,7],[5,5],[4,4],[0,4],[2,4],[5,0]];
D0=[[0,0],[0,8],[3,8],[5,6],[5,2],[3,0],[0,0]];
U0=[[0,8],[0,1],[1,0],[4,0],[5,1],[5,8]];
T0=[[0,8],[6,8],[3,8],[3,0]];
cast([F0,[],M0,I0,C0,H0,E0,L0,L0],9.885);
cast([E0,N0,G0,I0,N0,E0,E0,R0],9.701);
cast([R0,E0,D0,R0,U0,T0,H0],9.517);
