// Lakes, rivers and the sea: still water that reflects the sky, with haze over it.
import * as THREE from '../lib/three.js';
import { F, moved, toFlat, toGrid, flatIn, gridToLngLat, json } from './frame.js';
import { depthsBelow } from './terrain.js';
import { U, GLSL } from './light.js';

const FAR = 40000; // metres from the place to where the painted sea takes over, which is at the horizon
const FADE = 60; // metres inside the edge over which a river gives way to the one painted beyond it
const VS = `out vec3 vP; in vec2 aAt; out vec2 vAt;
#if defined(CUT)||defined(EDGED)
in vec2 aIn; out vec2 vIn;
#endif
void main(){
#if defined(CUT)||defined(EDGED)
  vIn=aIn;
#endif
  vP=position; vAt=aAt; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`;
const FS = `precision highp float; uniform vec3 uDeep; uniform float uWater; in vec3 vP; in vec2 vAt; out vec4 o; ${GLSL}
#if defined(CUT)||defined(EDGED)
in vec2 vIn;
#endif
#ifdef CUT
uniform vec4 uCut[CUT];
#endif
#ifdef EDGED
uniform vec4 uEdge;
#endif
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
#ifdef SEA
uniform sampler2D uDepth;
float w(vec2 p){ return n(p*vec2(.55,.8))*.5+n(p*vec2(1.7,1.3)+7.)*.3+n(p*.06)*1.2+n(p*mat2(.8,.6,-.6,.8)*vec2(.045,.16))*2.6; }
#else
float w(vec2 p){ return n(p*vec2(.55,.8))*.5+n(p*vec2(1.7,1.3)+7.)*.3+n(p*.06)*1.2; }
#endif
void main(){
#ifdef CUT
  for(int i=0;i<CUT;i++) if(all(greaterThan(vIn,uCut[i].xy))&&all(lessThan(vIn,uCut[i].zw))) discard;
#endif
  vec3 v=normalize(uEye-vP); float d=distance(uEye,vP), k=.16/(1.+d*.0035)*(1.-.8*smoothstep(400.,1800.,d)); vec2 e=vec2(.25,0.); float a=w(vP.xy); vec3 N=normalize(vec3((a-w(vP.xy+e))*k/.25*1.2,(a-w(vP.xy+e.yx))*k/.25*1.2,1.));
  float f=.03+.97*pow(1.-max(dot(N,v),0.),5.); vec3 r=reflect(-v,N); vec3 sky=mix(vec3(.74,.82,.87),vec3(.38,.55,.72),clamp(r.z*1.3,0.,1.)); 
  // From far off each ripple is smaller than a pixel, so the sun is a soft sheen. A sharp one was a white disc, or a lake like snow.
  float far=smoothstep(250.,1100.,d), up=max(dot(r,uSun),0.), s=pow(up,mix(240.,60.,far))*mix(1.6,.22,far)+pow(up,24.)*.10;
#ifdef SEA
  float past=max(abs(vAt.x-.5),abs(vAt.y-.5))-.5; // beyond the place nobody measured, and the edge would be drawn out as stripes
  vec2 ground=texture(uDepth,vAt).rg; if(past<0. && ground.g>.5) discard; // low land behind a bank
  float deep=mix(ground.r,1.,smoothstep(-.012,0.,past))*DEEPEST, near=1.-smoothstep(250.,1500.,d);
  vec3 c=mix(vec3(.13,.27,.27),vec3(.05,.14,.185),smoothstep(0.,DEEPEST,deep))+.02*n(vP.xy*.013); c=mix(c,sky,clamp(f,0.,.85))+vec3(1.,.95,.85)*s;
  float fine=smoothstep(260.,60.,d), foam=smoothstep(mix(.7,.45,near),.0,deep+.75*(n(vP.xy*.35)-.35)+.35*fine*(n(vP.xy*1.9)-.5)); foam*=mix(.75,.45+.55*n(vP.xy*5.3),fine)*mix(.3,1.,near);
  c=mix(c,vec3(.86,.90,.90),foam*.7);
  float there=mix(.55,.97,smoothstep(.0,1.4,deep)); there=max(there,foam)*(1.-smoothstep(FAR*.5,FAR,length(vP.xy)))*(1.-smoothstep(5000.,11000.,uEye.z))*uWater;
  o=vec4(haze(c,vP),there); }
#else
  vec3 deep=uDeep+.02*n(vP.xy*.03); vec3 c=mix(deep,sky,clamp(f,0.,.92))+vec3(1.,.95,.85)*s; o=vec4(haze(c,vP),.93*uWater);
#ifdef EDGED
  vec2 in2=min(vIn-uEdge.xy,uEdge.zw-vIn); o.a*=smoothstep(0.,${FADE}.,min(in2.x,in2.y));
#endif
#ifdef RUNOUT
  o.a*=smoothstep(0.,1.,vAt.x);
#endif
}
#endif`;

