// Blades of grass near the camera, wherever the ground picture is green. The picture has nothing smaller than half a metre, so
// close to it a lawn is a blur, and stones meet it in a hard line. The blades take their colour from the picture, with its
// shadows and season, so they fade into it further off. Where they stand is made up: nobody surveyed any of them.
import * as THREE from '../lib/three.js';
import { F } from './frame.js';
import { elevFlat, elevMerc } from './terrain.js';
import { groundTile } from './tiles.js';
import { U, GLSL } from './light.js';

const HALF = 32, // metres from the middle of the patch to its sides
  MOVE = 8, // how far the middle goes at a time
  HIGH = 30, // how far up the camera can be before there is no point
  ZOOM = 18, // of the ground picture that gives the colours
  PIXELS = 512,
  POSTS = 48, // heights along each side. They are the very ones that the map makes its ground from, so the blades stand on it
  APART = 1 / 2 ** 23; // of those heights, as a part of the world: 256 along a tile at zoom 15
// How far apart the tufts are in metres, how many along each side, how many blades in each, and between which distances
// from the camera they thin out.
const RINGS = [
  { gap: 0.075, across: 260, blades: 7, wide: 0.012, from: 8, to: 15 },
  { gap: 0.14, across: 300, blades: 5, wide: 0.02, from: 15, to: 32, after: 7 },
];

const VS = `precision highp float; precision highp sampler2D;
in vec3 aBlade; in vec3 aTuft; out vec3 vC,vP;
uniform sampler2D uPic,uTall,uOver; uniform mat4 uOverM; uniform vec2 uMid,uFrom; uniform vec3 uPost; uniform vec4 uRing; uniform float uGap;
${GLSL}
float h1(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*43.7); }
float n1(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y); }
float tall(vec2 p){ vec2 q=clamp((p-uPost.xy)/uPost.z,0.,POSTS-1.001); ivec2 i=ivec2(q); vec2 f=fract(q);
  return mix(mix(texelFetch(uTall,i,0).r,texelFetch(uTall,i+ivec2(1,0),0).r,f.x),mix(texelFetch(uTall,i+ivec2(0,1),0).r,texelFetch(uTall,i+ivec2(1,1),0).r,f.x),f.y); }
// Whether something that was drawn lies on the ground here: a path, a floor, a wall or a stone
bool under(vec2 p, float z){ vec3 q=(uOverM*vec4(p,z,1.)).xyz*.5+.5; return texture(uOver,q.xy).r<q.z+.35/DEEP; }
void main(){
  vec2 cell=uFrom+aTuft.xy, id=mod(cell,4096.), p=(cell+vec2(h1(id),h1(id+71.)))*uGap; float r=h1(id+19.);
  gl_Position=vec4(2.,2.,2.,1.); vC=vP=vec3(0.);
  vec2 e=abs(p-uMid); if(max(e.x,e.y)>HALF-.5) return;
  float z=tall(p), d=distance(uEye,vec3(p,z)), keep=1.-smoothstep(uRing.x,uRing.y,d);
  if(uRing.z>0.) keep*=smoothstep(uRing.z,uRing.z+8.,d);
  if(r>=keep) return;
  vec3 c=textureLod(uPic,(p-uMid+HALF)/(2.*HALF),0.).rgb;
  float green=min(c.g-c.r*.93,c.g-c.b*1.12)/max(c.g,.02); if(green<.02+.05*r) return;
  if(under(p,z)) return;
  bool edge=false; for(int i=0;i<4;i++){ float a=float(i)*1.571+r*6.; edge=edge||under(p+vec2(cos(a),sin(a))*.16,z); }
  float size=(.028+.03*h1(id+5.)+.03*n1(p*.7))*(edge?1.9:1.)*(uRing.z>0.?1.15:1.);   // a mower can't reach the foot of a stone
  float turn=6.283*h1(id+31.); mat2 m=mat2(cos(turn),sin(turn),-sin(turn),cos(turn));
  vec3 q=vec3(m*aBlade.xy,aBlade.z*size);
  q.xy*=mix(1.,size/.05,step(.001,aBlade.z));
  vP=vec3(p,z-.01)+q; float up=aBlade.z;
  vC=c*mix(.7,1.2,up)*(.88+.26*h1(id+aTuft.z+47.)); vC=mix(vC,vC*vec3(1.13,1.05,.8),.5*n1(p*2.3)*up);
  vC=mix(c,vC,1.-.6*smoothstep(uRing.x*.6,uRing.y,d));
  gl_Position=projectionMatrix*modelViewMatrix*vec4(vP,1.);
}`;
const FS = `precision highp float; in vec3 vC,vP; out vec4 o; ${GLSL}
void main(){ o=vec4(haze(vC,vP),1.); }`;

