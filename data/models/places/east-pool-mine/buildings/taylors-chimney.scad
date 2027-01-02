use <openheritage-1.scad>

// The brickwork starts about 121 m OD. The laser returns reach 135.88 m OD.
module course(z,h,b,t,m) {
  material(m)translate([0,0,z])cylinder(h=h,r1=b,r2=t,$fn=48);
}
course(-2,18.562,2.21,1.643,"granite");
course(16.382,.211,1.708,1.708,"granite-courses");
course(16.562,14.128,1.643,1.14,"dark-red-brick");
course(30.68,.16,1.235,1.235,"dark-brick");
material("dark-red-brick")rotate_extrude($fn=48)translate([.775,30.84])square([.365,.41]);
course(30.84,.022,.78,.78,"black-iron");

// White lettering on the face visible over the engine house gable.
// Individual strokes follow the taper and the curve of the brickwork.
function vertex(p,z) = let(h=p.y+z,r=1.643-.0356*(h-16.562))
  [p.x,-sqrt(r*r-p.x*p.x)-.012,h];
module stroke(a,b,z) {
  for(i=[0:3])let(k=vertex(a+(b-a)*i/4,z),v=vertex(a+(b-a)*(i+1)/4,z)-k)
    material("white-paint")translate(k)rotate([0,acos(v.z/norm(v)),atan2(v.y,v.x)])
      cylinder(r=.059,h=norm(v)+.012,$fn=8);
}
module line(points,z) {
  for(i=[1:len(points)-1])stroke(points[i-1],points[i],z);
}
rotate([0,0,25]) {
  line([[.29,1.04],[-.29,1.04],[-.29,0],[.29,0]],26.358);
  line([[-.29,.52],[.191,.52]],26.358);
  line([[-.29,0],[-.29,1.04],[.145,1.04],[.287,.931],[.287,.635],[.145,.505],[-.29,.505]],24.378);
  line([[-.347,0],[0,1.04],[.347,0]],22.398);
  line([[-.24,.354],[.24,.354]],22.398);
  line([[-.29,1.04],[-.29,0],[.293,0]],20.418);
}