function sheet(geometry, defines, uniforms) {
  const mesh = new THREE.Mesh(
    geometry,
    new THREE.ShaderMaterial({
      glslVersion: THREE.GLSL3,
      transparent: true,
      depthWrite: false,
      side: THREE.DoubleSide,
      defines,
      uniforms: { ...U, ...uniforms },
      vertexShader: VS,
      fragmentShader: FS,
    }),
  );
  mesh.frustumCulled = false;
  mesh.renderOrder = 4;
  return mesh;
}

const deepOf = (colour) => (colour ? [1, 3, 5].map((k) => parseInt(colour.slice(k, k + 2), 16) / 255) : [0.085, 0.135, 0.125]);
// The same water on the flat map, as it looks from the usual slant: with a little of the sky in it, and its ripples
const SKY = [0.5, 0.64, 0.77];
const painted = (colour) => `rgb(${deepOf(colour).map((v, k) => Math.round(255 * ((v + 0.01) * 0.95 + SKY[k] * 0.05 + 0.011)))})`;
// The rivers and lakes beyond the place, for the map to paint on the ground. Older landscapes have none.
function beyond(shapes, colour) {
  const data = {
    type: 'FeatureCollection',
    features: shapes.map((rings) => ({
      type: 'Feature',
      properties: {},
      geometry: {
        type: 'Polygon',
        coordinates: rings.map((ring) => {
          const line = [];
          for (let k = 0; k < ring.length; k += 2) line.push(gridToLngLat(ring[k], ring[k + 1]));
          return [...line, line[0]];
        }),
      },
    })),
  };
  return { data, colour: painted(colour) };
}

// Older landscapes have one `level` for all their water, and newer ones have the height of every point in `z`.
// `colour` is what a muddy or peaty river looks like where it doesn't reflect the sky.
// A place close by has a `frame` of its own, and `around` are the extents of places whose own water shows instead of its.
// `edge` is the extent of the place, if its rivers go on past it.
function lake({ v, z, i, level, colour, reflection }, frame, around, edge) {
  const g = new THREE.BufferGeometry(),
    p = new Float32Array((v.length / 2) * 3),
    into = frame && moved(frame),
    flat = frame ? (x, y) => into(...flatIn(frame, x, y)) : toFlat;
  for (let k = 0; k < v.length / 2; k++) p.set([...flat(v[k * 2], v[k * 2 + 1]), z ? z[k] : level], k * 3);
  g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  g.setIndex(i);
  const deep = deepOf(colour);
  // For a river that continues in the tiles, fade the sheet into the painted water at its ends.
  if (reflection) g.setAttribute('aAt', new THREE.Float32BufferAttribute(reflection, 1));
  if (frame || edge) g.setAttribute('aIn', new THREE.Float32BufferAttribute(v, 2));
  const cut = around?.map(([w, s, e, n]) => new THREE.Vector4(w - frame.origin[0], s - frame.origin[1], e - frame.origin[0], n - frame.origin[1]));
  return sheet(
    g,
    { ...(reflection && { RUNOUT: 1 }), ...(cut && { CUT: cut.length }), ...(edge && { EDGED: 1 }) },
    { uDeep: { value: deep }, ...(cut && { uCut: { value: cut } }), ...(edge && { uEdge: { value: new THREE.Vector4(...edge) } }) },
  );
}

// One flat sheet, which shows wherever the ground is lower. How deep it is there decides its colour and where it breaks.
function sea(level, dry) {
  const { data, width, height, at, deepest } = depthsBelow(level, dry),
    depths = new THREE.DataTexture(data, width, height, THREE.RGFormat);
  depths.minFilter = depths.magFilter = THREE.LinearFilter;
  depths.unpackAlignment = 1;
  depths.needsUpdate = true;
  const g = new THREE.PlaneGeometry(FAR * 2, FAR * 2, 48, 48),
    p = g.attributes.position,
    where = new Float32Array(p.count * 2);
  for (let k = 0; k < p.count; k++) {
    where.set(at(...toGrid(p.getX(k), p.getY(k))), k * 2);
    p.setZ(k, level);
  }
  g.setAttribute('aAt', new THREE.BufferAttribute(where, 2));
  return sheet(g, { SEA: 1, FAR: `${FAR}.`, DEEPEST: deepest.toFixed(1) }, { uDepth: { value: depths }, uDeep: { value: [0, 0, 0] } });
}

// The lakes and rivers of a place close by, if it has any. Its sea isn't drawn: no place by the sea has another one so close yet.
export async function waterOf(url, frame, around) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url} ${r.status}`);
  const water = await r.json();
  return water.i.length ? lake(water, frame, around) : null;
}
export async function loadWater(extent) {
  const water = await json('landscape/water.json'),
    group = new THREE.Group(),
    edge = water.beyond?.length && extent.map((v, i) => v - F.origin[i % 2]);
  if (water.i.length) group.add(lake(water, null, null, edge));
  if (edge) group.userData.beyond = beyond(water.beyond, water.colour);
  if (water.sea !== undefined) group.add(sea(water.sea, water.dry));
  return group;
}
