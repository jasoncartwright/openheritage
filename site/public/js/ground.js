// The ground picture: our own tiles, tinted for the season with colour changes measured from four real satellite scenes.
// It takes long enough to make one that the map would stutter, so it is done in tile-worker.js.
import { F, toFlat, toGrid } from './flat.js';
let have, ext, file, keep, streets, others;
const cache = new Map(),
  tints = {};
// `address` says where a file is, and `packs` how many pictures of four tiles to hold on to. The picture of the country has no
// `extent`. `around` is for a place close by to the one that is open: the extents of those whose own ground shows instead of its.
export async function loadGround(extent, address, packs, around) {
  others = around?.map((e) => e.map((v, i) => v - F.origin[i % 2]));
  ext = extent && [extent[0] - F.origin[0], extent[1] - F.origin[1], extent[2] - F.origin[0], extent[3] - F.origin[1]];
  file = address;
  keep = packs;
  const r = await fetch(file('tiles.json'));
  if (!r.ok) throw new Error(`tiles.json ${r.status}`);
  have = new Set(await r.json());
  streets = have.has('roads') && ext ? unpacked(await (await fetch(file('roads.json'))).json()) : null;
}
// The streets, from pipeline/landscape/roads.py: shapes in centimetres on the place's grid, each point as the step from the one
// before, and the lines of the rails and sleepers, each with the gauge of its track in millimetres. Landscapes made before there
// was one have only the painted ground, and some have streets without railways.
function unpacked(found) {
  const points = (steps) => {
      const all = new Float64Array(steps.length);
      for (let i = 0; i < all.length; i++) all[i] = steps[i] / 100 + (i > 1 ? all[i - 2] : 0);
      return all;
    },
    piece = (rings, closed) => {
      const path = new Path2D(),
        box = [1e9, 1e9, -1e9, -1e9];
      for (const ring of rings.map(points)) {
        for (let i = 0; i < ring.length; i += 2) {
          path[i ? 'lineTo' : 'moveTo'](ring[i], ring[i + 1]);
          for (const k of [0, 1]) {
            box[k] = Math.min(box[k], ring[i + k]);
            box[k + 2] = Math.max(box[k + 2], ring[i + k]);
          }
        }
        if (closed) path.closePath();
      }
      return { path, box };
    };
  return {
    ...Object.fromEntries(SURFACES.map((kind) => [kind, (found[kind] ?? []).map((rings) => piece(rings, true))])),
    lines: found.lines.map((line) => piece([line], false)),
    sleepers: (found.sleepers ?? []).map(([wide, line]) => ({ ...piece([line], false), wide: wide / 1000 })),
    rails: (found.rails ?? []).map(([wide, line]) => railsOf(points(line), wide / 1000)),
  };
}
// The two rails of a track, from the line down its middle
function railsOf(line, wide) {
  const path = new Path2D(),
    box = [1e9, 1e9, -1e9, -1e9],
    n = line.length / 2;
  for (const side of [-wide / 2, wide / 2])
    for (let i = 0; i < n; i++) {
      // Square to the line halfway between its two directions here, as the lines bend very little at a point
      const a = Math.max(0, i - 1) * 2,
        b = Math.min(n - 1, i + 1) * 2,
        long = Math.hypot(line[b] - line[a], line[b + 1] - line[a + 1]) || 1,
        x = line[i * 2] - ((line[b + 1] - line[a + 1]) / long) * side,
        y = line[i * 2 + 1] + ((line[b] - line[a]) / long) * side;
      path[i ? 'lineTo' : 'moveTo'](x, y);
      box[0] = Math.min(box[0], x);
      box[1] = Math.min(box[1], y);
      box[2] = Math.max(box[2], x);
      box[3] = Math.max(box[3], y);
    }
  return { path, box };
}
// Draws the streets and the railways over a tile of the painted ground, which already has the light and the shadows on them. So each surface
// is as light as what was there, but all of one grey, up to a clear edge.
const KERB = 0.16, // metres
  LINE = 0.1,
  DASH = [2, 4], // metres of paint, and of road before the next
  SLEEPERS = [0.26, 0.39], // metres of a sleeper, and of ballast before the next
  ENDS = 1.16, // metres that a sleeper is longer than the rails are apart
  RAIL = { foot: 0.18, rail: 0.08 }, // the rusty foot of a rail with its shadow, and the top of it, which the wheels keep bright
  STONES = { sett: [0.3, 0.18, 0.26], ballast: [0.13, 0.1, 0.5] }, // how long and wide each is in metres, and how much they differ
  SURFACES = ['pavement', 'ballast', 'sett', 'asphalt'],
  // How light each is, next to the painted road
  TONES = { pavement: 1.22, kerb: 1.42, ballast: 0.98, sett: 1.02, asphalt: 0.93, line: 1.75, sleeper: 0.66, foot: 0.45, rail: 2.1 },
  WARM = {
    ballast: [1.1, 1, 0.93],
    sleeper: [1.1, 1, 0.9],
    foot: [1.1, 0.98, 0.9],
    rail: [0.98, 1, 1.03],
     pavement: [1.02, 1, 0.95], kerb: [1.01, 1, 0.96], sett: [1.01, 1, 0.97], asphalt: [0.99, 1, 1.01], line: [1, 1, 0.96] };