// One tuft: blades that lean out from its middle, each a triangle.
function tuft(blades, wide) {
  const at = [],
    ix = [];
  for (let b = 0; b < blades; b++) {
    const a = (b / blades) * 6.283 + Math.sin(b * 12.9) * 0.5,
      [c, s] = [Math.cos(a), Math.sin(a)],
      out = 0.012 + 0.022 * Math.abs(Math.sin(b * 7.7)),
      high = 0.7 + 0.3 * Math.abs(Math.cos(b * 5.3)),
      first = at.length / 3;
    for (const side of [-0.5, 0.5]) at.push(c * out * 0.6 - s * wide * side, s * out * 0.6 + c * wide * side, 0);
    at.push(c * out * 1.9, s * out * 1.9, high);
    ix.push(first, first + 1, first + 2);
  }
  return { at: new Float32Array(at), ix };
}
function ring({ gap, across, blades, wide, from, to, after = 0 }, shared) {
  const g = new THREE.InstancedBufferGeometry(),
    { at, ix } = tuft(blades, wide),
    where = new Float32Array(across * across * 3);
  for (let i = 0; i < across * across; i++)
    where.set([(i % across) - across / 2, Math.floor(i / across) - across / 2, i % 7], i * 3);
  g.setAttribute('position', new THREE.BufferAttribute(at, 3));
  g.setAttribute('aBlade', new THREE.BufferAttribute(at, 3));
  g.setAttribute('aTuft', new THREE.InstancedBufferAttribute(where, 3));
  g.setIndex(ix);
  g.instanceCount = across * across;
  const mesh = new THREE.Mesh(
    g,
    new THREE.ShaderMaterial({
      glslVersion: THREE.GLSL3,
      side: THREE.DoubleSide,
      defines: { HALF: `${HALF}.`, POSTS: `${POSTS}.`, DEEP: `${DEEP}.` },
      vertexShader: VS,
      fragmentShader: FS,
      uniforms: {
        ...U,
        ...shared,
        uFrom: { value: new THREE.Vector2() },
        uGap: { value: gap },
        uRing: { value: new THREE.Vector4(from, to, after, 0) },
      },
    }),
  );
  mesh.frustumCulled = false;
  mesh.name = 'grass';
  // The tufts keep their places as the camera goes by, and those left behind come round to the front.
  mesh.follow = ([x, y]) => mesh.material.uniforms.uFrom.value.set(Math.round(x / gap), Math.round(y / gap));
  return mesh;
}

// What lies on the ground, as a picture from straight below of how far up the first thing is.
const DEEP = 120; // metres that it takes in, half of them above the ground
function floorPicture(meshes) {
  const size = 1024,
    rt = new THREE.WebGLRenderTarget(size, size, { depthBuffer: true, stencilBuffer: false });
  rt.depthTexture = new THREE.DepthTexture(size, size, THREE.UnsignedIntType);
  rt.depthTexture.minFilter = rt.depthTexture.magFilter = THREE.NearestFilter;
  const cam = new THREE.OrthographicCamera(-HALF, HALF, HALF, -HALF, 0, DEEP),
    sc = new THREE.Scene(),
    mat = new THREE.ShaderMaterial({
      glslVersion: THREE.GLSL3,
      side: THREE.DoubleSide,
      vertexShader: 'void main(){ gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: 'precision highp float; out vec4 o; void main(){ o=vec4(1.); }',
    }),
    copies = meshes.map((of) => {
      const m = new THREE.Mesh(of.geometry, mat);
      m.frustumCulled = false;
      sc.add(m);
      return m;
    });
  return {
    drop() {
      rt.depthTexture.dispose();
      rt.dispose();
      mat.dispose();
    },
    draw(renderer, [x, y], z, picture, matrix) {
      copies.forEach((m, i) => (m.visible = meshes[i].visible));
      cam.up.set(0, 1, 0);
      cam.position.set(x, y, z - DEEP / 2);
      cam.lookAt(x, y, z);
      cam.updateMatrixWorld(true);
      cam.updateProjectionMatrix();
      const old = renderer.getRenderTarget(),
        gl = renderer.getContext(),
        range = gl.getParameter(gl.DEPTH_RANGE);
      gl.depthRange(0, 1);
      gl.clearDepth(1);
      renderer.setRenderTarget(rt);
      renderer.clear(true, true, false);
      renderer.render(sc, cam);
      renderer.setRenderTarget(old);
      gl.depthRange(range[0], range[1]);
      picture.value = rt.depthTexture;
      matrix.value.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse);
    },
  };
}

