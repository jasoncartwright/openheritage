// What the weather does to stone and brick: soot and rain down the walls, damp and green at their feet, and moss and lichen on
// their tops. It is worked out from where each point is, so it never repeats, and no place has to be made again to have it.
import * as THREE from '../lib/three.js';
import { F } from './flat.js';
import { groundPicture } from './terrain.js';

// How much of each a pattern in paint.js gets, from 0 to 1: [soot and rain, damp and moss, lichen]. One that isn't here stays clean.
const OLD = [1, 1, 1], // looks new in paint.js, and is mostly old walls
  WORN = [0.6, 0.9, 0.8], // painted with some of it already
  DARK = [0.35, 0.9, 0.7], // painted nearly as dark as it gets
  NEAT = [0.6, 0.5, 0.4], // dressed stone, which is smooth
  KEPT = [0.45, 0.15, 0.15], // the same on grand buildings, which are cleaned
  BRICK = [0.6, 0.7, 0.35];
const AGES = [
  [OLD, 'stone limerubble goldenrubble ragstone buffrag roundrubble steetley granitecourses vermic flint greyflint chalkflint'],
  [WORN, 'brownsandstone buffsandstone brownrubble warmrubble warmcourses pinkrubble oldrubble mixedrubble mixedstone patchedstone septaria'],
  [WORN, 'tawnystone worngreystone stainedrubble basaltrubble basaltblocks whinstone granite graniterubble warmgranite oldstone'],
  [WORN, 'greysandstone redstone wornred pinkstone goldenstone lichenedcoping'],
  [DARK, 'darkrubble darkstone darkenedstone darkred dampstone sootyrubble sootystone blackstone lichenedstone stainedgrey'],
  [NEAT, 'ashlar pinkashlar caenstone grinshill palegoldenstone smoothbuff'],
  [KEPT, 'portland fineashlar'],
  [BRICK, 'brick oldbrick wornbrick darkbrick brownbrick tudorbrick oldredbrick orangebrick darkredbrick darkbrownbrick'],
  [BRICK, 'fadedbrick gardenbrick yellowbrick limewashed oldwash'],
];
export const AGED = AGES.flatMap(([, names]) => names.split(' '));
const HOW = new Map(AGES.flatMap(([age, names]) => names.split(' ').map((name) => [name, age])));

// For the vertex shader: the three figures of a material, and how far a point is above the ground, in metres.
export const AGE = (mats) => `
uniform highp usampler2D uGround; uniform vec3 uGroundAt; uniform float uFx[5],uFy[5]; flat out vec3 vAge; out float vUp;
const vec3 AGE[${mats.length}]=vec3[${mats.length}](${mats.map((m) => `vec3(${(HOW.get(m) || [0, 0, 0]).map((v) => v.toFixed(2)).join()})`).join()});
float groundUnder(vec2 p){
  vec4 q=vec4(p,p.x*p.x,p.x*p.y); float s=p.y*p.y;
  vec2 g=vec2(dot(vec4(uFx[0],uFx[1],uFx[2],uFx[3]),q)+uFx[4]*s,dot(vec4(uFy[0],uFy[1],uFy[2],uFy[3]),q)+uFy[4]*s);
  ivec2 top=textureSize(uGround,0)-1; vec2 at=clamp(vec2(g.x-uGroundAt.x,uGroundAt.y-g.y)/uGroundAt.z-.5,vec2(0.),vec2(top)); ivec2 i=ivec2(at); vec2 f=fract(at);
  #define H(x,y) float(texelFetch(uGround,min(i+ivec2(x,y),top),0).r)
  return mix(mix(H(0,0),H(1,0),f.x),mix(H(0,1),H(1,1),f.x),f.y)/10.-50.;
}
void age(int m, vec3 p){ vAge=m<${mats.length}?AGE[m]:vec3(0.); vUp=vAge.y>0.?p.z-groundUnder(p.xy):9.; }`;

export function ageUniforms(most) {
  const { data, width, height, at } = groundPicture(most),
    ground = new THREE.DataTexture(data, width, height, THREE.RedIntegerFormat, THREE.UnsignedShortType);
  ground.internalFormat = 'R16UI';
  ground.unpackAlignment = 2;
  ground.needsUpdate = true;
  return { uGround: { value: ground }, uGroundAt: { value: new THREE.Vector3(...at) }, uFx: { value: F.bx }, uFy: { value: F.by } };
}