function pave(g, px, z, x, y) {
  const o = gridAt(z, x, y),
    a = gridAt(z, x + 1, y),
    b = gridAt(z, x, y + 1),
    m = new DOMMatrix([(a[0] - o[0]) / px, (a[1] - o[1]) / px, (b[0] - o[0]) / px, (b[1] - o[1]) / px, o[0], o[1]]).inverse(),
    ends = [o, a, b, [a[0] + b[0] - o[0], a[1] + b[1] - o[1]]],
    [west, south] = [0, 1].map((k) => Math.min(...ends.map((e) => e[k])) - 1),
    [east, north] = [0, 1].map((k) => Math.max(...ends.map((e) => e[k])) + 1),
    here = ({ box }) => box[0] < east && box[2] > west && box[1] < north && box[3] > south,
    kinds = SURFACES.map((kind) => [kind, streets[kind].filter(here)]);
  if (!kinds.some(([, pieces]) => pieces.length) && !streets.rails.some(here)) return;
  const D = g.getImageData(0, 0, px, px),
    d = D.data,
    q = canvas(px),
    lay = (kind, draw) => {
      q.resetTransform();
      q.clearRect(0, 0, px, px);
      q.setTransform(m);
      draw();
      const c = q.getImageData(0, 0, px, px).data,
        tone = WARM[kind].map((v) => v * TONES[kind]);
      for (let i = 0; i < c.length; i += 4) {
        if (!c[i + 3]) continue;
        const much = c[i + 3] / 255,
          light = was[i >> 2];
        for (let k = 0; k < 3; k++) d[i + k] += (Math.min(255, light * tone[k] * stone(kind, i >> 2)) - d[i + k]) * much;
      }
    },
    was = new Float32Array(px * px);
  // Each stone of a street of setts or of ballast is a little lighter or darker than the next, where they are big enough to see
  const stone = (kind, i) => {
    const size = STONES[kind];
    if (!size || z < 18) return 1;
    const c = i % px,
      r = (i - c) / px,
      row = Math.floor((o[1] + ((a[1] - o[1]) * c + (b[1] - o[1]) * r) / px) / size[1]),
      along = Math.floor((o[0] + ((a[0] - o[0]) * c + (b[0] - o[0]) * r) / px) / size[0] + (row & 1) / 2),
      n = Math.sin(row * 127.1 + along * 311.7) * 43758.5453;
    return 1 + size[2] * (n - Math.floor(n) - 0.5);
  };
  for (let i = 0; i < was.length; i++) was[i] = 0.3 * d[i * 4] + 0.5 * d[i * 4 + 1] + 0.2 * d[i * 4 + 2];
  for (const [kind, pieces] of kinds) {
    if (!pieces.length) continue;
    lay(kind, () => {
      for (const { path } of pieces) q.fill(path, 'evenodd');
    });
    if (kind === 'pavement' && z > 16)
      lay('kerb', () => {
        // Where the edge of the road lies on a pavement, or that of the track on a platform
        for (const { path } of pieces) q.fill(path, 'evenodd');
        q.globalCompositeOperation = 'source-in';
        const edge = new Path2D();
        for (const [kind, pieces] of kinds) if (kind !== 'pavement') for (const { path } of pieces) edge.addPath(path);
        q.lineWidth = KERB * 2;
        q.stroke(edge);
        q.globalCompositeOperation = 'source-over';
      });
  }
  const lines = z > 16 ? streets.lines.filter(here) : [];
  if (lines.length)
    lay('line', () => {
      q.lineWidth = LINE;
      q.setLineDash(DASH);
      for (const { path } of lines) q.stroke(path);
      q.setLineDash([]);
    });
  const sleepers = z > 16 ? streets.sleepers.filter(here) : [];
  if (sleepers.length)
    lay('sleeper', () => {
      q.setLineDash(SLEEPERS);
      for (const { path, wide } of sleepers) {
        q.lineWidth = wide + ENDS;
        q.stroke(path);
      }
      q.setLineDash([]);
    });
  const rails = streets.rails.filter(here);
  if (rails.length)
    for (const kind of ['foot', 'rail'])
      lay(kind, () => {
        q.lineWidth = RAIL[kind];
        for (const { path } of rails) q.stroke(path);
      });
  g.putImageData(D, 0, 0);
}
async function bitmap(name) {
  const r = await fetch(file(name));
  if (!r.ok) throw new Error(`${name} ${r.status}`);
  return createImageBitmap(await r.blob());
}
// Snow is asked for as if it were a season. How much shows through it: roads and paths, and the light and dark of everything else.
const SNOW = { snow: { roads: 0.5, rest: 0.13 }, 'deep-snow': { roads: 0.3, rest: 0.06 } },
  LIT = [237, 241, 247], // the same two colours as in light.js
  SHADE = [146, 163, 188],
  WOOD = [70, 66, 62], // and what stands dark between them
  ROAD = [128, 131, 136];
