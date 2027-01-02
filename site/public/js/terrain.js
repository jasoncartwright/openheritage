// Ground height anywhere: 2 m laser survey in the place, coarser radar heights around it and for the rest of the country.
// The page uses it to stand things on the ground, and tile-worker.js to make the map's hills.
import { F, toGrid } from './flat.js';
let est, wide, nat, ext;
// Heights are kept as they are stored, in tenths of a metre above -50 m, because there are millions of them.
async function heights(url) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url} ${r.status}`);
  const bmp = await createImageBitmap(await r.blob(), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }),
    { width: w, height: h } = bmp,
    g = new OffscreenCanvas(w, h).getContext('2d', { willReadFrequently: true });
  g.drawImage(bmp, 0, 0);
  bmp.close();
  const d = g.getImageData(0, 0, w, h).data,
    a = new Uint16Array(w * h);
  for (let i = 0; i < a.length; i++) a[i] = d[i * 4] * 256 + d[i * 4 + 1];
  return { a, w, h };
}
function bil(g, c, r) {
  c = Math.min(Math.max(c, 0), g.w - 1.001);
  r = Math.min(Math.max(r, 0), g.h - 1.001);
  const c0 = c | 0,
    r0 = r | 0,
    fc = c - c0,
    fr = r - r0,
    i = r0 * g.w + c0,
    a = g.a;
  return ((a[i] * (1 - fc) + a[i + 1] * fc) * (1 - fr) + (a[i + g.w] * (1 - fc) + a[i + g.w + 1] * fc) * fr) / 10 - 50;
}
export const readTerrain = (urls) => Promise.all(urls.map(heights));
// Places close by, whose maps say how high the ground is there better than radar does, which in a town measures the roofs.
let beside = [];
export function addTerrain(places) {
  beside = places.map(({ extent, grid }) => ({ extent, grid, ext: extent.map((v, i) => v - F.origin[i % 2]) }));
}
// The ground that is known here, for the map of a place close by to begin with.
export const knownTerrain = () => [{ extent: place, grid: est }, ...beside.map(({ extent, grid }) => ({ extent, grid }))];
let place;
export function setTerrain(extent, grids) {
  beside = [];
  place = extent;
  ext = [extent[0] - F.origin[0], extent[1] - F.origin[1], extent[2] - F.origin[0], extent[3] - F.origin[1]];
  [est, wide, nat] = grids;
}
export function elevGrid(x, y) {
  // local grid metres
  const nx = Math.min(Math.max(x, ext[0]), ext[2]), // the nearest point in the place
    ny = Math.min(Math.max(y, ext[1]), ext[3]),
    out = Math.hypot(x - nx, y - ny);
  if (out >= JOIN) return around(x, y);
  const h = bil(est, (nx - ext[0]) / 2 - 0.5, (ext[3] - ny) / 2 - 0.5);
  if (!out) return h;
  // The two surveys never agree at the edge, because radar sees roofs and trees. What is between them there fades away
  // outside the place, so that the ground is as measured everywhere in it.
  return around(x, y) + (h - around(nx, ny)) * (1 - out / JOIN);
}
const JOIN = 150; // metres outside a place in which its ground meets the coarse heights
const coarse = (x, y) => bil(wide, (x - ext[0] + 17000) / 100 - 0.5, (ext[3] + 17000 - y) / 100 - 0.5);
function around(x, y) {
  let h = coarse(x, y);
  for (const { ext: e, grid } of beside) {
    const nx = Math.min(Math.max(x, e[0]), e[2]),
      ny = Math.min(Math.max(y, e[1]), e[3]),
      out = Math.hypot(x - nx, y - ny);
    if (out < JOIN) h += (bil(grid, (nx - e[0]) / 2 - 0.5, (e[3] - ny) / 2 - 0.5) - (out ? coarse(nx, ny) : h)) * (1 - out / JOIN);
  }
  return h;
}
// How far the ground in the place is below a height, as a picture whose red is 0 to 255 for 0 to `deepest` metres. Its green is
// 255 in each hollow that has one of the points in `dry`, where a bank keeps the water out.
export function depthsBelow(level, dry = [], deepest = 3) {
  const data = new Uint8Array(est.a.length * 2),
    below = (i) => level + 50 - est.a[i] / 10;
  for (let i = 0; i < est.a.length; i++) data[i * 2] = Math.min(Math.max(below(i) / deepest, 0), 1) * 255;
  const edge = (i) => [i % est.w ? i - 1 : i, (i + 1) % est.w ? i + 1 : i, i - est.w, i + est.w].filter((k) => est.a[k] !== undefined),
    next = dry.map(([x, y]) => Math.floor((ext[3] - y) / 2) * est.w + Math.floor((x - ext[0]) / 2));
  let hollow = [];
  while (next.length) {
    const i = next.pop();
    if (data[i * 2 + 1] || !(below(i) > 0)) continue;
    data[i * 2 + 1] = 255;
    hollow.push(i);
    next.push(...edge(i));
  }
  for (let k = 0; k < 2; k++) {
    // and a little further, or a line of foam would be left round it
    hollow = hollow.flatMap(edge).filter((i) => !data[i * 2 + 1]);
    for (const i of hollow) data[i * 2 + 1] = 255;
  }
  const at = (x, y) => [(x - ext[0]) / (ext[2] - ext[0]), (ext[3] - y) / (ext[3] - ext[1])]; // where local grid metres are in it
  return { data, width: est.w, height: est.h, at, deepest };
}
// The survey of the place as a picture, with heights as they are stored, for a shader to read. It leaves some out if there are
// more than `most` along a side. `at` is its west and north edge in local grid metres, and how far apart its points are.
export function groundPicture(most) {
  const step = Math.ceil(Math.max(est.w, est.h) / most),
    [width, height] = [Math.ceil(est.w / step), Math.ceil(est.h / step)],
    data = step > 1 ? new Uint16Array(width * height) : est.a,
    aside = step - 1; // the first point kept is the west and north one of its square, which is this many metres off its middle
  if (step > 1) for (let r = 0; r < height; r++) for (let c = 0; c < width; c++) data[r * width + c] = est.a[r * step * est.w + c * step];
  return { data, width, height, at: [ext[0] - aside, ext[3] + aside, step * 2] };
}
export const elevFlat = (u, v) => elevGrid(...toGrid(u, v));
export function elevMerc(mx, my) {
  const u = (mx - F.mx) / F.scale,
    v = -(my - F.my) / F.scale;
  if (Math.abs(u) < 26000 && Math.abs(v) < 26000) {
    const [x, y] = toGrid(u, v),
      e = Math.min(x - ext[0] + 17000, ext[2] + 17000 - x, y - ext[1] + 17000, ext[3] + 17000 - y);
    if (e > 3000) return elevGrid(x, y);
    if (e > 0) {
      const t = e / 3000;
      return nation(mx, my) * (1 - t) + elevGrid(x, y) * t;
    }
  }
  return nation(mx, my);
}
const nation = (mx, my) => {
  const c = (mx * 128 - 60) * 128 - 0.5,
    r = (my * 128 - 36) * 128 - 0.5;
  return c < -1 || r < -1 || c > nat.w || r > nat.h ? 0 : bil(nat, c, r);
};
export async function demTile(z, x, y) {
  const n = 256,
    img = new ImageData(n, n),
    d = img.data,
    k = 1 / 2 ** z;
  for (let j = 0; j < n; j++)
    for (let i = 0; i < n; i++) {
      const h = elevMerc((x + (i + 0.5) / n) * k, (y + (j + 0.5) / n) * k) + 32768,
        p = (j * n + i) * 4,
        r = h >> 8;
      d[p] = r;
      d[p + 1] = h & 255;
      d[p + 2] = (h - Math.floor(h)) * 256;
      d[p + 3] = 255;
    }
  return createImageBitmap(img, { premultiplyAlpha: 'none', colorSpaceConversion: 'none' });
}
