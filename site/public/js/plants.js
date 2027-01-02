// The plants. A shared library of forms (each in three variants and three levels of detail) is coloured per type and season on the graphics card.
import * as THREE from '../lib/three.js';
import { toFlat, unpack, json } from './frame.js';
import { reshape } from './evergreens.js';
import { LOOKS, varied } from './broadleaves.js';
import { coloured } from './flowers.js';
import { elevGrid } from './terrain.js';
import { leaves, rnd, reseed } from './paint.js';
import { U, GLSL } from './light.js';
export let plants;
const V = (x, y, z) => new THREE.Vector3(x, y, z);
class Shape {
  constructor() {
    this.p = [];
    this.n = [];
    this.uv = [];
    this.k = [];
    this.s = [];
    this.ix = [];
  } // k: kind (0 bark, 1 leaf, 2 solid crown, 3 flower, 4 bark, 5 twigs and 6 a whole tree, only when bare), shade, random
  quad(c, x, y, n, kind, ao, q = rnd()) {
    this.level();
    const b = this.p.length / 3;
    for (const [i, j] of [
      [-1, -1],
      [1, -1],
      [1, 1],
      [-1, 1],
    ]) {
      this.p.push(c.x + x.x * i + y.x * j, c.y + x.y * i + y.y * j, c.z + x.z * i + y.z * j);
      this.n.push(n.x, n.y, n.z);
      this.uv.push((i + 1) / 2, (j + 1) / 2);
      this.k.push(kind, ao, q);
      this.s.push(0, 0);
    }
    this.ix.push(b, b + 1, b + 2, b, b + 2, b + 3);
  }
  // A tuft of leaves that always faces the camera, so that it is never seen edge on. Its size is in crown radii.
  puff(c, size, n, ao) {
    this.level();
    const b = this.p.length / 3,
      q = rnd(),
      lean = (rnd() - 0.5) * 1.3,
      flip = rnd() < 0.5 ? -1 : 1;
    for (const [i, j] of [
      [-1, -1],
      [1, -1],
      [1, 1],
      [-1, 1],
    ]) {
      this.p.push(c.x, c.y, c.z);
      this.n.push(n.x, n.y, n.z);
      this.uv.push((i * flip + 1) / 2, (j + 1) / 2);
      this.k.push(1, ao, q);
      this.s.push((i * Math.cos(lean) - j * Math.sin(lean)) * size, (i * Math.sin(lean) + j * Math.cos(lean)) * size);
    }
    this.ix.push(b, b + 1, b + 2, b, b + 2, b + 3);
  }
  // what isn't a puff has no size of its own
  level() {
    while (this.s.length < (this.p.length / 3) * 2) this.s.push(0, 0);
  }
  tube(pts, r0, r1, sides, kind = 0, foot = 0) {
    const b = this.p.length / 3,
      m = pts.length;
    pts.forEach((c, i) => {
      // With a foot, the trunk spreads where it meets the ground
      const r = (r0 + ((r1 - r0) * Math.max(0, i - foot)) / (m - 1 - foot)) * (foot ? 1 + 0.55 * Math.exp(-Math.max(0, c.z) * 38) : 1);
      for (let s = 0; s <= sides; s++) {
        const a = (s / sides) * 6.283;
        this.p.push(c.x + Math.cos(a) * r, c.y + Math.sin(a) * r, c.z);
        this.n.push(Math.cos(a), Math.sin(a), 0);
        this.uv.push((s / sides) * 2, foot ? c.z * 4 : i * 0.8);
        this.k.push(kind, 0.55 + (0.45 * i) / (m - 1), 0.5);
      }
    });
    for (let i = 0; i < m - 1; i++)
      for (let s = 0; s < sides; s++) {
        const q = b + i * (sides + 1) + s;
        this.ix.push(q, q + 1, q + sides + 2, q, q + sides + 2, q + sides + 1);
      }
  }
  geo() {
    const g = new THREE.InstancedBufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3));
    g.setAttribute('aN', new THREE.Float32BufferAttribute(this.n, 3));
    g.setAttribute('aUv', new THREE.Float32BufferAttribute(this.uv, 2));
    g.setAttribute('aK', new THREE.Float32BufferAttribute(this.k, 3));
    this.level();
    g.setAttribute('aS', new THREE.Float32BufferAttribute(this.s, 2));
    g.setIndex(this.ix);
    return g;
  }
}
const dirUp = (up) => {
  const z = -1 + 2 * Math.pow(rnd(), up),
    a = rnd() * 6.283,
    s = Math.sqrt(1 - z * z);
  return V(Math.cos(a) * s, Math.sin(a) * s, z);
};
// crowns are given as blobs in units of [crown radius, crown radius, height]
const CROWN = {
  round: () => [[0, 0, 0.6, 0.6, 0.3], ...ring(6, 0.52, 0.36, 0.4, 0.17), ...ring(5, 0.5, 0.58, 0.42, 0.18, 0.5), ...ring(4, 0.3, 0.78, 0.4, 0.17)],
  // wide and lumpy, with boughs that reach out, as an oak has
  spreading: () => [
    [0, 0, 0.6, 0.52, 0.3],
    ...ring(8, 0.68, 0.34, 0.32, 0.15),
    ...ring(6, 0.58, 0.56, 0.36, 0.17, 0.5),
    ...ring(4, 0.3, 0.78, 0.36, 0.16, 0.3),
  ],
  // smooth and full nearly to the grass, as a beech or a sycamore standing alone is
  dome: () => [
    [0, 0, 0.5, 0.74, 0.38],
    ...ring(8, 0.6, 0.29, 0.34, 0.15),
    ...ring(7, 0.6, 0.52, 0.38, 0.18, 0.5),
    ...ring(5, 0.38, 0.75, 0.4, 0.17),
    [0, 0, 0.84, 0.36, 0.14],
  ],
  // the same with upright candles of flowers all over it, as a horse chestnut has. See `candles`
  candles: () => CROWN.dome(),
  // light and open, with the sky between its clumps, as an ash has
  airy: () => [
    [0.05, 0, 0.7, 0.36, 0.17],
    ...ring(5, 0.62, 0.42, 0.29, 0.12),
    ...ring(5, 0.5, 0.63, 0.3, 0.13, 0.5),
    ...ring(4, 0.26, 0.85, 0.3, 0.12, 0.2),
  ],
  // in a wood: a small crown on top of a tall trunk, with a few leaves lower down
  wood: () => [[0, 0, 0.76, 0.6, 0.2], ...ring(6, 0.5, 0.64, 0.42, 0.15), ...ring(4, 0.32, 0.85, 0.4, 0.12, 0.5), ...ring(3, 0.4, 0.4, 0.25, 0.09)],
  birch: () => [
    [0, 0, 0.72, 0.44, 0.22],
    ...ring(4, 0.42, 0.48, 0.44, 0.18),
    ...ring(3, 0.24, 0.84, 0.3, 0.13, 0.7),
    ...ring(3, 0.5, 0.34, 0.3, 0.12),
  ],
  // small clumps far apart, with sky between them, as an old thorn has
  open: () => [
    [0.1, 0, 0.86, 0.24, 0.09],
    ...ring(4, 0.34, 0.76, 0.24, 0.085, 0.4),
    ...ring(6, 0.62, 0.62, 0.25, 0.08),
    ...ring(7, 0.76, 0.46, 0.24, 0.075, 0.5),
    ...ring(4, 0.3, 0.52, 0.24, 0.08, 0.2),
    ...ring(5, 0.6, 0.32, 0.22, 0.07, 0.3),
  ],
  lime: () => [
    [0, 0, 0.6, 0.66, 0.34],
    ...ring(5, 0.5, 0.47, 0.46, 0.2),
    ...ring(4, 0.32, 0.72, 0.44, 0.2, 0.5),
    [0, 0, 0.88, 0.3, 0.12],
  ],
  pine: () => [
    [0, 0, 0.8, 0.52, 0.14],
    ...ring(5, 0.52, 0.7, 0.42, 0.1),
    ...ring(3, 0.3, 0.9, 0.34, 0.09, 0.4),
    ...ring(2, 0.6, 0.56, 0.28, 0.06, 0.9),
  ],
  // An evergreen whose kind nobody has recorded, up to a small tree: full, and green to the grass, as holly and cypress are
  evergreen: () => [
    [0, 0, 0.36, 0.76, 0.35],
    [0, 0, 0.62, 0.56, 0.28],
    [0.04, 0, 0.83, 0.3, 0.15],
    ...ring(6, 0.46, 0.26, 0.42, 0.23),
    ...ring(5, 0.38, 0.52, 0.36, 0.2, 0.5),
    ...ring(3, 0.2, 0.74, 0.28, 0.15, 0.2),
  ],
  // The same for a tall one: a deep crown that narrows a little, on a short bare trunk
  fir: () => [
    [0, 0, 0.44, 0.66, 0.26],
    [0, 0, 0.66, 0.56, 0.22],
    [0.05, 0, 0.84, 0.38, 0.15],
    ...ring(6, 0.5, 0.36, 0.42, 0.15),
    ...ring(5, 0.44, 0.56, 0.37, 0.14, 0.5),
    ...ring(4, 0.3, 0.74, 0.32, 0.13, 0.2),
  ],
  shrub: () => [
    [0, 0, 0.52, 0.66, 0.42],
    ...ring(5, 0.55, 0.42, 0.44, 0.34),
    ...ring(3, 0.3, 0.7, 0.4, 0.28),
    ...ring(7, 0.55, 0.06, 0.4, 0.2), // leaves down to the grass, or the bush hangs in the air
  ],
  // A weeping willow: a round head, and long curtains that hang nearly to the ground
  willow: () => [[0, 0, 0.76, 0.6, 0.22], ...ring(6, 0.42, 0.72, 0.42, 0.2), ...ring(11, 0.76, 0.42, 0.22, 0.34)],
  goblet: () => [[0, 0, 0.72, 0.4, 0.18], ...ring(6, 0.62, 0.66, 0.36, 0.18)],
  // cut back hard at the top of a tall bare trunk, so that small round heads stand on thick knuckles
  pollard: () => [[0, 0, 0.87, 0.46, 0.1], ...ring(6, 0.56, 0.77, 0.4, 0.12), ...ring(3, 0.3, 0.9, 0.36, 0.09, 0.4)],
  // as a dome, but heavy and dark, with its lowest leaves near the ground, as a holm oak is
  'evergreen-dome': () => [
    [0, 0, 0.5, 0.72, 0.38],
    ...ring(8, 0.62, 0.27, 0.36, 0.18),
    ...ring(7, 0.58, 0.52, 0.4, 0.19, 0.5),
    ...ring(5, 0.36, 0.74, 0.4, 0.17),
    [0, 0, 0.85, 0.36, 0.13],
  ],
  // a straight trunk up to the tip, and a crown that narrows all the way, as an alder has
  conical: () => [
    [0, 0, 0.42, 0.5, 0.26],
    ...ring(6, 0.6, 0.27, 0.36, 0.11),
    ...ring(6, 0.5, 0.44, 0.34, 0.12, 0.5),
    ...ring(5, 0.35, 0.61, 0.3, 0.11),
    ...ring(3, 0.18, 0.77, 0.24, 0.1, 0.3),
    [0, 0, 0.91, 0.16, 0.08],
  ],
  // a tall narrow flame whose branches all go straight up, as a Lombardy poplar has
  fastigiate: () => [
    [0, 0, 0.5, 0.6, 0.42],
    ...ring(4, 0.36, 0.2, 0.42, 0.13),
    ...ring(5, 0.44, 0.38, 0.44, 0.15, 0.5),
    ...ring(5, 0.4, 0.58, 0.42, 0.15),
    ...ring(4, 0.24, 0.76, 0.36, 0.12, 0.4),
    [0.03, 0, 0.87, 0.24, 0.09],
    [0, 0, 0.94, 0.14, 0.045],
  ],
  // a tall cone with a blunt tip, in heavy clumps, on a thick trunk that spreads at its foot, as a giant redwood has
  redwood: () => [
    ...Array.from({ length: 12 }, (_, i) => {
      const z = 0.13 + i * 0.068;
      return ring(9 - (i >> 1), 0.9 * (1 - z) ** 0.95, z, 0.25 - i * 0.013, 0.046 - i * 0.001, (i % 2) / 2);
    }).flat(),
    [0, 0, 0.93, 0.12, 0.04],
    [0, 0, 0.97, 0.06, 0.025],
  ],
  // slimmer and looser than a giant redwood, with sky between its tiers, and the same width for most of its height
  'coast-redwood': () => [
    ...Array.from({ length: 11 }, (_, i) => {
      const z = 0.34 + i * 0.053;
      return ring(6 - (i >> 2), 0.64 * Math.min(1, 1.75 * (1 - z)) ** 0.8, z, 0.3 - i * 0.014, 0.034, (i % 2) / 2);
    }).flat(),
    [0, 0, 0.92, 0.16, 0.05],
    [0, 0, 0.965, 0.08, 0.03],
  ],
  // a tall straight trunk with flat sprays in tiers, and a blunt top, as an old one by a lake has
  'swamp-cypress': () => [
    [0, 0, 0.6, 0.3, 0.26],
    ...ring(6, 0.6, 0.3, 0.34, 0.07),
    ...ring(7, 0.62, 0.44, 0.34, 0.075, 0.5),
    ...ring(6, 0.56, 0.58, 0.33, 0.075),
    ...ring(5, 0.44, 0.72, 0.31, 0.07, 0.5),
    ...ring(4, 0.28, 0.84, 0.28, 0.065),
    [0, 0, 0.93, 0.24, 0.065],
  ],
  // low and wide, on several stems that part near the ground
  magnolia: () => [
    [0, 0, 0.6, 0.46, 0.25],
    ...ring(8, 0.7, 0.24, 0.3, 0.16),
    ...ring(7, 0.6, 0.48, 0.34, 0.17, 0.5),
    ...ring(5, 0.34, 0.76, 0.36, 0.16),
  ],
  yew: () => [
    [0, 0, 0.34, 0.92, 0.32],
    [0, 0, 0.58, 0.72, 0.28],
    [0, 0, 0.8, 0.42, 0.19],
  ],
};
function ring(n, r, z, br, bz, o = 0) {
  return Array.from({ length: n }, (_, i) => {
    const a = ((i + o + (rnd() - 0.5) * 0.5) / n) * 6.283;
    return [
      Math.cos(a) * r * (0.85 + rnd() * 0.3),
      Math.sin(a) * r * (0.85 + rnd() * 0.3),
      z + (rnd() - 0.5) * 0.09,
      br * (0.85 + rnd() * 0.3),
      bz * (0.85 + rnd() * 0.3),
    ];
  });
}
// Forms with a trunk or stems of wood. They are drawn from further away than the rest, and stand bare in winter.
const TREES = ['round', 'spreading', 'birch', 'pine', 'spruce', 'cedar', 'yew', 'lime', 'shrub', 'goblet', 'weeping', 'column', 'open', 'willow', 'pollard', 'evergreen', 'fir', 'dome', 'airy', 'wood',
  'candles', 'evergreen-dome', 'conical', 'fastigiate', 'redwood', 'monkey-puzzle', 'pleached', 'palm', 'bamboo', 'magnolia', 'coast-redwood', 'swamp-cypress'];
