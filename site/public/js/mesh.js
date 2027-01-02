// Turns the files that `python3 -m pipeline build` makes of a place's buildings into triangles that are ready to draw.
// This has no page to look at, because mesh-worker.js runs it, so that the page can carry on drawing in the meantime.
import { F, toFlat, moved } from './flat.js';

// map-model.bin: the corners of every triangle, then seven numbers for each corner. Their bytes are apart, as build.py says.
function unpack(data, { triangles, corners }) {
  const bytes = new Uint8Array(data),
    index = new Uint32Array(triangles * 3),
    many = index.length;
  for (let i = 0, next = 0; i < many; i++) {
    const back = bytes[i] | (bytes[i + many] << 8) | (bytes[i + many * 2] << 16) | (bytes[i + many * 3] << 24);
    index[i] = next - back;
    if (!back) next++;
  }
  let at = many * 4;
  const column = () => {
    const values = new Int16Array(corners);
    for (let i = 0, value = 0; i < corners; i++) {
      const step = bytes[at + i] | (bytes[at + i + corners] << 8);
      value += (step >> 1) ^ -(step & 1);
      values[i] = value;
    }
    at += corners * 2;
    return values;
  };
  const [x, y, z, u, v, feature, material] = Array.from({ length: 7 }, column);
  return { index, x, y, z, u, v, feature: new Uint16Array(feature.buffer), material };
}

// Worn stone has no flat faces, and nor has a model that was shaded smooth (`rounded`), so light runs smoothly over every edge
// but a sharp one. Long grass is lit from above, or half of every tuft would be black.
const WORN = ['carved', 'carvedred', 'weathered', 'palegranite', 'wetrock'],
  BLADES = ['longgrass', 'drygrass'],
  SHARP = Math.cos((50 * Math.PI) / 180);

// Which way the surface faces at each corner. All the triangles that share a corner are in one plane, but rounding their corners
// to a centimetre turns the narrow ones a little, or right over. So it goes by the widest.
function facing(J, { index, material, feature }, pos) {
  const nor = new Float32Array(pos.length),
    area = new Float32Array(material.length), // of all of them, doubled
    widest = new Float32Array(material.length);
  for (let t = 0; t < index.length; t += 3) {
    const [i, j, k] = [index[t] * 3, index[t + 1] * 3, index[t + 2] * 3],
      ax = pos[j] - pos[i],
      ay = pos[j + 1] - pos[i + 1],
      az = pos[j + 2] - pos[i + 2],
      bx = pos[k] - pos[i],
      by = pos[k + 1] - pos[i + 1],
      bz = pos[k + 2] - pos[i + 2],
      x = ay * bz - az * by,
      y = az * bx - ax * bz,
      z = ax * by - ay * bx,
      size = Math.sqrt(x * x + y * y + z * z);
    if (!size) continue;
    const wide =
      size /
      Math.sqrt(
        Math.max(ax * ax + ay * ay + az * az, bx * bx + by * by + bz * bz, (ax - bx) ** 2 + (ay - by) ** 2 + (az - bz) ** 2),
      );
    for (let n = t; n < t + 3; n++) {
      const c = index[n];
      area[c] += size;
      if (wide <= widest[c]) continue;
      widest[c] = wide;
      nor[c * 3] = x / size;
      nor[c * 3 + 1] = y / size;
      nor[c * 3 + 2] = z / size;
    }
  }
  const numbers = (names) => new Set(names.map((name) => J.mats.indexOf(name))),
    worn = numbers(WORN),
    blades = numbers(BLADES),
    rounded = new Set(J.rounded),
    meet = new Map(); // the corners of smooth surfaces at each point, to the nearest half millimetre
  for (let c = 0; c < material.length; c++) {
    if (blades.has(material[c]) || !(worn.has(material[c]) || rounded.has(feature[c]))) continue;
    const key = [0, 1, 2].map((k) => Math.round(pos[c * 3 + k] * 2000)).join(),
      others = meet.get(key);
    if (others) others.push(c);
    else meet.set(key, [c]);
  }
  const smooth = [];
  for (const corners of meet.values())
    for (const c of corners) {
      const [x, y, z] = nor.subarray(c * 3, c * 3 + 3),
        sum = [0, 0, 0];
      for (const o of corners) {
        const [u, v, w] = nor.subarray(o * 3, o * 3 + 3);
        if (x * u + y * v + z * w < SHARP) continue;
        sum[0] += u * area[o];
        sum[1] += v * area[o];
        sum[2] += w * area[o];
      }
      smooth.push([c, sum]);
    }
  for (const [c, sum] of smooth) {
    const l = Math.hypot(...sum);
    if (l > 0)
      nor.set(
        sum.map((v) => v / l),
        c * 3,
      );
  }
  for (let c = 0; c < material.length; c++) {
    if (!blades.has(material[c])) continue;
    const [x, y] = nor.subarray(c * 3, c * 3 + 2).map((v) => v * 0.45),
      l = Math.hypot(x, y, 0.9);
    nor.set([x / l, y / l, 0.9 / l], c * 3);
  }
  return nor;
}