// Each place's picture has its own brightness, so what counts as sunlit is measured, once, in the middle of the place.
let sunlit;
const COUNTRYWIDE = 95; // and what it is in the picture of the country
const lightOf = (d, i) => 0.3 * d[i] + 0.55 * d[i + 1] + 0.15 * d[i + 2];
async function sunny() {
  if (!ext) return COUNTRYWIDE;
  const im = await get(middle()),
    n = 128,
    g = canvas(n);
  g.drawImage(im, 0, 0, n, n);
  const d = g.getImageData(0, 0, n, n).data,
    all = [];
  for (let i = 0; i < d.length; i += 4) if (d[i] + d[i + 1] + d[i + 2] > 12 && !isWater(d, i)) all.push(lightOf(d, i));
  all.sort((a, b) => a - b);
  return all.length ? all[Math.floor(all.length * 0.7)] : 100;
}
function middle() {
  const z = 14,
    [u, v] = toFlat((ext[0] + ext[2]) / 2, (ext[1] + ext[3]) / 2);
  return source(z, Math.floor((F.mx + u * F.scale) * 2 ** z), Math.floor((F.my - v * F.scale) * 2 ** z)).k;
}
const isWater = (d, i) => d[i + 2] > d[i + 1] && d[i + 2] > d[i] * 1.1; // what is bluest
// Covers a picture with snow: white where the sun was on it, and blue where a shadow was.
function snowed(d, { roads, rest }, bright, soft) {
  const step = (a, b, v) => {
    const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
    return t * t * (3 - 2 * t);
  };
  for (let i = 0; i < d.length; i += 4) {
    if (isWater(d, i)) continue;
    const light = lightOf(d, i) / bright,
      top = Math.max(d[i], d[i + 1], d[i + 2]),
      grey = soft * step(0.17, 0.09, (top - Math.min(d[i], d[i + 1], d[i + 2])) / (top + 1)),
      sun = step(0.34, 0.92, light),
      bare = 1 - step(0.1, 0.42, light);
    for (let k = 0; k < 3; k++) {
      let c = SHADE[k] + (LIT[k] - SHADE[k]) * sun;
      c += (WOOD[k] - c) * bare * (1 - rest);
      c += (ROAD[k] * (0.6 + 0.5 * sun) - c) * grey * roads;
      d[i + k] = c * (1 - rest) + Math.min(255, light * LIT[k]) * rest;
    }
  }
}
async function tint(season) {
  return (tints[season] ||= Promise.all(['wide', 'near', 'floor'].map((k) => bitmap(`season/${season}_${k}.png`))));
}
function source(z, x, y) {
  // this tile, or the nearest coarser one that covers it
  for (let dz = 0; dz <= z; dz++) {
    const k = `${z - dz === 15 && z > 15 ? '15g' : z - dz}/${x >> dz}_${y >> dz}`;
    if (have.has(k))
      return {
        k: `${k.slice(0, k.indexOf('/'))}_${x >> (dz + 1)}_${y >> (dz + 1)}`,
        ox: (x >> dz) & 1,
        oy: (y >> dz) & 1,
        dz,
        fx: (x & ((1 << dz) - 1)) / (1 << dz),
        fy: (y & ((1 << dz) - 1)) / (1 << dz),
      };
  }
  return null;
}
function get(k) {
  if (cache.has(k)) {
    const v = cache.get(k);
    cache.delete(k);
    cache.set(k, v);
    return v;
  }
  const p = bitmap(`tiles/${k}.webp`);
  cache.set(k, p);
  p.catch(() => cache.delete(k));
  if (cache.size > keep) cache.delete(cache.keys().next().value);
  return p;
}
// Fine grain for close views: the satellite and laser pictures have nothing smaller than half a metre, so this only stops the ground looking like fog.
let grain;
function grainTile() {
  if (grain) return grain;
  const n = 512,
    c = new OffscreenCanvas(n, n),
    g = c.getContext('2d'),
    D = g.createImageData(n, n),
    f = new Float32Array(n * n);
  let s = 7;
  const r = () => (s = (s * 16807) % 2147483647) / 2147483647;
  for (const [step, amp] of [
    [1, 0.32],
    [2, 0.3],
    [5, 0.26],
    [16, 0.2],
    [64, 0.16],
  ]) {
    const m = Math.round(n / step),
      q = Float32Array.from({ length: m * m }, r);
    for (let y = 0; y < n; y++)
      for (let x = 0; x < n; x++) {
        const u = (x / n) * m,
          v = (y / n) * m,
          a = u | 0,
          b = v | 0,
          p = u - a,
          t = v - b,
          A = q[b * m + a],
          B = q[b * m + ((a + 1) % m)],
          C = q[((b + 1) % m) * m + a],
          E = q[((b + 1) % m) * m + ((a + 1) % m)];
        f[y * n + x] += amp * ((A + (B - A) * p) * (1 - t) + (C + (E - C) * p) * t - 0.5);
      }
  }
  for (let i = 0; i < f.length; i++) {
    const v = 128 + f[i] * 330;
    D.data[i * 4] = v * 1.02;
    D.data[i * 4 + 1] = v;
    D.data[i * 4 + 2] = v * 0.9;
    D.data[i * 4 + 3] = 255;
  }
  g.putImageData(D, 0, 0);
  return (grain = c);
}
const grains = {};
function grainAt(size) {
  if (grains[size]) return grains[size];
  const g = canvas(size);
  g.drawImage(grainTile(), 0, 0, size, size);
  return (grains[size] = g.getImageData(0, 0, size, size).data);
}
// The canvas's soft-light blend, worked out once for every pair of values: grain * 256 + ground.
const blends = {};
function softLight(alpha) {
  if (blends[alpha]) return blends[alpha];
  const t = new Uint8ClampedArray(65536);
  for (let i = 0; i < 65536; i++) {
    const s = (i >> 8) / 255,
      b = (i & 255) / 255,
      d = b <= 0.25 ? ((16 * b - 12) * b + 4) * b : Math.sqrt(b),
      mixed = s <= 0.5 ? b - (1 - 2 * s) * b * (1 - b) : b + (2 * s - 1) * (d - b);
    t[i] = (b + (mixed - b) * alpha) * 255;
  }
  return (blends[alpha] = t);
}
const SOFT = Float32Array.from({ length: 700 }, (_, v) => (v < 118 ? 1 : (118 + 74 * (1 - Math.exp(-(v - 118) / 74))) / v)); // pale ground rolls off instead of burning out
const PAVED = 0.75; // how much less grain grey ground has
const NEUTRAL = Math.round(Math.sqrt(1 / 2.4) * 255);
const TINT = Float32Array.from({ length: 256 }, (_, v) => (v * v * 2.4) / 65025);
const canvas = (size, quality = 'high') => {
  const g = new OffscreenCanvas(size, size).getContext('2d', { willReadFrequently: true });
  g.imageSmoothingQuality = quality;
  return g;
};
// Four tiles are saved as one picture, which is black where the country's ground stops. Saving it smears a little of the
// black over the edge of the tile beside it, as a dark line down the sea, so this covers that with what is just inside.
const SMEAR = 10; // pixels
function mend(g, size, there) {
  const c = g.canvas,
    far = size - SMEAR;
  if (!there(-1, 0)) g.drawImage(c, SMEAR, 0, 1, size, 0, 0, SMEAR, size);
  if (!there(1, 0)) g.drawImage(c, far - 1, 0, 1, size, far, 0, SMEAR, size);
  if (!there(0, -1)) g.drawImage(c, 0, SMEAR, size, 1, 0, 0, size, SMEAR);
  if (!there(0, 1)) g.drawImage(c, 0, far - 1, size, 1, 0, far, size, SMEAR);
}
// Each place's tiles go on far beyond what was made for it, in its own colours of the country. Those are different at each place, so
// they fade out here, over the last of its surroundings, and the one picture of the country shows instead.
const AROUND = 17000, // metres outside a place that its surroundings reach, as in pipeline/landscape/tiles.py
  FADE = 9000;