const ASP = {
  candles: 2.4,
  'evergreen-dome': 2,
  conical: 3.4,
  fastigiate: 9,
  redwood: 7,
  'coast-redwood': 8,
  'swamp-cypress': 4.2,
  magnolia: 2,
  dome: 2.4,
  airy: 2.8,
  wood: 3.6,
  weeping: 1.7,
  column: 4.8,
  open: 2.4,
  round: 2.6,
  spreading: 2.2,
  birch: 3.6,
  lime: 3,
  pine: 4,
  evergreen: 2.2,
  fir: 3.4,
  shrub: 1.6,
  goblet: 1.8,
  willow: 2,
  yew: 2,
  pollard: 3.4,
  spruce: 4.4,
  cedar: 1.8,
};
// How each form stands in winter: the height of the lowest limb, how far up the trunk goes, how many limbs it has,
// how steeply they rise (0 flat, 1 upright), at the top too if that is less than usual, and the picture of a whole tree used from further away.
const BARE = {
  candles: { first: 0.14, leader: 0.6, limbs: 13, rise: 0.5, far: 'bare-round' },
  dome: { first: 0.14, leader: 0.6, limbs: 13, rise: 0.5, far: 'bare-round' },
  airy: { first: 0.26, leader: 0.7, limbs: 12, rise: 0.62, far: 'bare-round' },
  wood: { first: 0.45, leader: 0.85, limbs: 13, rise: 0.6, far: 'bare-tall' },
  round: { first: 0.24, leader: 0.6, limbs: 11, rise: 0.55, far: 'bare-round' },
  spreading: { first: 0.2, leader: 0.5, limbs: 11, rise: 0.4, far: 'bare-round' },
  birch: { first: 0.26, leader: 0.88, limbs: 13, rise: 0.6, far: 'bare-tall' },
  open: { first: 0.2, leader: 0.7, limbs: 13, rise: 0.45, far: 'bare-round' },
  lime: { first: 0.27, leader: 0.9, limbs: 17, rise: 0.72, far: 'bare-tall', burr: true },
  willow: { first: 0.28, leader: 0.7, limbs: 13, rise: 0.5, far: 'bare-round' },
  pollard: { first: 0.56, leader: 0.72, limbs: 10, rise: 0.45, far: 'bare-round' },
  goblet: { first: 0.3, leader: 0.42, limbs: 7, rise: 0.5, far: 'bare-round' },
  shrub: { first: 0, leader: 0.06, limbs: 9, rise: 0.7, far: 'bare-shrub' },
  conical: { first: 0.16, leader: 0.94, limbs: 22, rise: 0.34, far: 'bare-tall' },
  fastigiate: { first: 0.06, leader: 0.93, limbs: 30, rise: 0.95, far: 'bare-tall' },
  pleached: { far: 'bare-tall' }, // `pleached` draws its own twigs
  'swamp-cypress': { first: 0.2, leader: 0.95, limbs: 30, rise: 0.1, steepest: 0.5, far: 'bare-tall' },
  magnolia: { first: 0.07, leader: 0.36, limbs: 15, rise: 0.3, steepest: 0.62, far: 'bare-round' },
  weeping: { first: 0.5, leader: 0.8, limbs: 12, rise: 0.12, far: 'bare-round' },
  spruce: { first: 0.12, leader: 0.94, limbs: 24, rise: 0.12, far: 'bare-tall' },
};
// The branches of a tree without its leaves. `wide` says how far the crown reaches at a height, from 0 to 1.
function bare(S, form, lod, wide, trunk) {
  const { first, leader, limbs, rise, steepest = 0.96, burr } = BARE[form],
    asp = ASP[form] || 2.5;
  if (lod) {
    // two or three upright pictures of the tree, crossing at the trunk
    const m = lod === 1 ? 3 : 2,
      turn = rnd() * 3;
    for (let i = 0; i < m; i++) {
      const a = turn + (i / m) * Math.PI;
      S.quad(V(0, 0, 0.5), V(Math.cos(a), Math.sin(a), 0), V(0, 0, 0.5), V(0, 0, 1), 6, 0.9);
    }
    return;
  }
  // worked out with heights in crown radii, so that angles are true, and squashed at the end
  const down = (p) => V(p.x, p.y, p.z / asp),
    spray = (p, d, size, q) => {
      const y = d.clone().normalize(),
        x = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5)
          .cross(y)
          .normalize(),
        n = V(y.x * 0.6, y.y * 0.6, 0.7).normalize(),
        c = p.clone().addScaledVector(y, size * 0.46);
      S.quad(
        down(c),
        down(x.multiplyScalar(size * 0.42)),
        down(y.clone().multiplyScalar(size * 0.5)),
        n,
        5,
        0.6 + 0.4 * (p.z / asp),
        q,
      );
    },
    branch = (from, dir, length, r, depth) => {
      const lift = V(0, 0, length * (0.08 + rnd() * 0.16)),
        mid = from
          .clone()
          .addScaledVector(dir, length * 0.5)
          .add(V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.8).multiplyScalar(length * 0.14)),
        end = from.clone().addScaledVector(dir, length).add(lift),
        on = end.clone().sub(mid).normalize();
      S.tube([down(from), down(mid), down(end)], r, r * 0.35, depth ? 3 : 4, 4);
      if (depth === 2) return spray(end.lerp(mid, 0.4), on, length * 1.5);
      spray(end.clone().lerp(mid, 0.15), on, Math.max(0.3, length * 0.62));
      const more = depth ? 1 : 3;
      for (let i = 0; i < more; i++) {
        const t = depth ? 0.6 : 0.3 + i * 0.27,
          p = t < 0.5 ? from.clone().lerp(mid, t * 2) : mid.clone().lerp(end, t * 2 - 1),
          d = dir
            .clone()
            .add(V(rnd() - 0.5, rnd() - 0.5, rnd() * 0.7 - 0.2).multiplyScalar(1.5))
            .normalize();
        branch(p, d, length * (0.55 - t * 0.2), r * 0.45, depth + 1);
      }
    };
  for (let i = 0; i < limbs; i++) {
    const t = (i + rnd() * 0.5) / limbs,
      a = i * 2.4 + rnd() * 0.5,
      z = first + (leader - first) * t,
      up = Math.min(0.96, rise + (steepest - rise) * t * t + (rnd() - 0.5) * 0.12),
      flat = Math.sqrt(1 - up * up),
      reach = wide(Math.min(0.97, z + 0.1)) * 0.86,
      length = Math.min(reach / Math.max(flat, 0.3), ((0.98 - z) * asp) / Math.max(up, 0.2)) * (0.8 + rnd() * 0.2);
    branch(
      V(0, 0, z * asp),
      V(Math.cos(a) * flat, Math.sin(a) * flat, up),
      length,
      Math.max(0.014, trunk * (leader > 0.8 ? 0.27 : 0.42) * (1 - t * 0.6)),
      0,
    );
  }
  // Common lime grows a thick burr of shoots where its limbs begin.
  if (burr)
    for (let i = 0; i < 26; i++) {
      const a = i * 2.4,
        d = V(Math.cos(a), Math.sin(a), 0.5 + rnd());
      spray(V(d.x * trunk * 0.7, d.y * trunk * 0.7, (first - 0.05 + rnd() * 0.13) * asp), d, 0.3 + rnd() * 0.14, 1.5);
    }
}
// A small tree whose shoots all hang from a low dome, as far as the ground. It has a trunk in the middle, which hardly shows.
function weeping(lod) {
  const S = new Shape(),
    dome = (r, a) => 0.93 - 0.34 * r * r + 0.05 * Math.sin(a * 3) * r,
    shoots = lod ? 40 : 170,
    pieces = lod ? 3 : 5,
    wide = lod ? 0.17 : 0.085;
  if (lod < 2) S.tube([V(0, 0, -0.04), V(0.05, 0.02, 0.45), V(0, 0, 0.86)], 0.06, 0.03, lod ? 4 : 7);
  bare(S, 'weeping', lod, () => 0.9, 0.06);
  if (lod === 2) {
    solid(
      S,
      [
        [0.08, 0.95],
        [0.45, 1],
        [0.8, 0.8],
        [0.96, 0.35],
      ],
      7,
    );
    return S;
  }
  for (let i = 0; i < shoots; i++) {
    const r = ((i + 0.5) / shoots) ** 0.4 * (0.93 + rnd() * 0.1),
      a = i * 2.4 + rnd() * 0.3,
      d = V(Math.cos(a), Math.sin(a), 0),
      top = dome(r, a) + rnd() * 0.05,
      foot = r > 0.72 ? 0.02 + rnd() * rnd() * 0.5 : top - 0.25, // those inside aren't seen, so they are short
      half = (top - foot) / pieces / 2;
    for (let k = 0; k < pieces; k++) {
      const z = top - half * (2 * k + 1),
        out = r * (1 + 0.05 * Math.sin(k + i)),
        turn = a + 1.57 + (rnd() - 0.5) * 1.4,
        lean = k === 0 ? 0.5 : 0.1;
      S.quad(
        V(d.x * out, d.y * out, z),
        V(Math.cos(turn) * wide, Math.sin(turn) * wide, 0),
        V(-d.x * half * lean, -d.y * half * lean, half * 1.35),
        V(d.x * 0.8, d.y * 0.8, 0.35 + 0.5 * (1 - r)).normalize(),
        1,
        Math.min(1, 0.45 + 0.6 * z) * (0.8 + rnd() * 0.2),
      );
    }
    // The top is closed over with sprays that lie flat.
    if (i % 2 === 0)
      S.quad(
        V(d.x * r, d.y * r, top),
        V(-d.y * wide * 1.5, d.x * wide * 1.5, 0),
        V(d.x * wide * 2.4, d.y * wide * 2.4, -0.9 * r * wide * 2.4),
        V(d.x * 0.4 * r, d.y * 0.4 * r, 0.9).normalize(),
        1,
        0.55 + rnd() * 0.35,
      );
  }
  return S;
}
// A dense dark column of upright sprays from the ground to a blunt top, as an Irish yew is.
function column(lod) {
  const S = new Shape(),
    wide = (z) => (z < 0.55 ? 0.8 + 0.2 * Math.sin((z / 0.55) * 1.57) : Math.sqrt(Math.max(0.03, 1 - ((z - 0.55) / 0.47) ** 2))),
    levels = [0, 0.18, 0.4, 0.6, 0.78, 0.9, 0.97];
  solid(
    S,
    levels.map((z) => [z, wide(z) * (lod === 2 ? 0.95 : 0.8)]),
    lod ? 6 : 9,
  );
  if (lod === 2) return S;
  const N = lod ? 60 : 260;
  for (let i = 0; i < N; i++) {
    const z = 0.02 + 0.94 * ((i + 0.5) / N),
      a = i * 2.4 + rnd() * 0.5,
      d = V(Math.cos(a), Math.sin(a), 0),
      r = wide(z) * (0.84 + rnd() * 0.12),
      turn = a + 1.57 + (rnd() - 0.5) * 0.9,
      w = (lod ? 0.42 : 0.25) * (0.8 + rnd() * 0.4);
    S.quad(
      V(d.x * r, d.y * r, z),
      V(Math.cos(turn) * w, Math.sin(turn) * w, 0),
      V(d.x * 0.05, d.y * 0.05, w * 0.36),
      V(d.x * 0.9, d.y * 0.9, 0.3).normalize(),
      1,
      Math.min(1, 0.55 + 0.4 * z) * (0.75 + rnd() * 0.25),
    );
  }
  return S;
}
// A monkey puzzle: ropes of stiff scales, in wheels one above the other on a bare straight trunk, that make a dome.
function monkeyPuzzle(lod) {
  const S = new Shape(),
    tiers = lod ? 8 : 13;
  S.tube([V(0, 0, -0.03), V(0, 0, 0.02), V(0, 0, 0.5), V(0, 0, 0.96)], 0.075, 0.03, lod ? 4 : 8);
  if (lod === 2) {
    for (const [r, z, size, many] of [
      [0.6, 0.42, 0.5, 5],
      [0.48, 0.67, 0.5, 4],
      [0, 0.88, 0.5, 1],
    ])
      for (let i = 0; i < many; i++) {
        const a = (i / many) * 6.283 + z * 9;
        S.puff(V(Math.cos(a) * r, Math.sin(a) * r, z), size, V(Math.cos(a) * r, Math.sin(a) * r, 0.7).normalize(), 0.5 + 0.5 * z);
      }
    return S;
  }
  for (let t = 0; t < tiers; t++) {
    const f = t / (tiers - 1),
      z = 0.28 + 0.67 * f,
      reach = 0.98 * Math.sqrt(Math.max(0.05, 1 - (Math.max(0, f - 0.15) / 0.9) ** 2)),
      many = lod ? 5 : 8 - Math.round(f * 3),
      rise = -0.32 + 0.75 * f; // the lowest hang and the highest reach up
    for (let i = 0; i < many; i++) {
      const a = ((i + rnd() * 0.4 + t * 0.41) / many) * 6.283,
        long = reach * (0.84 + rnd() * 0.2),
        out = V(Math.cos(a), Math.sin(a), 0),
        side = V(-out.y, out.x, 0),
        at = (q) => V(out.x * long * q, out.y * long * q, z + (long * (rise * q + 0.34 * q * q * q)) / 4), // the tip curls up
        roll = (rnd() - 0.5) * 1.1;
      for (const [from, to, wide, turn] of [
        [0, 0.62, 0.22, roll + 0.9],
        [0.36, 1.04, 0.36, roll],
      ]) {
        const p = at(from),
          q = at(to);
        S.quad(
          p.clone().lerp(q, 0.5),
          V(side.x * Math.cos(turn) * wide, side.y * Math.cos(turn) * wide, (Math.sin(turn) * wide) / 4),
          q.sub(p).multiplyScalar(0.5),
          V(out.x * 0.6, out.y * 0.6, 0.75).normalize(),
          1,
          Math.min(1, 0.3 + 0.35 * f + 0.45 * to),
        );
      }
    }
  }
  return S;
}
// A tree trained flat along wires, with its trunk bare and its leaves clipped into one long box with those beside it. It runs along
// local x, from -1 to 1, and is as thick as `deep` says.
function pleached(lod) {
  const S = new Shape(),
    foot = 0.46,
    deep = 0.3,
    many = [330, 90, 18][lod],
    size = [0.19, 0.32, 0.62][lod];
  S.tube([V(0, 0, -0.03), V(0.01, 0, 0.25), V(0, 0, 0.97)], 0.075, 0.035, lod ? 4 : 7);
  if (lod < 2)
    for (let i = 0; i < 5; i++)
      for (const d of [-1, 1]) S.quad(V(d * 0.5, 0, foot + 0.05 + i * 0.11), V(0.5, 0, 0), V(0, 0, 0.007), V(0, -1, 0.4), 0, 0.8);
  for (let i = 0; i < [60, 30, 12][lod]; i++) {
    const x = -0.95 + 1.9 * ((i * 0.618) % 1),
      z = foot + 0.05 + 0.11 * (i % 5),
      lean = (rnd() - 0.5) * 0.12,
      wide = lod ? 0.3 : 0.2;
    S.quad(V(x, (rnd() - 0.5) * deep, z + (i % 5 < 4 ? 0.06 : 0.02)), V(wide, (rnd() - 0.5) * wide, 0), V(lean, 0, i % 5 < 4 ? 0.075 : 0.035), V(0, i % 2 ? 0.7 : -0.7, 0.7), 5, 0.9);
  }
  for (let i = 0; i < many; i++) {
    const face = i % 10, // four in ten on each long side, one on top and one below
      x = -0.95 + 1.9 * ((i * 0.618) % 1),
      u = rnd(),
      z = face < 8 ? foot + 0.04 + (0.96 - foot - 0.04) * u : face === 8 ? 0.95 : foot + 0.05,
      side = i % 2 ? 1 : -1,
      y = face < 8 ? side * deep * (0.75 + rnd() * 0.2) : (rnd() * 2 - 1) * deep * 0.8,
      n = face < 8 ? V((rnd() - 0.5) * 0.5, side, 0.35) : V(0, 0, face === 8 ? 1 : -0.6);
    S.puff(V(x, y, z), size * (0.85 + rnd() * 0.3), n.normalize(), face === 9 ? 0.35 : 0.5 + (0.5 * (z - foot)) / (1 - foot));
  }
  return S;
}
// A cabbage palm: one bare trunk, often forked, with a ball of stiff leaves like swords at the end of each fork.
function palm(lod) {
  const S = new Shape(),
    heads = 1 + ((rnd() * 3) | 0),
    fork = 0.36 + rnd() * 0.12,
    many = [64, 26, 1][lod],
    first = rnd() * 6.283;
  S.tube([V(0, 0, -0.03), V(0.02, 0, 0.1), V(0, 0.02, fork)], 0.11, 0.08, lod ? 4 : 7);
  for (let h = 0; h < heads; h++) {
    const a = first + (h / heads) * 6.283,
      out = heads === 1 ? 0.04 : 0.42 + rnd() * 0.1,
      c = V(Math.cos(a) * out, Math.sin(a) * out, 0.79 - h * 0.07),
      long = heads === 1 ? 0.92 : 0.56;
    S.tube([V(0, 0.02, fork - 0.02), V(c.x * 0.7, c.y * 0.7, (fork + c.z) / 2), c], 0.075, 0.06, lod ? 3 : 6);
    if (lod === 2) {
      S.puff(c, long * 1.05, V(c.x, c.y, 0.8).normalize(), 0.8);
      continue;
    }
    for (let i = 0; i < many; i++) {
      const turn = i * 2.4,
        rise = 1 - (1.62 * (i + 0.5)) / many, // from straight up to hanging down
        flat = Math.sqrt(Math.max(0, 1 - rise * rise)),
        d = V(Math.cos(turn) * flat, Math.sin(turn) * flat, rise * 0.27),
        reach = long * (0.85 + rnd() * 0.2),
        wide = lod ? 0.2 : 0.12;
      S.quad(
        V(c.x + d.x * reach * 0.5, c.y + d.y * reach * 0.5, c.z + d.z * reach * 0.5),
        V(-Math.sin(turn) * wide, Math.cos(turn) * wide, 0),
        V(d.x * reach * 0.5, d.y * reach * 0.5, d.z * reach * 0.5),
        V(d.x * 0.7, d.y * 0.7, 0.55 + rise * 0.4).normalize(),
        1,
        Math.min(1, 0.68 + 0.32 * rise),
      );
    }
  }
  return S;
}
// A clump of bamboo: canes that rise close together and arch over on every side under the weight of their leaves, to the ground.
function bamboo(lod) {
  const S = new Shape(),
    canes = [46, 22, 7][lod],
    tufts = [8, 4, 2][lod],
    size = [0.17, 0.3, 0.55][lod];
  for (let i = 0; i < canes; i++) {
    const a = i * 2.4 + rnd() * 0.5,
      out = Math.sqrt((i + 0.5) / canes), // those outside lean furthest
      foot = 0.34 * out,
      reach = 0.2 + 0.52 * out * (0.8 + rnd() * 0.4),
      top = (1 - 0.3 * out * out) * (0.82 + rnd() * 0.2),
      at = (t) => V(Math.cos(a) * (foot + reach * t ** 2.2), Math.sin(a) * (foot + reach * t ** 2.2), top * (t - 0.2 * out * t ** 4));
    if (lod < 2) S.tube(lod ? [at(0), at(0.5), at(1)] : [at(0), at(0.3), at(0.6), at(0.82), at(1)], 0.014, 0.005, 3);
    for (let k = 0; k < tufts; k++) {
      const t = 0.26 + (0.76 * (k + rnd())) / tufts,
        p = at(t),
        turn = rnd() * 6.283,
        stray = 0.13 * (1.2 - t);
      p.x += Math.cos(turn) * stray;
      p.y += Math.sin(turn) * stray;
      S.puff(p, size * (0.8 + rnd() * 0.45), V(p.x, p.y, 0.25 + 0.6 * p.z).normalize(), Math.min(1, 0.28 + 0.34 * out + 0.42 * t));
    }
  }
  // leaves low down on the outside, or the clump stands on stilts
  for (let i = 0; i < [30, 14, 4][lod]; i++) {
    const a = i * 2.4,
      r = 0.45 + rnd() * 0.25;
    S.puff(V(Math.cos(a) * r, Math.sin(a) * r, 0.08 + rnd() * 0.2), size, V(Math.cos(a), Math.sin(a), 0.4).normalize(), 0.5);
  }
  return S;
}
function tree(form, lod) {
  if (form === 'monkey-puzzle') return monkeyPuzzle(lod);
  if (form === 'pleached') return pleached(lod);
  if (form === 'palm') return palm(lod);
  if (form === 'bamboo') return bamboo(lod);
  if (form === 'weeping') return weeping(lod);
  if (form === 'column') return column(lod);
  const S = new Shape(),
    asp = ASP[form] || 2.5;
  if (form === 'spruce' || form === 'cedar') {
    const flat = form === 'cedar',
      tiers = flat ? 6 : 11,
      r0 = flat ? 0.11 : 0.05;
    if (lod < 2) S.tube([V(0, 0, -0.03), V(0.01, 0, 0.4), V(0, 0.01, 0.97)], r0, 0.012, lod ? 4 : 6);
    if (lod < 2)
      for (let t = 0; t < tiers; t++) {
        const f = t / (tiers - 1),
          z = flat ? 0.3 + 0.62 * f : 0.1 + 0.84 * f,
          R = flat ? 1 - 0.55 * f * f : (1 - f) * 0.95 + 0.06,
          m = lod ? (flat ? 5 : 4) : flat ? 9 : 8;
        for (let i = 0; i < m; i++) {
          const a = ((i + rnd() * 0.7 + t * 0.37) / m) * 6.283,
            d = V(Math.cos(a), Math.sin(a), 0),
            s = V(-d.y, d.x, 0),
            len = R * (0.8 + rnd() * 0.3),
            w = lod ? 0.52 : 0.38,
            dz = flat ? 0.02 + rnd() * 0.03 : -0.05 - 0.05 * (1 - f);
          const c = V((d.x * len) / 2, (d.y * len) / 2, z + dz / 2 + (rnd() - 0.5) * 0.03),
            n = V(d.x * 0.55, d.y * 0.55, 0.8).normalize();
          S.quad(
            c,
            s.multiplyScalar(-w * (flat ? 1 : 0.55 + R * 0.45)),
            V((d.x * len) / 2, (d.y * len) / 2, dz / 2),
            n,
            1,
            0.55 + 0.45 * f + rnd() * 0.1,
          );
          if (!flat && !lod)
            S.quad(V(c.x, c.y, c.z - 0.02), V(0, 0, -0.05), V((d.x * len) / 2, (d.y * len) / 2, dz / 2), n, 1, 0.5 + 0.4 * f);
        }
      }
    else
      solid(
        S,
        flat
          ? [
              [0.32, 0.78],
              [0.5, 1],
              [0.74, 0.82],
              [0.95, 0.3],
            ]
          : [
              [0.08, 0.92],
              [0.35, 0.68],
              [0.68, 0.34],
              [0.99, 0.02],
            ],
        6,
      );
    if (!flat) bare(S, form, lod, (z) => (1 - z) * 0.95 + 0.06, r0);
    return S;
  }
  const B = CROWN[form](),
    low = Math.min(...B.map((b) => b[2] - b[4])),
    woody = !['shrub', 'yew', 'evergreen'].includes(form),
    wide = (z) =>
      Math.max(
        0.12,
        ...B.map((b) => {
          const t = (z - b[2]) / b[4];
          return Math.abs(t) < 1 ? Math.hypot(b[0], b[1]) + b[3] * Math.sqrt(1 - t * t) : 0;
        }),
      ),
    girth = { dome: 0.095, candles: 0.095, airy: 0.07, wood: 0.06, goblet: 0.09, willow: 0.1, birch: 0.055, open: 0.075, pine: 0.06, round: 0.085, spreading: 0.1, lime: 0.1, shrub: 0.05, pollard: 0.12, fir: 0.06, 'evergreen-dome': 0.1, conical: 0.065, fastigiate: 0.13, redwood: 0.2, 'coast-redwood': 0.11, 'swamp-cypress': 0.11, magnolia: 0.06 }[form];
  if (BARE[form]) bare(S, form, lod, wide, girth);
  const fork = form === 'willow' ? 0.36 : low; // where its limbs begin
  if (lod < 2 && woody) {
    const r = girth,
      bend = (rnd() - 0.5) * (form === 'open' ? 0.3 : 0.08),
      knobbly = form === 'pollard',
      top = V(bend, bend * 0.6, fork + (knobbly ? 0.08 : 0.22));
    const up = [V(bend * 0.4, 0, fork * 0.6), top, V(bend * 1.4, bend, 0.82)],
      thin = r * (knobbly ? 0.55 : 0.22);
    if (lod) S.tube([V(0, 0, -0.04), ...up], r, thin, 4);
    else S.tube([V(0, 0, -0.04), V(0, 0, fork * 0.04), V(0, 0, fork * 0.12), V(bend * 0.1, 0, fork * 0.28), ...up], r, thin, 9, 0, 3);
    if (!lod && !['redwood', 'coast-redwood', 'swamp-cypress', 'conical'].includes(form)) // these have one straight trunk
      for (const b of B.slice(1)) {
        const s = V(bend * 0.6, 0, fork * (0.75 + rnd() * 0.3) + 0.02);
        S.tube(
          [s, V(((s.x + b[0]) / 2) * 0.8, ((s.y + b[1]) / 2) * 0.8, (s.z + b[2]) / 2 + 0.02), V(b[0], b[1], b[2] + 0.03)],
          r * (knobbly ? 0.62 : 0.42),
          r * (knobbly ? 0.4 : 0.08),
          4,
        );
      }
  }
  if (lod === 2) {
    if (['pine', 'fir', 'wood', 'redwood', 'coast-redwood', 'swamp-cypress'].includes(form)) S.tube([V(0, 0, -0.03), V(0, 0, low + 0.1)], 0.06, 0.05, 3);
    if (TALLER[form])
      for (let z = low, w; z < 0.97; z += (w / asp) * 0.95) {
        w = Math.max(0.16, wide(z) * 1.05);
        S.puff(V((rnd() - 0.5) * 0.2 * w, (rnd() - 0.5) * 0.2 * w, z + (w / asp) * 0.75), w * 1.12, V(0, 0, 0.5 + z).normalize(), 0.5 + 0.35 * z);
      }
    else puffs(S, B, low, asp, form, 2);
    return S;
  }
  // Some evergreens are so dense that no light comes through, so they have a dark middle behind their leaves.
  const dense = ['yew', 'evergreen', 'fir', 'evergreen-dome', 'redwood'].includes(form);
  if (dense)
    solid(
      S,
      [woody ? low + 0.04 : 0.02, 0.3, 0.62, 0.88].map((z) => [z, wide(Math.max(z, low + 0.04)) * (z > 0.8 ? 0.3 : 0.5)]),
      8,
    );
  puffs(S, B, low, asp, form, lod);
  if (form === 'candles') candles(S, B, low, lod ? 90 : 230);
  return S;
}
// Flowers that stand up from the outside of a crown. When it isn't in flower they are drawn as leaves.
function candles(S, B, low, many) {
  const inside = (c, b) => Math.hypot((c.x - b[0]) / b[3], (c.y - b[1]) / b[3], (c.z - b[2]) / b[4]) < 0.93;
  for (let i = 0, put = 0; put < many && i < many * 6; i++) {
    const b = B[i % B.length],
      d = dirUp(0.6),
      c = V(b[0] + d.x * b[3] * 0.96, b[1] + d.y * b[3] * 0.96, b[2] + d.z * b[4] * 0.96);
    if (B.some((other) => other !== b && inside(c, other))) continue;
    put++;
    const turn = rnd() * 3.14;
    for (const a of [turn, turn + 1.57])
      S.quad(c, V(Math.cos(a) * 0.024, Math.sin(a) * 0.024, 0), V(0, 0, 0.024), V(d.x, d.y, 0.7).normalize(), 3, 0.7 + (0.3 * (c.z - low)) / (1 - low));
  }
}
// The leaves of a crown, in tufts all over its blobs.
const MANY = [420, 80, 11],
  LARGE = [0.165, 0.33, 0.62],
  TALLER = { fastigiate: [2.2, 1.6], redwood: [2.2, 1.35], 'coast-redwood': [2, 1.25], 'swamp-cypress': [1.5, 1] }; // crowns many times higher than wide need more and larger tufts