// For the fragment shader: the colour `c` of a wall that faces `n` at `p`, as the weather has left it. `l` is how light the pattern
// is there, because moss begins in the joints. Small marks fade out before they are smaller than a pixel.
export const WEATHER = `
flat in vec3 vAge; in float vUp;
float w3(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float wn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); vec2 e=vec2(0.,1.);
  return mix(mix(mix(w3(i),w3(i+e.yxx),f.x),mix(w3(i+e.xyx),w3(i+e.yyx),f.x),f.y),mix(mix(w3(i+e.xxy),w3(i+e.yxy),f.x),mix(w3(i+e.xyy),w3(i+e.yyy),f.x),f.y),f.z); }
// Turned between one size of mark and the next, or their edges would all run along the same lines
const mat3 TURN=mat3(.48,-.60,.64,.36,.80,.48,-.80,0.,.60);
vec3 weather(vec3 c, vec3 n, vec3 p, float l, float dist){
  float near=smoothstep(110.,30.,dist), mid=smoothstep(380.,120.,dist), wall=1.-smoothstep(.35,.75,abs(n.z)), top=smoothstep(.3,.75,n.z);
  vec3 q=TURN*p, r=TURN*q; float big=wn(q*.27), some=wn(r*.85+17.), small=mid>0.?mix(.5,wn(q*2.9+5.),mid):.5, fine=near>0.?mix(.5,wn(r*9.+3.),near):.5, grain=near>0.?mix(.5,wn(q*27.),near):.5;
  float marks=some*.34+small*.28+fine*.22+grain*.16; // about a half, with an edge that is rough at every size
  // No part of an old wall is quite the colour of the next. Grime is grey, and thickest low down, where splashes reach
  float low=1.-smoothstep(.6,3.2,vUp), dirt=smoothstep(.36,.66,marks*.7+big*.3+low*.12+(.5-l)*.10);
  c*=1.+vAge.x*((big-.5)*.24+(marks-.5)*.5);
  float grey=dot(c,vec3(.33)); c=mix(c,vec3(grey)*vec3(.66,.63,.57),min(.85,dirt*(.5+.2*low)+.38*low)*vAge.x);
  // Rain runs straight down, in thin streaks that break up
  if(wall*mid>0.){ float run=wn(vec3(p.xy*5.5,p.z*.30))*.55+wn(vec3(p.xy*15.,p.z*.7)+9.)*.45; c*=1.-.19*smoothstep(.48,.80,run+(marks-.5)*.5)*smoothstep(.42,.62,big*.5+some*.5)*smoothstep(1.4,3.5,vUp)*wall*mid*vAge.x; }
  // Damp comes up from the ground, and moss with it, more on the side away from the sun
  float shady=.5-.5*dot(n.xy,normalize(uSun.xy))*wall, damp=smoothstep(.95,.0,vUp+(marks-.5)*1.7)*wall;
  c*=mix(vec3(1.),vec3(.62,.62,.55),damp*vAge.y*.75);
  float raised=smoothstep(.35,.7,vUp), moss=max(damp*(.60+.35*shady),top*raised*(.60+.2*shady))*vAge.y; // nothing grows where people walk
  float grow=moss*smoothstep(.47,.58,marks+(.5-l)*.25+moss*.17-.03);
  c=mix(c,mix(vec3(.15,.18,.07),vec3(.34,.36,.15),fine*.6+grain*.4),grow*.85);
  // Lichen: small pale crusts, and here and there an ochre one
  if(near*vAge.z>0.){ float crust=wn(r*6.+31.)*.45+wn(q*17.+11.)*.35+grain*.2, kind=wn(q*2.1+31.);
    c=mix(c,kind>.74?vec3(.58,.47,.20):vec3(.66,.67,.59),smoothstep(.57,.66,crust)*near*vAge.z*(.40+.35*top*raised)*smoothstep(.35,.65,some)*(.6+.4*grain)*(1.-grow)); }
  return c;
}`;