const gridAt = (z, x, y) => {
  const k = 1 / 2 ** z;
  return toGrid((x * k - F.mx) / F.scale, -(y * k - F.my) / F.scale);
};
// Of a place close by only the place itself shows, and it fades in over this many metres from its edge, as its colours aren't quite
// those of the ground around it.
const EDGE = 25;
const within = ([x, y], e) => Math.min(x - e[0], y - e[1], e[2] - x, e[3] - y); // metres to the edge, and less than 0 outside
const ease = (t) => ((t = Math.min(1, Math.max(0, t))), t * t * (3 - 2 * t));
// How much of a place's picture to keep at a point: 0 at the edge of its surroundings, and 1 further in
function kept(at) {
  if (others) return Math.min(ease(within(at, ext) / EDGE), ...others.map((e) => ease(-within(at, e) / 5)));
  const [x, y] = at;
  const out = Math.hypot(...[0, 1].map((i) => Math.max(0, ext[i] - [x, y][i], [x, y][i] - ext[i + 2]))),
    t = (AROUND - out) / FADE;
  return ease(t);
}
// The same for a whole tile: 0, 1, or a small picture of it
function keeping(z, x, y) {
  const n = others ? 256 : 64,
    far = others ? 0 : AROUND,
    corners = [gridAt(z, x, y), gridAt(z, x + 1, y), gridAt(z, x, y + 1), gridAt(z, x + 1, y + 1)],
    sides = [0, 1].map((i) => corners.map((c) => c[i]));
  const clear = (e) => [0, 1].some((i) => Math.max(...sides[i]) < e[i] - 5 || Math.min(...sides[i]) > e[i + 2] + 5);
  if (corners.every((c) => kept(c) === 1) && (!others || others.every(clear))) return 1;
  if ([0, 1].some((i) => Math.max(...sides[i]) < ext[i] - far || Math.min(...sides[i]) > ext[i + 2] + far)) return 0;
  const g = canvas(n),
    D = g.createImageData(n, n);
  for (let j = 0; j < n; j++)
    for (let i = 0; i < n; i++) D.data[(j * n + i) * 4 + 3] = kept(gridAt(z, x + (i + 0.5) / n, y + (j + 0.5) / n)) * 255;
  g.putImageData(D, 0, 0);
  return g.canvas;
}
// A place's painted sea gets darker so slowly that it would end as a pale patch on the sea of the country. So it is only kept
// near the coast. Returns a small picture of how much to keep of a tile, or nothing if that is all of it.
const DEEP = [16, 44, 58], // the two colours that pipeline/landscape/country.py paints it between
  PALER = [42, 64, 58], // from there to the one at the coast
  NEAR = 7, // how far from a colour between them the sea can be, once it has been saved as a picture
  COAST = 0.98, // how pale it is where all of it is kept, beside the land
  OPEN = 0.7; // and where none is, a few kilometres out