function puffs(S, B, low, asp, form, lod) {
  const [more, larger] = TALLER[form] ?? [1, 1],
    area = B.map((b) => b[3] * (b[3] + b[4] * asp)),
    all = area.reduce((a, b) => a + b),
    N = MANY[lod] * (form === 'yew' || form === 'evergreen' || form === 'fir' ? 1.2 : 1) * more,
    size = LARGE[lod] * (form === 'pine' ? 0.85 : 1) * larger;
  B.forEach((b, i) => {
    // far away, one tuft for each of the larger blobs
    const m = lod === 2 ? +(B.length <= N || i % Math.ceil(B.length / N) === 0) : Math.max(1, Math.round((N * area[i]) / all));
    for (let k = 0; k < m; k++) {
      const d = lod === 2 ? V(0, 0, 0) : dirUp(0.8),
        q = 0.62 + rnd() * 0.3,
        c = V(b[0] + d.x * b[3] * q, b[1] + d.y * b[3] * q, b[2] + d.z * b[4] * q),
        up = (c.z - low) / (1 - low), // 0 at the bottom of the crown, 1 at the top
        n = V(c.x, c.y, (up - 0.42) * 1.5)
          .normalize()
          .addScaledVector(d, 0.55)
          .add(V(0, 0, 0.12))
          .normalize(),
        // Leaves inside the crown and low down get less light than those outside
        out = Math.min(1, Math.hypot(c.x, c.y, (up - 0.45) * 1.7)),
        ao = lod === 2 ? 0.62 + 0.38 * up : 0.3 + 0.5 * out * out + 0.3 * up * (0.5 + 0.5 * d.z);
      if (lod < 2 && form === 'willow' && c.z < 0.78) {
        // its thin branches hang straight down
        const s = size * (0.8 + rnd() * 0.45);
        S.quad(c, V(-c.y, c.x, 0).normalize().multiplyScalar(0.6 * s), V(d.x * 0.1 * s, d.y * 0.1 * s, (-1.7 * s) / asp), n, 1, Math.min(1, ao));
      } else S.puff(c, (lod === 2 ? Math.max(b[3], size * 0.8) * 1.15 : size) * (0.75 + rnd() * 0.5), n, Math.min(1, ao));
    }
  });
}
function solid(S, prof, sides) {
  // distant crowns: a lumpy closed shell
  const b = S.p.length / 3,
    m = prof.length;
  prof.forEach(([z, r], i) => {
    for (let s = 0; s <= sides; s++) {
      const a = (s / sides) * 6.283 + i * 0.5,
        w = s === sides ? 0 : s,
        j = 1 + 0.16 * Math.sin(w * 2.4 + i * 1.7);
      S.p.push(Math.cos(a) * r * j, Math.sin(a) * r * j, z);
      const n = V(Math.cos(a), Math.sin(a), i === 0 ? -0.3 : i === m - 1 ? 1.6 : 0.35 + 0.3 * i).normalize();
      S.n.push(n.x, n.y, n.z);
      S.uv.push((s / sides) * 2, (i / (m - 1)) * 1.2);
      S.k.push(2, 0.5 + (0.5 * i) / (m - 1), 0.5 + 0.4 * Math.sin(w * 3.1 + i));
    }
  });
  for (let i = 0; i < m - 1; i++)
    for (let s = 0; s < sides; s++) {
      const q = b + i * (sides + 1) + s;
      S.ix.push(q, q + 1, q + sides + 2, q, q + sides + 2, q + sides + 1);
    }
  const t = S.p.length / 3;
  S.p.push(0, 0, Math.min(1, prof[m - 1][0] + 0.05));
  S.n.push(0, 0, 1);
  S.uv.push(1, 1.5);
  S.k.push(2, 1, 0.5);
  for (let s = 0; s < sides; s++) S.ix.push(b + (m - 1) * (sides + 1) + s, b + (m - 1) * (sides + 1) + s + 1, t);
}
function herb(form, lod) {
  const S = new Shape(),
    up = V(0, 0, 1),
    few = lod > 0;
  const blade = (a, r, w, h, lean, kind, ao = 0.9, z0 = 0) => {
    const d = V(Math.cos(a), Math.sin(a), 0),
      s = V(-d.y, d.x, 0);
    S.quad(
      V(d.x * (r + lean / 2), d.y * (r + lean / 2), z0 + h / 2),
      s.multiplyScalar(w),
      V((d.x * lean) / 2, (d.y * lean) / 2, h / 2),
      V(d.x * 0.5, d.y * 0.5, 0.85).normalize(),
      kind,
      ao,
    );
  };
  const fluff = (n, zc, rz, s, kind = 1) => {
    for (let i = 0; i < n; i++) {
      const d = dirUp(0.6),
        c = V(d.x * 0.68, d.y * 0.68, zc + d.z * rz),
        a = rnd() * 3.14,
        x = V(Math.cos(a), Math.sin(a), 0);
      S.quad(
        c,
        x.clone().multiplyScalar(s),
        V(-x.y * s * 0.5, x.x * s * 0.5, s * 0.8),
        V(d.x * 0.6, d.y * 0.6, 0.8).normalize(),
        kind,
        0.5 + 0.5 * Math.max(0, c.z),
      );
    }
  };
  if (form === 'mound' || form === 'mat') {
    fluff(few ? 6 : 14, 0.42, 0.38, few ? 0.7 : 0.5);
    fluff(few ? 3 : 7, 0.72, 0.22, 0.42, 3);
  } else if (form === 'spike') {
    for (let i = 0; i < (few ? 3 : 6); i++) blade(i * 1.05 + rnd(), 0.1, 0.55, 0.55, 0.5, 1, 0.7);
    for (let i = 0; i < (few ? 2 : 4); i++) blade(i * 0.8 + rnd(), 0, 0.55, 0.62, 0.1, 3, 1, 0.38);
  } else if (form === 'daisy') {
    for (let i = 0; i < (few ? 3 : 6); i++) blade(i * 1.05 + rnd(), 0.05, 0.62, 0.72, 0.45, 1, 0.65);
    fluff(few ? 3 : 7, 0.82, 0.14, 0.5, 3);
  } else if (form === 'grass' || form === 'reed')
    for (let i = 0; i < (few ? 2 : 5); i++) blade(i * 1.257 + rnd(), 0, 0.8, 1, few ? 0.08 : 0.25, 1, 0.95);
  else if (form === 'rosette')
    for (let i = 0; i < (few ? 5 : 11); i++)
      blade(i * 2.4, 0.02, 0.42 - i * 0.012, 0.55 + i * 0.04, 0.85 - i * 0.06, 1, 0.55 + i * 0.04);
  else if (form === 'bigleaf')
    for (let i = 0; i < (few ? 5 : 11); i++) {
      const a = i * 2.4 + rnd() * 0.3,
        r = 0.3 + rnd() * 0.6,
        d = V(Math.cos(a), Math.sin(a), 0),
        z = 0.95 - r * 0.45 + (rnd() - 0.5) * 0.15;
      if (!few) S.tube([V(d.x * 0.05, d.y * 0.05, 0), V(d.x * r * 0.7, d.y * r * 0.7, z - 0.1)], 0.045, 0.03, 3);
      S.quad(
        V(d.x * r, d.y * r, z),
        V(-d.y * 0.44, d.x * 0.44, 0),
        V(d.x * 0.44, d.y * 0.44, -0.1),
        V(d.x * 0.3, d.y * 0.3, 0.95).normalize(),
        1,
        0.75 + rnd() * 0.3,
      );
    }
  else if (form === 'upright') for (let i = 0; i < (few ? 3 : 7); i++) blade(i * 2.4, 0, 0.38, 0.95, 0.45, i > 4 ? 3 : 1, 0.8);
  else if (form === 'climber') {
    if (!few) for (const x of [-0.6, 0.6]) S.tube([V(x, 0.1, 0), V(x * 0.4, 0, 1.02)], 0.05, 0.04, 3);
    for (let i = 0; i < (few ? 5 : 16); i++) {
      const z = 0.1 + 0.85 * rnd(),
        a = rnd() * 3.14,
        s = few ? 0.7 : 0.42;
      S.quad(
        V((rnd() - 0.5) * 1.5, (rnd() - 0.5) * 0.5, z),
        V(Math.cos(a) * s, Math.sin(a) * s, 0),
        V(0, 0, s * 0.45),
        V(0, rnd() < 0.5 ? -0.7 : 0.7, 0.7),
        1 + 2 * (rnd() < 0.25),
        0.6 + 0.4 * z,
      );
    }
  } else if (form === 'fan' || form === 'cordon') {
    // trained flat against a wall or wires, along local x
    const fan = form === 'fan';
    if (!few) {
      S.tube([V(0, 0.06, -0.03), V(0, 0.06, fan ? 0.3 : 0.95)], 0.035, 0.02, 4);
      for (let i = 0; i < 7; i++)
        if (fan) {
          const a = (i - 3) * 0.42;
          S.tube([V(0, 0.06, 0.22), V(Math.sin(a) * 0.85, 0.08, 0.22 + Math.cos(a) * 0.72)], 0.02, 0.008, 3);
        } else if (i < 4) {
          for (const d of [-1, 1]) S.tube([V(0, 0.06, 0.3 + i * 0.2), V(d * 0.92, 0.07, 0.32 + i * 0.2)], 0.018, 0.008, 3);
        }
    }
    for (let i = 0; i < (few ? 7 : 24); i++) {
      const a = (rnd() - 0.5) * 2.7,
        r = 0.3 + 0.62 * Math.sqrt(rnd()),
        x = fan ? Math.sin(a) * r : (rnd() - 0.5) * 1.8,
        z = fan ? 0.2 + Math.abs(Math.cos(a)) * r * 0.82 : 0.22 + 0.22 * ((rnd() * 3.6) | 0) + rnd() * 0.06,
        s = few ? 0.34 : 0.17;
      S.quad(
        V(x, 0.1 + rnd() * 0.1, z),
        V(s, 0.05, 0),
        V(0, 0.04, s * 0.75),
        V((rnd() - 0.5) * 0.6, 0.6, 0.6).normalize(),
        i % 4 ? 1 : 3,
        0.8 + rnd() * 0.2,
      );
    }
  }
  return S;
}
const VS = `precision highp float; precision highp int;
in vec3 aN,aK; in vec2 aUv,aS; in vec4 i0,i1; uniform sampler2D uPal; uniform float uS0,uS1,uMix,uFar;
out vec2 vUv; out vec3 vC; flat out float vCell; out float vSoft; out vec3 vP; out float vSolid;
${GLSL}
vec4 pal(float t,float r){ return texelFetch(uPal,ivec2(int(t+.5),int(r+.5)),0); }
void main(){
  float ty=i1.z, q=i1.w, kd=aK.x; float s=(uMix>q*.85+.07)?uS1:uS0;                       // plants change season one by one
  float c=cos(i0.w), sn=sin(i0.w); vec3 p=position; vec4 leaf=pal(ty,s), fl=pal(ty,4.+s), bark=pal(ty,8.), meta=pal(ty,9.);
  float cell=meta.r*255., woody=meta.g; bool naked=meta.a<.99&&leaf.a<.5; float rr=fract(aK.z*7.31+q*3.7); vec3 col; vSolid=0.;
  if(kd>3.5){ col=kd<4.5?bark.rgb:mix(bark.rgb,vec3(.31,.245,.19),kd<5.5?.6:.78)*.95; cell=kd<4.5?5.:kd<5.5?12.:meta.a*255.; if(aK.z>1.) col=vec3(.31,.205,.15); if(!naked) p*=0.; }
  else if(naked&&kd>.5&&(kd>1.5||rr>=fl.a*.75)) p*=0.;
  else if(leaf.a<.5&&woody>.1&&woody<.4) p*=0.; // a bulb, below ground
  else if(kd<.5){ cell=5.; col=bark.rgb; if(woody<.5&&leaf.a<.5) p*=.02; }
  else { bool flower=(kd>2.5? rr<fl.a : (kd<1.5&&woody>.95&&rr<fl.a*.75));
    if(leaf.a<.5&&!flower){ if(woody>.5){ cell=4.; col=mix(bark.rgb*1.05,vec3(.45,.375,.33),.7); if(kd>1.5&&kd<2.5) cell=4.; } else { col=vec3(.42,.35,.25); p.z*=.12; p.xy*=.5; } }
    else { col=leaf.rgb; if(woody>.5&&s>1.5&&s<2.5){ vec4 su=pal(ty,1.); float w=fract(q*5.31); col=mix(col,su.rgb,w>.62?.62:w*.35); col=mix(col,vec3(.50,.28,.15),fract(q*9.7)*.35*step(.3,distance(su.rgb,leaf.rgb))); } if(flower){ col=fl.rgb; cell=meta.b*255.; } else if(kd>2.5) p=mix(p,vec3(p.xy,p.z*.8),1.); }
    if(kd>1.5&&kd<2.5) vSolid=leaf.a<.5?0.:1.; }
  if(woody<.5&&kd>.5) p.z*=1.-(.4+.25*uDeepSnow)*uSnow; // it weighs flowers and grasses down
  col*=mix(vec3(.84,.88,.80),vec3(1.14,1.10,1.12),fract(q*13.7))*(.92+.16*fract(aK.z*5.1));
  vec3 w=vec3((p.x*c-p.y*sn)*i1.x,(p.x*sn+p.y*c)*i1.x,p.z*i1.y)+i0.xyz; vec3 n=normalize(vec3(aN.x*c-aN.y*sn,aN.x*sn+aN.y*c,aN.z));
  if(aS.x!=0.&&dot(p,p)>0.){ mat4 m=projectionMatrix*modelViewMatrix; vec3 across=normalize(vec3(m[0][0],m[1][0],m[2][0])), up=normalize(vec3(m[0][1],m[1][1],m[2][1])), at=(across*aS.x+up*aS.y);
    float big=min(i1.x,i1.y*.62); w+=at*big; n=normalize(n+at/length(aS)*.55); }
  float d=dot(n,uSun), wrap=max(0.,(d+.42)/1.42); vec3 v=normalize(uEye-w); float back=pow(max(0.,dot(-v,uSun)),3.)*.28*(kd>.5?1.:0.);
  vC=col*(uSunCol*(wrap*.92+back)*(.35+.65*aK.y)+uSky*(.34+.40*aK.y)*(.72+.28*n.z)+(aS.x!=0.?vec3(.10,.11,.06)+uSunCol*(.17*max(0.,d)+.08*max(0.,n.z)):vec3(0.))); 
  float snow=uSnow*(1.+.2*uDeepSnow)*(kd>3.5?.10+.34*max(0.,n.z):kd<.5?.08+.3*max(0.,n.z):woody<.5?.8:leaf.a<.5?.28:(.10+.66*smoothstep(-.1,.95,n.z))*(.4+.6*aK.y)); // more on top of a crown than in it
  vC=mix(vC,snowLit(n,.35+.65*aK.y)*.9,min(snow,.9)); vUv=aUv; vCell=cell; vP=w; vSoft=kd>3.5?(kd<4.5?0.:kd):kd;
  float dist=distance(w,uEye); if(dist>uFar*(.86+.14*q)||(woody>.5&&distance(i0.xyz+vec3(0.,0.,i1.y*.6),uEye)<i1.x*1.1+i1.y*.32)) w=vec3(0.,0.,-9e3);
  gl_Position=projectionMatrix*modelViewMatrix*vec4(w,1.);
}`;
const FS = `precision highp float; precision highp sampler2DArray; uniform sampler2DArray uLeaf; in vec2 vUv; in vec3 vC,vP; flat in float vCell; in float vSoft,vSolid; out vec4 o;
${GLSL}
void main(){ vec4 t=texture(uLeaf,vec3(vUv,vCell)); float l=dot(t.rgb,vec3(.333));
  if(vSolid>.5){ l=mix(.55,l,t.a); t.a=1.; } else if(vSoft>.5&&vSoft<4.5){ vec2 g=fwidth(vUv)*256.; float m=max(0.,log2(max(g.x,g.y))); t.a*=1.+m*(abs(vCell-4.)<.5?.10:.32); l/=max(.35,min(1.,t.a)); l=min(l,.95); }
  float a=1.; if(vSoft>4.5){ a=t.a*(vSoft>5.5?1.3:1.); if(a<.1) discard; l=.32+l/max(a,.3)*.3; } else if(t.a<.42) discard; o=vec4(haze(vC*(.42+l*.86),vP),a); }`;