// The ground's colours in a patch, which can be over up to nine tiles.
async function colours([x, y], season) {
  const n = 2 ** ZOOM,
    side = 1 / n / F.scale, // of a tile, in metres
    [left, top] = [(F.mx + (x - HALF) * F.scale) * n, (F.my - (y + HALF) * F.scale) * n],
    wide = (2 * HALF) / side,
    g = new OffscreenCanvas(PIXELS, PIXELS).getContext('2d'),
    k = PIXELS / wide,
    jobs = [];
  for (let b = Math.floor(top); b < top + wide; b++)
    for (let a = Math.floor(left); a < left + wide; a++)
      jobs.push(
        groundTile(ZOOM, a, b, season).then((tile) => {
          if (!tile) return;
          g.drawImage(tile, (a - left) * k, (b - top) * k, k, k);
          tile.close();
        }),
      );
  await Promise.all(jobs);
  return g.getImageData(0, 0, PIXELS, PIXELS).data;
}

export function loadGrass(built, season) {
  const shared = {
      uPic: { value: null },
      uTall: { value: null },
      uOver: { value: null },
      uOverM: { value: new THREE.Matrix4() },
      uMid: { value: new THREE.Vector2() },
      uPost: { value: new THREE.Vector3() },
    },
    group = new THREE.Group(),
    rings = RINGS.map((r) => ring(r, shared)),
    floor = floorPicture([built.solid, built.former, built.since, ...built.scans, ...built.moving]);
  group.add(...rings);
  group.visible = false;
  let has = '', // the patch that is drawn
    asked = '',
    gone = false,
    fresh = null; // a patch that is ready, but not on the graphics card yet
  async function fetch(at, key, when) {
    asked = key;
    try {
      const pic = await colours(at, when);
      if (gone || asked !== key) return;
      const tall = new Float32Array(POSTS * POSTS),
        step = APART / F.scale, // in metres
        a = Math.floor((F.mx + (at[0] - HALF) * F.scale) / APART - 0.5),
        b = Math.ceil((F.my - (at[1] - HALF) * F.scale) / APART - 0.5);
      for (let j = 0; j < POSTS; j++)
        for (let i = 0; i < POSTS; i++) tall[j * POSTS + i] = elevMerc((a + i + 0.5) * APART, (b - j + 0.5) * APART);
      fresh = { at, key, pic, tall, post: [((a + 0.5) * APART - F.mx) / F.scale, (F.my - (b + 0.5) * APART) / F.scale, step] };
      grass.ready();
    } catch (e) {
      if (!gone && asked === key) asked = ''; // the next time the map moves, it asks again
      console.log(e);
    }
  }
  function texture(data, size, format, type) {
    const t = new THREE.DataTexture(data, size, size, format, type);
    t.needsUpdate = true;
    return t;
  }
  function take(renderer) {
    const { at, key, pic, tall, post } = fresh;
    fresh = null;
    shared.uPic.value?.dispose();
    shared.uTall.value?.dispose();
    const flipped = new Uint8Array(pic.length), // a picture starts at the north, and a texture at the south
      row = PIXELS * 4;
    for (let j = 0; j < PIXELS; j++) flipped.set(pic.subarray(j * row, (j + 1) * row), (PIXELS - 1 - j) * row);
    shared.uPic.value = texture(flipped, PIXELS, THREE.RGBAFormat, THREE.UnsignedByteType);
    shared.uPic.value.minFilter = shared.uPic.value.magFilter = THREE.LinearFilter;
    shared.uTall.value = texture(tall, POSTS, THREE.RedFormat, THREE.FloatType);
    shared.uMid.value.set(...at);
    shared.uPost.value.set(...post);
    floor.draw(renderer, at, elevFlat(...at), shared.uOver, shared.uOverM);
    has = key;
  }
  const grass = {
    group,
    on: true,
    ready() {}, // called when there is more to draw
    // `ahead` is the way the camera looks, along the ground
    update(renderer, eye, ahead) {
      const high = eye[2] - elevFlat(eye[0], eye[1]);
      if (!grass.on || high > HIGH) {
        group.visible = false;
        return;
      }
      const on = [0, 1].map((k) => Math.round((eye[k] + ahead[k] * HALF * 0.5) / MOVE) * MOVE),
        when = season(),
        key = `${on},${when},${built.past}`;
      if (key !== asked && key !== has) fetch(on, key, when);
      if (fresh) take(renderer);
      group.visible = !!has;
      const reach = RINGS.map((r) => r.gap * r.across * 0.3);
      rings.forEach((r, i) => r.follow([0, 1].map((k) => eye[k] + ahead[k] * reach[i])));
    },
    drop() {
      gone = true;
      floor.drop();
    },
  };
  return grass;
}