function coastal(picture) {
  const n = 128,
    g = canvas(n);
  g.drawImage(picture, 0, 0, n, n);
  const D = g.getImageData(0, 0, n, n),
    d = D.data,
    length = PALER.reduce((sum, v) => sum + v * v, 0),
    pale = new Float32Array(n * n).fill(1); // 1 for what isn't sea
  for (let i = 0; i < pale.length; i++) {
    const c = DEEP.map((v, k) => d[i * 4 + k] - v),
      t = Math.min(1, Math.max(0, c.reduce((sum, v, k) => sum + v * PALER[k], 0) / length));
    if (Math.hypot(...c.map((v, k) => v - t * PALER[k])) < NEAR) pale[i] = t;
  }
  let all = true;
  for (let j = 0; j < n; j++)
    for (let i = 0; i < n; i++) {
      // Only where it is all sea around, or a dark pond could be taken for it
      let most = pale[j * n + i];
      for (let b = Math.max(0, j - 1); b <= Math.min(n - 1, j + 1); b++)
        for (let a = Math.max(0, i - 1); a <= Math.min(n - 1, i + 1); a++) if (pale[b * n + a] === 1) most = 1;
      const t = Math.min(1, Math.max(0, (most - OPEN) / (COAST - OPEN)));
      d[(j * n + i) * 4 + 3] = t * t * (3 - 2 * t) * 255;
      all &&= t === 1;
    }
  g.putImageData(D, 0, 0);
  return all ? null : g.canvas;
}
export async function groundTile(z, x, y, season) {
  if (!ext) return wholeTile(z, x, y, season);
  const shown = keeping(z, x, y);
  if (!shown) return null;
  let sea;
  const whole = await wholeTile(z, x, y, season, (picture) => (sea = coastal(picture))),
    only = [shown !== 1 && shown, sea].filter(Boolean);
  if (!whole || !only.length) return whole;
  const g = canvas(whole.width);
  g.drawImage(whole, 0, 0);
  g.globalCompositeOperation = 'destination-in';
  for (const part of only) g.drawImage(part, 0, 0, whole.width, whole.height);
  return g.canvas.transferToImageBitmap();
}
// `look` is given the picture before the season changes its colours.
async function wholeTile(z, x, y, season, look) {
  if (z < 5) {
    // the whole country from far out, and on phones: four tiles in one
    const g = canvas(1024, 'low'),
      q = await Promise.all([0, 1, 2, 3].map((i) => wholeTile(z + 1, x * 2 + (i & 1), y * 2 + (i >> 1), season)));
    if (!q.some(Boolean)) return null;
    g.fillStyle = '#102c3a';
    g.fillRect(0, 0, 1024, 1024);
    q.forEach((b, i) => b && g.drawImage(b, (i & 1) * 512, (i >> 1) * 512, 512, 512));
    return g.canvas.transferToImageBitmap();
  }
  const s = source(z, x, y);
  if (!s) return null;
  const im = await get(s.k),
    px = s.dz && z < 16 ? 512 : 1024,
    g = canvas(px),
    T = im.width / 2,
    w = T / (1 << s.dz);
  g.drawImage(im, (s.ox + s.fx) * T, (s.oy + s.fy) * T, w, w, 0, 0, px, px);
  look?.(g.canvas);
  if (streets && z >= 16) pave(g, px, z, x, y);
  const snow = SNOW[season];
  if (snow) {
    sunlit ??= await sunny();
    const D = g.getImageData(0, 0, px, px);
    snowed(D.data, snow, sunlit, z > 14 ? 1 : 0.4);
    if (z >= 16) grained(D.data, px, z, 0.22);
    g.putImageData(D, 0, 0);
  }
  if (z < 8 || snow) {
    if (z < 8 && !s.dz) mend(g, px, (dx, dy) => have.has(`${z}/${x + dx}_${y + dy}`));
    return g.canvas.transferToImageBitmap();
  }
  const [wd, nr, fl] = await tint(season),
    n = 128,
    q = canvas(n, 'low');
  q.fillStyle = `rgb(${NEUTRAL},${NEUTRAL},${NEUTRAL})`;
  q.fillRect(0, 0, n, n);
  const o = gridAt(z, x, y),
    a = gridAt(z, x + 1, y),
    b = gridAt(z, x, y + 1);
  const lay = (img, box) => {
    // grid-aligned tint image laid onto this tile
    const sx = img.width / (box[2] - box[0]),
      sy = img.height / (box[3] - box[1]),
      I = (p) => [(p[0] - box[0]) * sx, (box[3] - p[1]) * sy],
      O = I(o),
      A = I(a),
      B = I(b);
    const m = new DOMMatrix([(A[0] - O[0]) / n, (A[1] - O[1]) / n, (B[0] - O[0]) / n, (B[1] - O[1]) / n, O[0], O[1]]).inverse();
    q.setTransform(m);
    q.drawImage(img, 0, 0);
    q.resetTransform();
  };
  lay(wd, [ext[0] - AROUND, ext[1] - AROUND, ext[2] + AROUND, ext[3] + AROUND]);
  lay(z > 15 ? fl : nr, ext);
  const h = canvas(px, 'medium'); // takes half the time of 'high', and the tint has no detail to lose
  h.drawImage(q.canvas, 0, 0, px, px);
  const D = g.getImageData(0, 0, px, px),
    d = D.data,
    r = h.getImageData(0, 0, px, px).data,
    soft = z > 12,
    near = z > 14,
    smooth = z >= 16 ? new Uint8Array(px * px) : null; // how much less grain each pixel has: none on water
  for (let i = 0; i < d.length; i += 4) {
    let R = TINT[r[i]],
      G = TINT[r[i + 1]],
      B = TINT[r[i + 2]];
    if (near) {
      // Grey ground is tarmac or stone. It doesn't turn brown in winter as grass and leaves do, so it only gets lighter or darker.
      const top = Math.max(d[i], d[i + 1], d[i + 2]),
        colour = (top - Math.min(d[i], d[i + 1], d[i + 2])) / (top + 1),
        grey = Math.min(1, Math.max(0, (0.2 - colour) * 10)),
        mean = (R + G + B) / 3;
      R += (mean - R) * grey;
      G += (mean - G) * grey;
      B += (mean - B) * grey;
      if (smooth) smooth[i >> 2] = isWater(d, i) ? 255 : grey * PAVED * 255; // what is bluest is water
    }
    const a = d[i] * R,
      b = d[i + 1] * G,
      e = d[i + 2] * B,
      k = soft ? SOFT[Math.min(699, Math.max(a, b, e) | 0)] : 1;
    d[i] = a * k;
    d[i + 1] = b * k;
    d[i + 2] = e * k;
  }
  if (z >= 16) grained(d, px, z, z >= 18 ? 0.62 : z === 17 ? 0.5 : 0.3, smooth);
  g.putImageData(D, 0, 0);
  return g.canvas.transferToImageBitmap();
}
// Lays the fine grain over a picture. `smooth` is how much less of it each pixel has.
function grained(d, px, z, much, smooth) {
  const m = px / (1 << Math.max(0, 18 - z)), // how many pixels one repeat of the grain covers, always a power of two
    f = grainAt(m),
    mix = softLight(much);
  for (let j = 0, i = 0; j < px; j++)
    for (let c = 0; c < px; c++, i += 4) {
      const t = ((j & (m - 1)) * m + (c & (m - 1))) * 4,
        keep = smooth ? 1 - smooth[i >> 2] / 255 : 1; // tarmac, paving and water have no blades of grass in them
      for (let k = 0; k < 3; k++) d[i + k] += (mix[(f[t + k] << 8) | d[i + k]] - d[i + k]) * keep;
    }
}
