// Buildings, walls, bridge, benches: one mesh, every face knows which feature it belongs to.
import * as THREE from '../lib/three.js';
import { F, json, file } from './frame.js';
import { numbered } from './numbers.js';
import { surfaces, stacked, repeats } from './paint.js';
import { holds } from './mesh.js';
import { clocksOf } from './clocks.js';
import { movementsOf } from './movements.js';
import { elevFlat } from './terrain.js';
import { U, GLSL } from './light.js';
import { AGE, WEATHER, ageUniforms } from './weather.js';
export let built;
// How much sun gets to a place that needs `vS`, its place in the shadow picture.
export const SHADE = `
uniform highp sampler2DShadow uSh; uniform float uShOn; in vec3 vS;
float shade(){ if(uShOn<.5) return 1.; vec3 q=vS; vec2 e=abs(q.xy-.5); float k=smoothstep(.5,.44,max(e.x,e.y)); if(k<=0.) return 1.; float s=0.,t=1./float(textureSize(uSh,0).x); for(int i=0;i<4;i++){ vec2 d=vec2(float(i&1)-.5,float(i>>1)-.5)*1.3*t; s+=texture(uSh,vec3(q.xy+d,q.z-.0006)); } return mix(1.,s*.25,k); }`;
// Patterns that don't repeat go by where a point is. In a part that `moves` they go by where it was at rest, or they would slide over it.
const VS = (mats, { far, moves } = {}) => `${AGE(mats)}
${moves ? 'uniform mat4 uRest; out vec3 vR;' : ''}
in vec2 aUv; out vec3 vP; out vec2 vUv; flat out float vMat; out vec3 vN; in vec4 aN; out vec3 vS; // aN has which way it faces and its material
uniform float uLift; uniform mat4 uShM;
void main(){ vP=position; vUv=aUv; vMat=aN.w; ${moves ? 'vR=(uRest*vec4(position,1.)).xyz;' : ''} age(int(aN.w),${moves ? 'vR' : 'position'}); ${far ? 'vUp=9.;' : ''} vN=aN.xyz/32767.; vS=(uShM*vec4(position+vN*.09,1.)).xyz*.5+.5; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); gl_Position.z-=uLift*gl_Position.w; }`;
// `vR` is where a point was at rest. Words in capitals such as GLASS are materials, listed in numbers.js.
const FS = `precision highp float; precision highp sampler2DArray;
${GLSL}
${SHADE}
${WEATHER}
uniform sampler2DArray uMap; uniform float uHot,uInside,uS0,uS1,uMix; in vec3 vP,vR; in vec2 vUv; flat in float vMat; in vec3 vN; out vec4 o;
float roads(float s){ return s<.5?1.02:s<1.5?1.:s<2.5?.95:.72; } // how light they are in each season
float h1(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n1(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y); }
void main(){
  vec4 t=texture(uMap,vec3(vUv,vMat)); if(t.a<.4) discard;
  vec3 n=normalize(vN); if(!gl_FrontFacing) n=-n; vec3 v=normalize(uEye-vP); float dist=distance(uEye,vP), isG=step(abs(vMat-GLASS),.5), l=dot(t.rgb,vec3(.333));
  bool pane=(abs(vMat-SASH)<.5||abs(vMat-CASEMENT)<.5||abs(vMat-WIDE)<.5||abs(vMat-LEADED)<.5||abs(vMat-TRACERY)<.5)&&l<.40;
  if(dist<90.&&isG<.5&&!pane&&abs(vMat-LONG)>.5&&abs(vMat-DRY)>.5){                                 // joints and courses catch the light
    vec3 dx=dFdx(vP),dy=dFdy(vP); float hx=dFdx(l),hy=dFdy(l); vec3 r1=cross(dy,n),r2=cross(n,dx); float det=dot(dx,r1); vec3 g=sign(det)*(hx*r1+hy*r2); float k=.030*smoothstep(.05,.012,(length(dx)+length(dy))*.5); vec3 m=abs(det)*n-g*k; if(dot(m,m)>1e-12) n=normalize(mix(n,normalize(m),.8));
  }
  float d=max(dot(n,uSun),0.); float s=.5+.5*n.z, sh=shade();
  bool tuft=abs(vMat-LONG)<.5||abs(vMat-DRY)<.5; if(tuft) sh=.35+.65*sh;
  vec3 c=pow(t.rgb,vec3(1.05)); if(tuft) c*=mix(.5,1.12,smoothstep(0.,.7,vUv.y));   // dark down among the stems
  if(!pane&&isG<.5){ float w=n1(vec2(vR.x+vR.y,vR.z)*.55)*.6+n1(vec2(vR.x-vR.y,vR.z*.35)*2.3)*.4; c*=.88+.22*mix(w,n1(vR.xy*.55)*.6+n1(vR.xy*2.3)*.4,step(.8,n.z)); }   // weathering, without streaks on what is flat
  if(vAge.x>0.&&uInside<.5) c=weather(c,normalize(vN),vR,l,dist);
  if(abs(vMat-GRASS)<.5){ float w=n1(vR.xy*.09)*.5+n1(vR.xy*.4+7.)*.3+n1(vR.xy*1.9+3.)*.2; c*=mix(vec3(.80,.92,.70),vec3(1.12,1.04,.88),w); }   // no lawn is one green
  vec3 L=uSunCol*d*.86*sh+uSky*(.42+.38*s)+uSunCol*.24*l*l*(1.-abs(n.z)); c*=L; float a=1.;
  if((abs(vMat-TARMAC)<.5||abs(vMat-WORNTAR)<.5)&&n.z>.8&&uInside<.5){                         // a bridge is as light as the roads that are painted on the ground
    float w=n1(vR.xy*.13)*.5+n1(vR.xy*.45+3.)*.3+n1(vR.xy*1.7)*.2, usual=dot(textureLod(uMap,vec3(.5,.5,vMat),12.).rgb,vec3(.333));
    c=vec3(.457,.462,.466)*(.86+.28*w)*mix(1.,l/max(.05,usual),.6)*mix(.54,1.,sh)*mix(roads(uS0),roads(uS1),uMix); }
  if(abs(vMat-METAL)<.5){                                                                     // a mirror of the sky, a little dull, with a line of trees low down
    vec3 r=reflect(-v,normalize(normalize(vN)*(gl_FrontFacing?1.:-1.)+vec3(n1(vP.xy*23.)-.5,n1(vP.yx*23.+9.)-.5,0.)*.03)); float way=atan(r.y,r.x);
    float trees=.07+.13*n1(vec2(way*3.,1.))+.05*n1(vec2(way*11.,5.)); vec3 sky=mix(vec3(.72,.81,.88),vec3(.20,.40,.72),smoothstep(.02,.85,r.z));
    sky=mix(mix(vec3(.17,.23,.13),vec3(.33,.38,.24),n1(vec2(way*9.,r.z*14.))),sky,smoothstep(trees-.05,trees+.05,r.z)); c=mix(c,sky*(.72+.28*uSunCol),.82)+pow(max(dot(r,uSun),0.),120.)*.8*sh; }
  float snow=isG>.5||pane||abs(vMat-WATER)<.5||abs(vMat-POND)<.5?0.:tuft?uSnow*(.6+.2*uDeepSnow)*smoothstep(.1,.8,vUv.y):abs(vMat-GRASS)<.5?uSnow*.9:snowOn(normalize(mix(vN*(gl_FrontFacing?1.:-1.),n,.35)+vec3(0.,0.,(l-.45)*.25)),vP);
  if(snow>0.){ float w=snowDrift(vP.xy*.7+vP.z)*.6+snowDrift(vP.xy*3.1-vP.z)*.4; c=mix(c,snowLit(n,sh)*(.93+.08*w)*mix(1.,.86+.3*l,.7-.4*uDeepSnow),snow); }   // the tiles show faintly through it
  if(uInside>.5) c=pow(t.rgb,vec3(1.05))*vec3(1.02,1.,.97)*(.98+.16*n.z+.16*dot(n.xy,vec2(.8,.6)));   // lamps, not the sun
  if(pane){ vec3 r=reflect(-v,n); float f=.10+.75*pow(1.-max(dot(n,v),0.),4.); vec3 sky=mix(vec3(.42,.47,.42),vec3(.70,.80,.90),smoothstep(-.05,.35,r.z)); c=mix(c*.8,sky,f)+pow(max(dot(r,uSun),0.),90.)*.7*sh; }
  if(isG>.5){ float f=pow(1.-abs(dot(n,v)),3.); vec3 r=reflect(-v,n); float sp=pow(max(dot(r,uSun),0.),60.); float bar=smoothstep(.775,.9,l); c=mix(mix(vec3(.60,.70,.74),vec3(.86,.92,.95),f)*(.55+.5*d),c*1.1,bar)+sp*.8; a=mix(.46+.45*f,1.,bar); }
  if(uHot>.5) c=mix(c,vec3(.93,1.,.40),.30);
  o=vec4(haze(c,vP),a);
}`;
// What stands still is where it was
const STILL = FS.replace('in vec3 vP,vR;', 'in vec3 vP;').replaceAll('vR', 'vP');
// A scan by somebody else. Its photograph has the light of the day it was taken in it already, so none is added.
const SCAN = `precision highp float;
${GLSL}
uniform sampler2D uPhoto; uniform float uHot; in vec3 vP; in vec2 vUv; out vec4 o;
void main(){ vec3 c=texture(uPhoto,vUv).rgb; vec3 n=normalize(cross(dFdx(vP),dFdy(vP))); if(dot(n,uEye-vP)<0.) n=-n; c=mix(c,snowLit(n,1.),snowOn(n,vP)); if(uHot>.5) c=mix(c,vec3(.93,1.,.40),.30); o=vec4(haze(c,vP),1.); }`;
async function photograph(name) {
  const r = await fetch(file(name));
  if (!r.ok) throw new Error(`${name} ${r.status}`);
  // Turned over here, because a picture that is ready to draw can't be turned over later
  const t = new THREE.Texture(await createImageBitmap(await r.blob(), { imageOrientation: 'flipY' }));
  t.flipY = false;
  t.generateMipmaps = true;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.anisotropy = 8;
  t.needsUpdate = true;
  return t;
}
export const SHADOW = { uSh: { value: null }, uShM: { value: new THREE.Matrix4() }, uShOn: { value: 0 } };
// What the sun sees of some shapes, as a picture of how far away they are. `R` is how far it reaches from its middle, in metres.
function sunPicture(geometries, R, size) {
  const rt = new THREE.WebGLRenderTarget(size, size, { depthBuffer: true, stencilBuffer: false });
  rt.depthTexture = new THREE.DepthTexture(size, size, THREE.UnsignedIntType);
  rt.depthTexture.compareFunction = THREE.LessEqualCompare;
  rt.depthTexture.minFilter = rt.depthTexture.magFilter = THREE.LinearFilter;
  const cam = new THREE.OrthographicCamera(-R, R, R, -R, 1, 700),
    sc = new THREE.Scene(),
    mat = new THREE.ShaderMaterial({
      glslVersion: THREE.GLSL3,
      side: THREE.DoubleSide,
      vertexShader: 'void main(){ gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: 'precision highp float; out vec4 o; void main(){ o=vec4(1.); }',
    }),
    meshes = geometries.map((geometry) => {
      const m = new THREE.Mesh(geometry, mat);
      m.frustumCulled = false;
      sc.add(m);
      return m;
    });
  return {
    meshes,
    drop() {
      rt.depthTexture.dispose();
      rt.dispose();
      mat.dispose();
    },
    // Draws it round a point, and puts the picture and where it is into these uniforms.
    draw(renderer, at, picture, matrix) {
      const s = U.uSun.value;
      cam.up.set(0, 0, 1);
      cam.position.set(at[0] + s.x * 350, at[1] + s.y * 350, at[2] + s.z * 350);
      cam.lookAt(at[0], at[1], at[2]);
      cam.updateMatrixWorld(true);
      cam.updateProjectionMatrix();
      const old = renderer.getRenderTarget(),
        gl = renderer.getContext(),
        dr = gl.getParameter(gl.DEPTH_RANGE);
      gl.depthRange(0, 1);
      gl.clearDepth(1);
      renderer.setRenderTarget(rt);
      renderer.clear(true, true, false);
      renderer.render(sc, cam);
      renderer.setRenderTarget(old);
      gl.depthRange(dr[0], dr[1]);
      picture.value = rt.depthTexture;
      matrix.value.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse);
    },
  };
}
let shadow = null;
// Lets go of the shadows when another place takes over the map.
export function dropShadows() {
  for (const one of [shadow, ...(built?.grounds || [])]) one?.drop();
  shadow = SHADOW.uSh.value = null;
}
// One sun shadow picture of the buildings, and of anything in `others`, round the middle of the view. It is drawn again
// only when the view has moved on.
export function castShadows(renderer, at, size, H, others = []) {
  if (built.past) for (const g of built.grounds) g.draw(renderer, size);
  if (H > 1500) {
    SHADOW.uShOn.value = 0;
    return;
  }
  shadow ||= {
    ...sunPicture(
      [built.solid, built.former, built.since, ...built.scans, ...built.moving].map((m) => m.geometry).concat(others),
      170,
      size,
    ),
    at: null,
  };
  SHADOW.uShOn.value = 1;
  if (shadow.at && shadow.past === built.past && Math.hypot(at[0] - shadow.at[0], at[1] - shadow.at[1]) < 45) return;
  shadow.meshes[1].visible = built.past;
  shadow.meshes[2].visible = !built.past;
  shadow.draw(renderer, at, SHADOW.uSh, SHADOW.uShM);
  shadow.at = at;
  shadow.past = built.past;
}
// Has the next frame draw the shadows again, because something has moved
export const newShadows = () => shadow && (shadow.at = null);
// The shadow of a former building on the ground. The ground is a picture with today's shadows already in it, so this is laid
// over it, and darkens it as much as pipeline/landscape/ground.py does.
function groundShadow(geometry, box) {
  const s = U.uSun.value,
    long = (box[5] - box[2]) / s.z, // how far the shadow reaches, for each unit of the sun's direction
    ends = [0, 1].map((k) => [
      box[k] - Math.max(0, s.getComponent(k) * long) - 2,
      box[k + 3] - Math.min(0, s.getComponent(k) * long) + 2,
    ]),
    [nx, ny] = ends.map(([a, b]) => Math.ceil((b - a) / 2)),
    at = [],
    ix = [];
  for (let j = 0; j <= ny; j++)
    for (let i = 0; i <= nx; i++) {
      const x = ends[0][0] + ((ends[0][1] - ends[0][0]) * i) / nx,
        y = ends[1][0] + ((ends[1][1] - ends[1][0]) * j) / ny;
      at.push(x, y, elevFlat(x, y));
      if (i < nx && j < ny) {
        const q = j * (nx + 1) + i;
        ix.push(q, q + 1, q + nx + 2, q, q + nx + 2, q + nx + 1);
      }
    }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(at, 3));
  g.setIndex(ix);
  const middle = [0, 1, 2].map((k) => (box[k] + box[k + 3]) / 2),
    R = Math.hypot(...[0, 1, 2].map((k) => box[k + 3] - box[k])) / 2 + 1,
    uniforms = { ...U, uOwn: { value: null }, uOwnM: { value: new THREE.Matrix4() }, uSoft: { value: 0.35 / R } },
    mesh = new THREE.Mesh(
      g,
      new THREE.ShaderMaterial({
        glslVersion: THREE.GLSL3,
        vertexShader: `uniform mat4 uOwnM; out vec3 vP,vQ;
void main(){ vP=position; vQ=(uOwnM*vec4(position,1.)).xyz*.5+.5; gl_Position=projectionMatrix*modelViewMatrix*vec4(position+vec3(0.,0.,.06),1.); gl_Position.z-=.00006*gl_Position.w; }`,
        fragmentShader: `precision highp float; precision highp sampler2DShadow;
${GLSL}
uniform sampler2DShadow uOwn; uniform float uSoft; in vec3 vP,vQ; out vec4 o;
void main(){
  if(max(abs(vQ.x-.5),abs(vQ.y-.5))>.5) discard;
  float s=0.; for(int i=0;i<16;i++){ float a=float(i)*2.4; s+=1.-texture(uOwn,vec3(vQ.xy+vec2(cos(a),sin(a))*sqrt((float(i)+.5)/16.)*uSoft,vQ.z-.0004)); }
  vec3 sun=uSunCol*.72, sky=uSky*.52, dark=(sun*.34+sky)/(sun+sky); float d=distance(vP,uEye)/uHazeD;
  o=vec4(mix(vec3(1.),dark,s/16.*exp(-d*d)),1.);
}`,
        transparent: true,
        depthWrite: false,
        blending: THREE.CustomBlending, // what is there already, times this
        blendSrc: THREE.ZeroFactor,
        blendDst: THREE.SrcColorFactor,
        blendSrcAlpha: THREE.ZeroFactor,
        blendDstAlpha: THREE.OneFactor,
        uniforms,
      }),
    );
  mesh.frustumCulled = false;
  mesh.name = 'ground-shadow';
  mesh.visible = false;
  let own = null;
  return {
    mesh,
    draw(renderer, size) {
      if (own) return;
      own = sunPicture([geometry], R, size);
      own.draw(renderer, middle, uniforms.uOwn, uniforms.uOwnM);
    },
    drop: () => own?.drop(),
  };
}
async function bytes(name) {
  const r = await fetch(file(name));
  if (!r.ok) throw new Error(`${name} ${r.status}`);
  return r.arrayBuffer();
}
// Has a worker turn those into triangles, which takes seconds on a phone. For a place close by it has another `frame` than ours, and
// paints the materials as well, in `size` pixels, because somebody may be moving the map by then.
function mesh(J, data, scale, { frame = { ...F }, onto, size } = {}) {
  const worker = new Worker(new URL('./mesh-worker.js', import.meta.url), { type: 'module' });
  return new Promise((yes, no) => {
    worker.onmessage = ({ data: { answer, error } }) => (error ? no(new Error(error)) : yes(answer));
    worker.onerror = (e) => no(new Error(e.message || 'The mesh worker stopped')); // or it could not start
    worker.postMessage({ frame, J, data, scale, onto, size }, [data]);
  }).finally(() => worker.terminate());
}
// How far a face is along a ray, less than 0 if the ray meets its back, or infinity if it misses
function strikes(p, index, t, o, d) {
  const i = index[t * 3] * 3,
    j = index[t * 3 + 1] * 3,
    k = index[t * 3 + 2] * 3,
    e1 = [p[j] - p[i], p[j + 1] - p[i + 1], p[j + 2] - p[i + 2]],
    e2 = [p[k] - p[i], p[k + 1] - p[i + 1], p[k + 2] - p[i + 2]],
    h = [d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0]],
    A = e1[0] * h[0] + e1[1] * h[1] + e1[2] * h[2];
  if (Math.abs(A) < 1e-9) return Infinity;
  const s = [o[0] - p[i], o[1] - p[i + 1], o[2] - p[i + 2]],
    u = (s[0] * h[0] + s[1] * h[1] + s[2] * h[2]) / A;
  if (u < 0 || u > 1) return Infinity;
  const Q = [s[1] * e1[2] - s[2] * e1[1], s[2] * e1[0] - s[0] * e1[2], s[0] * e1[1] - s[1] * e1[0]],
    v = (d[0] * Q[0] + d[1] * Q[1] + d[2] * Q[2]) / A;
  if (v < 0 || u + v > 1) return Infinity;
  const T = (e2[0] * Q[0] + e2[1] * Q[1] + e2[2] * Q[2]) / A;
  return T <= 0 ? Infinity : A < 0 ? -T : T;
}
// Where a ray enters the space that a feature takes, or null if it doesn't before `best`
function crosses(q, o, d, best) {
  let lo = 0,
    hi = best;
  for (let k = 0; k < 3; k++) {
    const i = 1 / d[k],
      a = (q[k] - 0.3 - o[k]) * i,
      b = (q[k + 3] + 0.3 - o[k]) * i;
    lo = Math.max(lo, Math.min(a, b));
    hi = Math.min(hi, Math.max(a, b));
  }
  return lo > hi ? null : lo;
}
// The buildings of a place close by, as its neighbour's map shows them: only what stands there, with patterns of `size` pixels.
export async function loadNear(J, url, leaveOut, size) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url} ${r.status}`);
  const made = await mesh(J, await r.arrayBuffer(), repeats(J.mats), { frame: J.frame, onto: { ...F }, size }),
    { index, pos, uv, look, feature, box, sets } = made,
    seen = J.ids.map((id, f) => !leaveOut(id, f, box[f])),
    group = new THREE.Group(),
    map = stacked(made.painted, size),
    aged = ageUniforms(1),
    attributes = { position: [pos, 3], aUv: [uv, 2], aN: [look, 4] };
  for (const name in attributes) attributes[name] = new THREE.BufferAttribute(...attributes[name]);
  for (const [name, glass] of [
    ['solid', false],
    ['glass', true],
  ]) {
    const geometry = new THREE.BufferGeometry(),
      own = sets[name].filter((_, i, all) => seen[feature[all[i - (i % 3)]]]);
    for (const key in attributes) geometry.setAttribute(key, attributes[key]);
    geometry.setIndex(new THREE.BufferAttribute(own, 1));
    geometry.computeBoundingSphere();
    const material = new THREE.ShaderMaterial({
      glslVersion: THREE.GLSL3,
      vertexShader: VS(J.mats, { far: true }),
      fragmentShader: numbered(STILL, J.mats),
      side: THREE.DoubleSide, // walls that became thinner can be seen from behind
      transparent: glass,
      depthWrite: !glass,
      uniforms: {
        ...U,
        ...SHADOW,
        ...aged,
        uMap: { value: map },
        uHot: { value: 0 },
        uInside: { value: 0 },
        uLift: { value: 0 },
      },
    });
    const one = new THREE.Mesh(geometry, material);
    one.name = `near-${name}`;
    one.renderOrder = glass ? 6 : 1;
    group.add(one);
  }
  const drawn = [],
    has = new Map();
  for (const [f, q] of box.entries()) {
    if (!seen[f] || q[0] >= q[3]) continue;
    drawn.push(q);
    const id = J.ids[f].split('/')[0];
    has.set(id, Math.max(has.get(id) ?? 0, q[3] - q[0], q[4] - q[1]));
  }
  return {
    group,
    boxes: drawn,
    drop() {
      map.dispose();
      aged.uGround.value.dispose();
      for (const one of group.children) {
        one.geometry.dispose();
        one.material.dispose();
      }
    },
    has, // the buildings that show, and how many metres the widest part of each is across
    // How far along a ray its nearest building is, or infinity, and which one that is
    pick(o, d, max) {
      let best = Infinity,
        id = null;
      for (const [f, q] of box.entries()) {
        if (!seen[f]) continue;
        const t = crosses(q, o, d, Math.min(best, max));
        if (t === null) continue;
        for (let k = made.first[f]; k < made.last[f]; k++) {
          if (feature[index[k * 3]] !== f) continue;
          const T = Math.abs(strikes(pos, index, k, o, d));
          if (T < Math.min(best, max)) [best, id] = [T, J.ids[f].split('/')[0]];
        }
      }
      return { t: best, id };
    },
  };
}
export async function loadBuilt(size) {
  const [J, data] = await Promise.all([json('map-model.json'), bytes('map-model.bin')]),
    making = mesh(J, data, repeats(J.mats)),
    getting = Promise.all((J.pictures || []).map(photograph)),
    waiting = Promise.all([making, getting]);
  waiting.catch(() => {}); // it is waited for below, once the materials are painted
  const S = surfaces(J.mats, size),
    [{ index, pos, uv, look, feature, box, first, last, sets, stood, ...lists }, photographs] = await waiting,
    [inside, former, since] = [lists.inside, lists.former, lists.since].map((list) => new Set(list)),
    inFormer = (x, y) => stood.some(({ ring }) => holds(ring, x, y)),
    n = index.length / 3,
    of = (t) => feature[index[t * 3]], // the feature that a triangle belongs to
    corners = (t) => index.subarray(t * 3, t * 3 + 3);
  const attr = {
    position: new THREE.BufferAttribute(pos, 3),
    aUv: new THREE.BufferAttribute(uv, 2),
    aN: new THREE.BufferAttribute(look, 4),
  };
  const aged = ageUniforms(size > 256 ? 4096 : 2048), // a phone's painted patterns are smaller too
    group = new THREE.Group(),
    mk = (ix, o, name) => {
      const g = new THREE.BufferGeometry();
      for (const k in attr) g.setAttribute(k, attr[k]);
      g.setIndex(new THREE.BufferAttribute(ix, 1));
      const m = new THREE.ShaderMaterial({
        glslVersion: THREE.GLSL3,
        vertexShader: VS(J.mats, { moves: o.moves }),
        fragmentShader: o.photo ? SCAN : numbered(o.moves ? FS : STILL, J.mats),
        side: o.side ?? THREE.FrontSide,
        transparent: !!o.t,
        depthWrite: !o.t || !!o.w,
        uniforms: {
          ...U,
          ...SHADOW,
          ...aged,
          uMap: { value: S.map },
          uPhoto: { value: o.photo ?? null },
          uHot: { value: 0 },
          uInside: { value: o.i ? 1 : 0 },
          uLift: { value: o.l ?? 0 },
          uRest: { value: new THREE.Matrix4() },
        },
      });
      const M = new THREE.Mesh(g, m);
      M.frustumCulled = false;
      M.name = name;
      M.renderOrder = o.r ?? 1;
      group.add(M);
      return M;
    };
  // What moves is drawn by itself, so it is taken out of the rest
  const movers = new Map((J.movements || []).flatMap(({ moves }) => moves.map((move) => [J.ids.indexOf(move.feature), []])));
  for (const [name, o] of movers.size
    ? [
        ['solid', {}],
        ['glass', { t: 1, side: THREE.DoubleSide, r: 6 }],
      ]
    : []) {
    const all = sets[name],
      its = (f) => all.filter((_, i) => feature[all[i - (i % 3)]] === f);
    for (const [f, meshes] of movers) {
      const own = its(f);
      if (own.length) meshes.push(mk(own, { ...o, moves: true }, `moving-${name}`));
    }
    sets[name] = all.filter((_, i) => !movers.has(feature[all[i - (i % 3)]]));
  }
  const toRest = (f, [a, b, c, d, e, g, h, i, j], t) => {
    for (const { material } of movers.get(f)) material.uniforms.uRest.value.set(a, b, c, t[0], d, e, g, t[1], h, i, j, t[2], 0, 0, 0, 1).invert();
  };
  const solid = mk(sets.solid, {}, 'solid'),
    gl = mk(sets.glass, { t: 1, side: THREE.DoubleSide, r: 6 }, 'glass'),
    gone = mk(sets.former, {}, 'former'),
    goneGlass = mk(sets.formerGlass, { t: 1, side: THREE.DoubleSide, r: 6 }, 'former-glass'),
    now = mk(sets.since, {}, 'since'),
    none = new Uint32Array(),
    hot = mk(none, { l: 0.00002, r: 3 }, 'hot'),
    side = THREE.DoubleSide, // a scan is only a skin, with holes in it
    scans = photographs.map((photo, i) => mk(sets.scans[i], { photo, side }, 'scan')),
    hotScan = photographs.length ? mk(none, { photo: photographs[0], side, l: 0.00002, r: 3 }, 'hot-scan') : null;
  // Rooms go over everything else, which a veil makes faint. They only hide each other.
  const veil = new THREE.Mesh(
      new THREE.PlaneGeometry(2, 2),
      new THREE.ShaderMaterial({
        glslVersion: THREE.GLSL3,
        vertexShader: 'void main(){ gl_Position=vec4(position.xy,0.,1.); }',
        fragmentShader: 'precision highp float; out vec4 o; void main(){ o=vec4(.93,.94,.92,.62); }',
        transparent: true,
        depthTest: false,
        depthWrite: false,
      }),
    ),
    rooms = mk(none, { t: 1, w: 1, i: 1, r: 21 }, 'rooms');
  veil.frustumCulled = veil.visible = rooms.visible = false;
  veil.renderOrder = 20;
  group.add(veil);
  rooms.onBeforeRender = (renderer) => {
    renderer.state.buffers.depth.setMask(true);
    renderer.clearDepth();
  };
  for (const m of [hot, hotScan]) if (m) m.material.uniforms.uHot.value = 1;
  gone.visible = goneGlass.visible = false;
  const grounds = stood.map((f) => groundShadow(gone.geometry, f.box));
  for (const { mesh } of grounds) group.add(mesh);
  const strike = (t, o, d) => strikes(pos, index, t, o, d);
  let shown = -1; // which of the features is the room that is open
  built = {
    group,
    ids: J.ids,
    info: J.info,
    clocks: clocksOf(J, attr.position, feature, box),
    movements: movementsOf(J, attr.position, attr.aN, feature, box, toRest),
    moving: [...movers.values()].flat().filter((m) => m.name === 'moving-solid'),
    box,
    pos,
    feature, // of each corner
    former: gone,
    since: now,
    solid,
    scans,
    grounds,
    inFormer,
    past: false,
    // Former buildings as they were, or what is there now
    showPast(on) {
      this.past = gone.visible = goneGlass.visible = on;
      now.visible = !on;
      for (const { mesh } of grounds) mesh.visible = on;
    },
    highlight(id) {
      const s = [];
      if (id)
        for (let t = 0; t < n; t++) {
          const k = J.ids[of(t)];
          if (k === id || k.startsWith(id + '/')) s.push(...corners(t));
        }
      const photo = photographs[look[s[0] * 4 + 3] - J.mats.length]; // a scan is a feature by itself
      hot.geometry.setIndex(photo ? [] : s);
      hotScan?.geometry.setIndex(photo ? s : []);
      if (photo) hotScan.material.uniforms.uPhoto.value = photo;
    },
    // The rooms with this name, or none
    showInside(id) {
      const s = [];
      shown = id ? J.ids.indexOf(id) : -1;
      if (id) for (let t = 0; t < n; t++) if (J.ids[of(t)] === id) s.push(...corners(t));
      rooms.geometry.setIndex(s);
      veil.visible = rooms.visible = s.length > 0;
    },
    // The box round the room that is shown: west, south and bottom, then east, north and top
    roomBox: () => (shown < 0 ? null : box[shown]),
    pick(o, d, max) {
      // nearest face along a ray
      let best = max,
        hit = -1;
      for (let f = 0; f < J.ids.length; f++) {
        if (hidden(f)) continue;
        if (crosses(box[f], o, d, best) === null) continue;
        for (let t = first[f]; t < last[f]; t++) {
          if (of(t) !== f) continue;
          const T = Math.abs(strike(t, o, d));
          if (T > 0.5 && T < best) {
            best = T;
            hit = f;
          }
        }
      }
      return hit < 0 ? null : { id: J.ids[hit], t: best };
    },
    // How far to go from a point that is inside of a building to have `clear` metres between it and the last wall, or 0
    wayOut(o, d, clear) {
      let far = 0;
      for (let tries = 0; tries < 60; tries++) {
        const at = o.map((v, k) => v + d[k] * far),
          f = J.ids.findIndex((_, i) => !hidden(i) && at.every((v, k) => v > box[i][k] && v < box[i][k + 3]) && within(i, at));
        if (f < 0) {
          if (
            !far ||
            this.wayOut(
              at.map((v, k) => v + d[k] * clear),
              d,
              0,
            ) === 0
          )
            return far && far + clear;
          far += clear; // it is in the next wall
          continue;
        }
        let next = Infinity;
        for (let t = first[f]; t < last[f]; t++) if (of(t) === f) next = Math.min(next, Math.abs(strike(t, at, d)));
        if (next === Infinity) break;
        far += next + 0.01;
      }
      return far;
    },
  };
  const hidden = (f) => inside.has(f) || (built.past ? since : former).has(f);
  // Whether a point is in the solid part of a building: more faces above it show their backs than their fronts. So the
  // space under an arch isn't, and it doesn't matter that parts of a building can overlap.
  function within(f, o) {
    let backs = 0;
    for (let t = first[f]; t < last[f]; t++) {
      if (of(t) !== f) continue;
      const T = strike(t, o, [0, 0, 1]);
      if (T !== Infinity) backs -= Math.sign(T);
    }
    return backs > 0;
  }
  return built;
}
