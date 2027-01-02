use <openheritage-1.scad>

// The beam end faces out over the shaft. Survey levels start at 104.37 m OD.
W="granite-rubble";
C="granite-courses";
S="pale-granite";
O="red-paint";
G="black-iron";
module block(x,y,z,a,b,h,m=W) {
  material(m) translate([x,y,z]) cube([a,b,h]);
}
module bar(a,b,r,m=G) {
  v=b-a;
  material(m) translate(a) rotate([0,acos(v.z/norm(v)),atan2(v.y,v.x)])
    cylinder(r=r,h=norm(v),$fn=10);
}
module crosses(length,n) {
  h=1.008;
  gap=length/n;
  for(j=[0:n]) bar([j*gap,0,0],[j*gap,0,h],.043,O);
  bar([0,0,h],[length,0,h],.041,O);
  for(j=[0:n-1]){
    bar([j*gap,0,.03],[(j+1)*gap,0,h],.027,O);
    bar([(j+1)*gap,0,.03],[j*gap,0,h],.027,O);
  }
}
module archlight(x,z) {
  translate([x,0,z]) sash_window(1.152,2.14,[3,3],kind="round",fan=4,
    sides="brick",ring="brick",ring_width=.19,sill="dark-stone",glass="glass-wall");
}
module panel(x,z,w,h,m) {
  material(m) translate([x,-.06,z]) rotate([90,0,0]) linear_extrude(.123) arch("round",w,h);
}
house([-4.92,-6.27],[4.92,6.27],16.503,19.718,W,"dark-slate",along="y",overhang=.212,base=-.76);
block(-.091,-6.53,19.686,.182,13.06,.185,"lead");
// Long side in the yard. A brick arch frames each light and the red door.
translate([-4.927,0,0]) rotate([0,0,-90]) {
  archlight(-3.23,4.14);
  archlight(3.21,4.14);
  archlight(.15,8.17);
  archlight(.15,12.58);
  panel(3.21,-.19,1.803,3.015,"brick");
  translate([0,-.12,0]) panel(3.21,-.21,1.394,2.806,O);
  block(2.551,-.324,1.843,1.312,.102,.127,"dark-red-paint");
  for(k=[-4:4])block(3.2+.147*k,-.316,-.066,.018,.039,1.839,"dark-red-paint");
  block(3.59,-.372,1.1,.125,.095,.196,G);
  for (q=[4.48,5.08])bar([q,-.167,-.43],[q,-.167,16.58],.068,"dark-red-paint");
}
for(side=[-1,1]) {
  block(side*4.92-.128,-6.493,16.395,.256,13.002,.214,"dark-timber");
  for(j=[0:19])block(side*4.443-(j%2==0?.493:.411),-6.339,.82*j,
    j%2==0?.982:.829,.505,.814,j%3==0?S:C);
}
// The upper gable is boarded. Two doors lead onto the iron balcony.
material(O)translate([0,-6.264,0])rotate([90,0,0])linear_extrude(.133)
  polygon([[-3.985,11.67],[3.985,11.67],[3.985,16.58],[0,19.534],[-3.985,16.58]]);
for(j=[0:45])let(z=11.735+j*.169,w=min(3.992,(19.53-z)*1.341))
  block(-w,-6.414,z,w*2,.021,.022,"dark-red-paint");
for(x=[-2.31,2.31]){
 block(x-.489,-6.433,11.707,.978,.043,1.868,"dark-timber");
 block(x-.423,-6.456,11.71,.846,.028,1.747,O);
 for(i=[-2:2])block(x+.144*i-.008,-6.461,11.735,.016,.009,1.709,"dark-red-paint");
 block(x+.284,-6.489,12.473,.097,.052,.041,G);
}
block(-.519,-6.444,14.911,1.038,.071,.746,"dark-timber");
for(k=[-3:3])block(.144*k-.029,-6.486,14.94,.061,.084,.701,S);
for(side=[-1,1])translate([0,-6.451,19.756])rotate([0,side*33.07,0])
  block(side<0?-6.082:0,-.085,-.067,6.082,.159,.124,"dark-red-paint");