// The points round the outside of some others: the smallest shape without dents that holds them all.
function around(points) {
  const cross = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]),
    side = (list) => {
      const r = [];
      for (const p of list) {
        while (r.length > 1 && cross(r.at(-2), r.at(-1), p) <= 0) r.pop();
        r.push(p);
      }
      return r.slice(0, -1);
    },
    sorted = points.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  return [...side(sorted), ...side(sorted.toReversed())];
}
// Whether a point is in such a shape
export const holds = (ring, x, y) =>
  ring.every(([ax, ay], i) => {
    const [bx, by] = ring[(i + 1) % ring.length];
    return (bx - ax) * (y - ay) - (by - ay) * (x - ax) >= 0;
  });

// `J` is map-model.json and `scale` how often each material's pattern repeats in a metre. `onto` is the frame of the place that is
// open, if it isn't this one. The answer has only plain lists.
export function mesh(J, data, scale, onto) {
  const shift = onto ? moved(F, onto) : (u, v) => [u, v],
    raw = unpack(data, J),
    { index, feature, material } = raw,
    n = feature.length,
    pos = new Float32Array(n * 3),
    uv = new Float32Array(n * 2);
  for (let c = 0; c < n; c++) {
    const [x, y, z, steps, fine] = J.frames[feature[c]],
      [a, b] = shift(...toFlat(x + raw.x[c] / steps, y + raw.y[c] / steps)),
      s = scale[material[c]] || [1, 1]; // a scan's picture has none
    pos[c * 3] = a;
    pos[c * 3 + 1] = b;
    pos[c * 3 + 2] = z + raw.z[c] / steps;
    uv[c * 2] = (raw.u[c] / fine) * s[0];
    uv[c * 2 + 1] = (raw.v[c] / fine) * s[1];
  }
  const normals = facing(J, raw, pos),
    look = new Int16Array(n * 4); // which way it faces, in 32767ths, and the material
  for (let c = 0; c < n; c++) {
    for (let k = 0; k < 3; k++) look[c * 4 + k] = Math.round(normals[c * 3 + k] * 32767);
    look[c * 4 + 3] = material[c];
  }
  const box = J.ids.map(() => [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]);
  for (let c = 0; c < n; c++) {
    const q = box[feature[c]];
    for (let k = 0; k < 3; k++) {
      const v = pos[c * 3 + k];
      if (v < q[k]) q[k] = v;
      if (v > q[k + 3]) q[k + 3] = v;
    }
  }
  const first = J.ids.map(() => index.length / 3), // the triangles of each feature are between these two
    last = J.ids.map(() => 0);
  for (let t = 0; t < index.length / 3; t++) {
    const f = feature[index[t * 3]];
    if (t < first[f]) first[f] = t;
    if (t + 1 > last[f]) last[f] = t + 1;
  }
  const called = (start) => J.ids.flatMap((id, f) => (id.startsWith(start) ? [f] : [])),
    inside = called('inside-'),
    former = called('former-');
  // Where each former building stood. Benches, signs and plants that are there now can't have been there with it.
  const stood = former.map((f) => {
      const ends = new Map(); // the lowest and highest point in each half metre from west to east, as there are very many
      for (let c = 0; c < n; c++) {
        if (feature[c] !== f) continue;
        const k = c * 3,
          x = Math.floor(pos[k] * 2),
          e = ends.get(x);
        if (!e) ends.set(x, [k, k]);
        else if (pos[k + 1] < pos[e[0] + 1]) e[0] = k;
        else if (pos[k + 1] > pos[e[1] + 1]) e[1] = k;
      }
      return { box: box[f], ring: around([...ends.values()].flat().map((k) => [pos[k], pos[k + 1]])) };
    }),
    since = J.ids.flatMap((id, f) => {
      const [w, s, , e, n] = box[f];
      // furniture has no facts
      return /^n\d+$/.test(id) && !J.info?.[id] && stood.some(({ ring }) => holds(ring, (w + e) / 2, (s + n) / 2)) ? [f] : [];
    });
  // What is drawn together, and in which order
  const sets = { solid: [], glass: [], former: [], formerGlass: [], since: [] },
    scans = (J.pictures || []).map(() => []),
    [rooms, gone, now] = [inside, former, since].map((list) => new Set(list)),
    glass = J.mats.indexOf('glass');
  for (let t = 0; t < index.length; t += 3) {
    const f = feature[index[t]],
      m = material[index[t]];
    if (rooms.has(f)) continue;
    const pane = m === glass,
      standing = now.has(f) ? sets.since : pane ? sets.glass : sets.solid,
      ours = gone.has(f) ? (pane ? sets.formerGlass : sets.former) : standing;
    (scans[m - J.mats.length] || ours).push(index[t], index[t + 1], index[t + 2]); // a picture's number is after the materials
  }
  for (const name in sets) sets[name] = Uint32Array.from(sets[name]);
  return {
    index,
    pos,
    uv,
    look,
    feature,
    box,
    first,
    last,
    inside,
    former,
    since,
    stood,
    sets: { ...sets, scans: scans.map((list) => Uint32Array.from(list)) },
  };
}
