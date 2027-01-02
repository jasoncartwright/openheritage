// Other places close by that have a model. The map of a place shows their buildings too, with less in them, because one gives
// context to the other. `near-model.json` and `.bin`, which pipeline/nearby.py makes simpler, are all that is read for that.
import { F, PLACE, filesOf, lngLatToFlat } from './frame.js';
import { loadNear } from './built.js';
import { joinTerrain } from './tiles.js';
import { waterOf } from './water.js';
import { elevFlat } from './terrain.js';

const CLOSE = 1000; // metres between the edges of two places
const MOST = { phone: { places: 2, triangles: 450_000 }, other: { places: 4, triangles: 1_000_000 } };
const ON_MAPS = /^([nwr]\d+|os-\d+-\d+)$/; // an id that is the same in every place. Others, such as chapel, are only a place's own

const metres = ([lng, lat], [x, y]) => Math.hypot((lng - x) * 111320 * Math.cos((lat * Math.PI) / 180), (lat - y) * 110574);
const gap = ([w, s, e, n], [W, S, E, N]) => Math.hypot(Math.max(w - E, W - e, 0), Math.max(s - N, S - n, 0));

// The places in the list that could be that close, nearest first. Their `area` says about how far each reaches from its middle.
export function around(places, here) {
  const reach = (p) => 0.75 * Math.sqrt(p.area?.model || 0);
  return places
    .filter((p) => p.modelled && !p.model_in && p.id !== here.id && metres(p.at, here.at) < CLOSE + reach(p) + reach(here))
    .sort((a, b) => metres(a.at, here.at) - metres(b.at, here.at));
}

// What a place has drawn, by the ids that other places would know it by.
export const known = (ids, osm) => new Set([...ids.map((id) => id.split('/')[0]), ...osm.flatMap((some) => some.split(';'))].filter((id) => ON_MAPS.test(id)));

// Loads them one at a time, and gives each to `show` once it is ready. `place` is the page.json of the one that is open and `built` its
// model. Where two have drawn the same building or the same ground, the nearer one's is shown, and the place that is open is nearest.
export async function loadBeside(places, place, built, phone, show) {
  const slug = PLACE,
    gone = () => slug !== PLACE,
    most = phone ? MOST.phone : MOST.other,
    found = [];
  let left = most.triangles;
  for (const it of places) {
    if (found.length === most.places) break;
    try {
      const file = await filesOf(it.id),
        r = await fetch(file('near-model.json'));
      if (!r.ok) continue; // it was published before there were any
      const J = await r.json();
      if (gone()) return;
      if (!J.triangles || gap(J.extent, place.extent) > CLOSE || J.triangles > left || !sameGrid(J)) continue;
      left -= J.triangles;
      found.push({ it, J, file });
    } catch (e) {
      console.log(e); // the others can still be shown
    }
  }
  if (!found.length || gone()) return;
  // Radar sees the roofs of a town, so its ground would be metres too high there and bury them
  await joinTerrain(found.map(({ J, file }) => ({ extent: J.extent, url: file('landscape/ground.png') })));
  if (gone()) return;
  show(null);
  const ours = known(built.ids, Object.values(built.info).map(({ osm }) => osm || '')),
    areas = [place.extent],
    standing = built.box.filter((_, f) => !/^(former|inside)-/.test(built.ids[f])); // where there is a building already
  for (const { it, J, file } of found) {
    const inside = (x, y) => areas.some(([w, s, e, n]) => x > w && x < e && y > s && y < n),
      taken = (x, y) => standing.some((b) => x > b[0] && x < b[3] && y > b[1] && y < b[4]),
      // The same building, or another drawing of it. One that only the neighbour has still shows, or there would be a hole.
      leaveOut = (id, f, b) => {
        const [x, y] = J.frames[f];
        if ([...known([id], [J.osm[id] || ''])].some((one) => ours.has(one))) return true;
        return inside(J.origin[0] + x, J.origin[1] + y) && taken((b[0] + b[3]) / 2, (b[1] + b[4]) / 2);
      };
    let drawn = [];
    try {
      const [near, water] = await Promise.all([
        loadNear(J, file('near-model.bin'), leaveOut, phone ? 64 : 128),
        waterOf(file('landscape/water.json'), J.frame, areas).catch((e) => console.log(e)),
      ]);
      drawn = near.boxes;
      if (water) near.group.add(water);
      if (gone()) return near.drop();
      // Its streets and lawns. Where two places overlap, the ground is that of the one whose buildings show.
      const ground = { frame: J.frame, extent: J.extent, folder: file('landscape/*'), around: [...areas], credits: file('credits.json') };
      show({ ...near, id: it.id, extent: J.extent, ground, name: J.name, view: J.view, ...top(near.boxes, it.at) });
    } catch (e) {
      console.log(e);
    }
    for (const one of known(J.ids, Object.values(J.osm))) ours.add(one);
    areas.push(J.extent);
    standing.push(...drawn);
  }
}
// Whether its grid is ours. Northern Ireland and the Channel Islands have others.
function sameGrid({ frame, extent: [w, s] }) {
  const poly = (c, a, b) => c[0] * a + c[1] * b + c[2] * a * a + c[3] * a * b + c[4] * b * b,
    at = (f) => {
      const x = w - f.origin[0],
        y = s - f.origin[1];
      return [f.mx + poly(f.fu, x, y) * f.scale, f.my - poly(f.fv, x, y) * f.scale];
    },
    [a, b] = [at(frame), at(F)];
  return Math.hypot(a[0] - b[0], a[1] - b[1]) / F.scale < 5;
}
// Where the name of a place goes: over what stands at its spot in the list.
function top(boxes, at) {
  const [u, v] = lngLatToFlat(...at),
    near = boxes.filter((b) => u > b[0] - 5 && u < b[3] + 5 && v > b[1] - 5 && v < b[4] + 5),
    ground = elevFlat(u, v);
  return { uv: [u, v], height: Math.max(3, ...near.map((b) => b[5] - ground)) };
}