// Iron uprights, joists, red cross bracing and the exposed outer end of the beam.
for(x=[-3.54,3.54]) {
 for(y=[-6.66,-9.327]){
  bar([x,y,-.55],[x,y,11.628],.163);
  material(G) translate([x,y,10.94]) cylinder(h=.43,r1=.182,r2=.315,$fn=12);
  for(z=[.35,3.26,8.26,10.95])material(G)translate([x,y,z]) cylinder(h=.11,r=.208,$fn=12);
 }
 block(x-.172,-10.07,11.328,.344,3.943,.317,G);
}
for(i=[0:6])block(-3.705,-6.42-i*.578,11.484,7.41,.148,.22,G);
for(i=[0:34])block(-3.72,-6.422-i*.104,11.703,7.44,.102,.111,"timber");
for(x=[-3.663,3.663])translate([x,-9.977,11.812])rotate([0,0,90])crosses(3.581,3);
for(x=[-3.66,.746])translate([x,-9.957,11.812])crosses(2.91,2);
block(-.949,-6.471,11.85,1.898,.111,1.906,"dark-red-paint");
block(-.81,-6.585,11.861,1.62,.166,1.772,G);
// Rails keep visitors clear of the moving beam. The tapered wood and iron
// end and round bosses can be seen between the braces in the balcony photo.
for (side=[-1,1]){
  translate([side*.742,-9.957,11.812])rotate([0,0,90])crosses(3.43,4);
  for(y=[-7.86,-8.417,-9.22]){
    bar([side*.38,y,12.12],[side*.48,y,12.12],.248);
    bar([side*.46,y,12.12],[side*.53,y,12.12],.178);
    bar([side*.49,y,12.12],[side*.573,y,12.12],.114);
  }
}
block(-.436,-10.331,11.652,.872,3.88,.951,"blue-grey-paint");
material("army-green-paint")translate([-.415,0,0])rotate([90,0,90])linear_extrude(.83)
  polygon([[-10.33,12.53],[-10.33,12.661],[-6.469,13.539],[-6.469,12.53]]);
for(q=[-.39,.39])bar([q,-10.30,12.623],[q,-6.469,13.5],.056,G);
bar([-.716,-10.046,11.993],[.716,-10.046,11.993],.393,"army-green-paint");
bar([-.771,-10.046,11.993],[.771,-10.046,11.993],.264);
block(-.919,-6.687,13.579,1.838,.319,.117,O);
bar([0,-10.04,-.18],[0,-10.04,12.041],.251);
for(side=[-1,1]){
  bar([side*.512,-10.046,12.112],[side*.391,-10.046,10.994],.142);
  bar([side*.365,-10.046,12.113],[side*.578,-10.046,12.113],.472,G);
}
bar([-.482,-10.046,10.993],[.482,-10.046,10.993],.177);
for(i=[0:3])block(-.389,-10.416,2.68+i*2.087,.778,.743,.124,G);

// Red side housing on the opposite wall. Both flights record the slope
// of the lean-to from about 120.16 m to 119.06 m OD over 2.2 m.
translate([0,5.687,0])rotate([90,0,0]){
  material("dark-red-paint")linear_extrude(5.44)
    polygon([[4.865,-.55],[7.019,-.55],[7.019,14.655],[4.865,15.731]]);
  material("dark-slate")translate([0,0,-.116])linear_extrude(5.702)
    polygon([[4.86,15.71],[7.18,14.55],[7.18,14.682],[4.86,15.842]]);
}
for (k=[0:29])block(6.991,.24+.184*k,-.486,.051,.172,15.134,k%3==1?"dark-red-paint":O);
for (k=[0:11])block(4.942+.174*k,.212,-.486,.168,.042,16.104-.087*k,O);
block(7.041,.213,14.428,.084,5.501,.143,"dark-red-paint");

// Narrow laps on the red housing. The blind wall has dressed stone at the corner.
for(j=[1:79])block(7.033,.268,.181*j,.018,5.379,.018,"dark-red-paint");
for(j=[0:19])block(4.424,-6.267,.82*j,j%2==0?.553:.517,j%2==0?.953:.719,.811,j%3==0?S:C);
bar([5.03,-.163,-.43],[5.03,-.163,16.58],.061,"dark-red-paint");