// Textures in the order paint.js draws them, and seasons in the order the page lists them.
const LEAVES = [
    'broad',
    'fine',
    'tuft',
    'spray',
    'twig',
    'bark',
    'blossom',
    'big',
    'daisy',
    'spire',
    'blade',
    'veg',
    'twigs',
    'bare-tall',
    'bare-round',
    'bare-shrub',
    'sward',
    'crown',
    'crown-fine',
    'ropes',
    'candle',
    'bamboo',
  ],
  SEASONS = ['spring', 'summer', 'autumn', 'winter'],
  LEAF = Object.fromEntries(LEAVES.map((name, i) => [name, i])),
  BARK = '#6a5a48';
export async function loadPlants(opt, library) {
  const J = await json('landscape/plants.json'),
    types = J.kinds.map((id) => ({ id, ...library[id] })),
    n = J.n,
    step = J.step || 0.1, // metres. A landscape made before 2027 doesn't say
    x = unpack(J.x, Uint16Array),
    y = unpack(J.y, Uint16Array),
    h = unpack(J.h, Uint16Array),
    r = unpack(J.r, Uint16Array),
    kind = unpack(J.kind, Uint8Array),
    basis = unpack(J.basis, Uint8Array),
    rot = unpack(J.rot, Uint8Array),
    look = new Uint8Array(n), // which colours each has. Its kind, unless that isn't recorded
    each = { x, y, h, r, kind, basis, rot, look },
    runs = varied(J, each, reshape(J, each, unpack(J.runs, Int32Array)), types.length),
    looks = [...types, ...LOOKS];
  looks.push(...coloured(each, types, looks.length));
  const NT = looks.length,
    pal = new Uint8Array(NT * 10 * 4),
    put = (t, row, c, a) => {
      const i = (row * NT + t) * 4;
      if (c) for (let k = 0; k < 3; k++) pal[i + k] = parseInt(c.slice(1 + k * 2, 3 + k * 2), 16);
      pal[i + 3] = a;
    };
  looks.forEach((t, i) => {
    SEASONS.forEach((name, s) => put(i, s, t.colours[name], t.colours[name] ? 255 : 0));
    const f = t.flower,
      peak = f && SEASONS.indexOf(f.season); // a bulb is only in flower for one season
    for (let s = 0; s < 4; s++) {
      const k = !f
        ? 0
        : s === peak
          ? f.amount
          : Math.abs(s - peak) === 1 && s < 3 && !['tree', 'fruit', 'bulb'].includes(t.group)
            ? f.amount * 0.35
            : 0;
      put(i, 4 + s, f ? f.colour : null, k * 255);
    }
    put(i, 8, t.bark || BARK, 255);
    const m = (9 * NT + i) * 4,
      tall = TREES.includes(t.form);
    pal[m] = LEAF[(tall && { broad: 'crown', fine: 'crown-fine' }[t.leaf]) || t.leaf];
    // a tree in flower has whole tufts of blossom, unless it has candles
    pal[m + 1] = t.form === 'candles' ? 235 : tall || t.form === 'fan' || t.form === 'cordon' || t.id === 'raspberry' ? 255 : t.group === 'bulb' ? 64 : 0;
    pal[m + 2] =
      t.form === 'candles'
        ? LEAF.candle
        : t.form === 'spike' || t.leaf === 'spire'
        ? t.id === 'echinops'
          ? LEAF.blossom
          : LEAF.spire
        : t.leaf === 'daisy'
          ? LEAF.daisy
          : LEAF.blossom;
    pal[m + 3] = BARE[t.form] ? LEAF[BARE[t.form].far] : 255; // which picture of a bare tree, if it has one
  });
  const PT = new THREE.DataTexture(pal, NT, 10);
  PT.needsUpdate = true;
  // instance data: position, turn | spread, height, type, random
  const A = new Float32Array(n * 4),
    B = new Float32Array(n * 4);
  reseed(4242);
  for (let i = 0; i < n; i++) {
    const gx = J.west + x[i] * step,
      gy = J.south + y[i] * step,
      [u, v] = toFlat(gx, gy);
    A[i * 4] = u;
    A[i * 4 + 1] = v;
    A[i * 4 + 2] = elevGrid(gx, gy);
    A[i * 4 + 3] = (rot[i] / 255) * 6.28318;
    B[i * 4] = r[i] / 40;
    B[i * 4 + 1] = h[i] / 20;
    B[i * 4 + 2] = look[i];
    B[i * 4 + 3] = rnd();
  }
  const mat = new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3,
    vertexShader: VS,
    fragmentShader: FS,
    side: THREE.DoubleSide,
    alphaToCoverage: true, // so that thin twigs fade with distance instead of breaking up
    uniforms: { ...U, uPal: { value: PT }, uLeaf: { value: leaves(opt.leafSize) }, uFar: { value: opt.far } },
  });
  const group = new THREE.Group(),
    NF = J.forms.length,
    slots = [];
  for (let f = 0; f < NF; f++)
    for (let v = 0; v < 3; v++) {
      reseed(100 + f * 31 + v * 7);
      const ls = TREES.includes(J.forms[f]) ? [0, 1, 2] : [0, 1];
      for (const l of ls) {
        reseed(100 + f * 31 + v * 7);
        slots.push({ f, v, l, geo: (TREES.includes(J.forms[f]) ? tree : herb)(J.forms[f], l).geo(), n: 0, cap: 0 });
      }
    }
  const slot = new Map(slots.map((s) => [(s.f * 3 + s.v) * 3 + s.l, s]));
  for (const s of slots) {
    s.mesh = new THREE.Mesh(s.geo, mat);
    s.mesh.frustumCulled = false;
    s.mesh.visible = false;
    s.mesh.renderOrder = 2;
    group.add(s.mesh);
    s.tris = s.geo.index.count / 3;
  }
  const grow = (s, want) => {
    if (want <= s.cap) return;
    s.cap = Math.ceil(want * 1.4) + 64;
    s.a = new Float32Array(s.cap * 4);
    s.b = new Float32Array(s.cap * 4);
    s.geo.dispose();
    for (const [k, arr] of [
      ['i0', s.a],
      ['i1', s.b],
    ]) {
      const at = new THREE.InstancedBufferAttribute(arr, 4);
      at.setUsage(THREE.DynamicDrawUsage);
      s.geo.setAttribute(k, at);
    }
  };
  // cells: 64 m squares, runs of plants of one form inside each
  const NR = runs.length / 4,
    cells = new Map();
  for (let i = 0; i < NR; i++) {
    const c = runs[i * 4];
    let q = cells.get(c);
    if (!q) cells.set(c, (q = { c, runs: [], z0: 1e9, z1: -1e9 }));
    q.runs.push(i);
  }
  for (const q of cells.values()) {
    const [u, v] = toFlat(J.west + ((q.c % J.cols) + 0.5) * J.cell, J.south + (((q.c / J.cols) | 0) + 0.5) * J.cell);
    q.u = u;
    q.v = v;
    for (const i of q.runs)
      for (let k = runs[i * 4 + 2], e = k + runs[i * 4 + 3]; k < e; k++) {
        q.z0 = Math.min(q.z0, A[k * 4 + 2]);
        q.z1 = Math.max(q.z1, A[k * 4 + 2] + B[k * 4 + 1]);
      }
  }
  const list = [...cells.values()],
    R = J.cell * 0.5 * 1.42 + 8,
    left = new Map(); // plants that aren't shown, and how high they stand
  plants = {
    group,
    types,
    n,
    A,
    B,
    basis,
    count: 0,
    tris: 0,
    visible: true,
    opt,
    mat,
    rehearse() {
      // one plant of every shape, for the first drawing
      for (const s of slots) {
        grow(s, 1);
        s.a.set(A.subarray(0, 4));
        s.b.set(B.subarray(0, 4));
        s.geo.instanceCount = 1;
        s.mesh.visible = true;
      }
    },
    // Takes the plants for which `inWay` is true off the map, or with nothing puts them all back.
    leaveOut(inWay) {
      for (const [i, z] of left) A[i * 4 + 2] = z;
      left.clear();
      if (inWay)
        for (let i = 0; i < n; i++)
          if (inWay(A[i * 4], A[i * 4 + 1])) {
            left.set(i, A[i * 4 + 2]);
            A[i * 4 + 2] = -9e3;
          }
      this.changed = true;
    },
    update(planes, eye) {
      // choose what to draw and how finely
      for (const s of slots) s.n = 0;
      const want = new Map(),
        take = [];
      for (const q of list) {
        const zc = (q.z0 + q.z1) / 2,
          rad = R + (q.z1 - q.z0) / 2,
          d = Math.hypot(q.u - eye[0], q.v - eye[1], zc - eye[2]);
        if (d - rad > opt.far) continue;
        let out = false;
        for (const p of planes)
          if (p[0] * q.u + p[1] * q.v + p[2] * zc + p[3] < -rad) {
            out = true;
            break;
          }
        if (out) continue;
        const e = d - rad * 0.6,
          l = e < opt.near ? 0 : e < opt.mid ? 1 : 2;
        for (const i of q.runs) {
          const fv = runs[i * 4 + 1],
            f = (fv / 3) | 0;
          if (!TREES.includes(J.forms[f]) && e > opt.herb) continue;
          const L_ = !TREES.includes(J.forms[f]) ? (e < opt.near * 1.1 ? 0 : 1) : l,
            k = fv * 3 + L_;
          take.push(k, i);
          want.set(k, (want.get(k) || 0) + runs[i * 4 + 3]);
        }
      }
      for (const [k, w] of want) grow(slot.get(k), w);
      for (let j = 0; j < take.length; j += 2) {
        const s = slot.get(take[j]),
          i = take[j + 1],
          a = runs[i * 4 + 2],
          m = runs[i * 4 + 3];
        s.a.set(A.subarray(a * 4, (a + m) * 4), s.n * 4);
        s.b.set(B.subarray(a * 4, (a + m) * 4), s.n * 4);
        s.n += m;
      }
      this.count = this.tris = 0;
      for (const s of slots) {
        s.mesh.visible = s.n > 0;
        if (!s.n) continue;
        s.geo.instanceCount = s.n;
        for (const k of ['i0', 'i1']) {
          const t = s.geo.attributes[k];
          t.clearUpdateRanges();
          t.addUpdateRange(0, s.n * 4);
          t.needsUpdate = true;
        }
        this.count += s.n;
        this.tris += s.n * s.tris;
      }
    },
    pick(o, d, max) {
      let best = max,
        hit = -1;
      for (const q of list) {
        const t = (q.u - o[0]) * d[0] + (q.v - o[1]) * d[1] + ((q.z0 + q.z1) / 2 - o[2]) * d[2];
        if (t < -R || t - R > best) continue;
        const dx = o[0] + d[0] * t - q.u,
          dy = o[1] + d[1] * t - q.v,
          dz = o[2] + d[2] * t - (q.z0 + q.z1) / 2;
        if (dx * dx + dy * dy + dz * dz > (R + 12) ** 2) continue;
        for (const i of q.runs)
          for (let k = runs[i * 4 + 2], e = k + runs[i * 4 + 3]; k < e; k++) {
            // squashed-sphere test
            const r_ = B[k * 4] * 0.85,
              hh = B[k * 4 + 1] / 2,
              X = (o[0] - A[k * 4]) / r_,
              Y = (o[1] - A[k * 4 + 1]) / r_,
              Z = (o[2] - A[k * 4 + 2] - hh * 1.1) / (hh * 0.95),
              a = d[0] / r_,
              b = d[1] / r_,
              c = d[2] / (hh * 0.95),
              P = a * a + b * b + c * c,
              Q = X * a + Y * b + Z * c,
              C = X * X + Y * Y + Z * Z - 1,
              D = Q * Q - P * C;
            if (D < 0) continue;
            const T = (-Q - Math.sqrt(D)) / P;
            if (T > 1 && T < best) {
              best = T;
              hit = k;
            }
          }
      }
      if (hit < 0) return null;
      const t = types[kind[hit]];
      return {
        i: hit,
        t: best,
        type: t,
        basis: basis[hit],
        height: B[hit * 4 + 1],
        spread: B[hit * 4] * 2,
        at: [A[hit * 4], A[hit * 4 + 1]],
      };
    },
  };
  return plants;
}
