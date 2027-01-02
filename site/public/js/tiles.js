// The map's own tiles. tile-worker.js makes them, so that the page can carry on drawing in the meantime.
import { F, file, toFlat } from './frame.js';
import { addTerrain, setTerrain } from './terrain.js';

const AT_ONCE = 2; // jobs each worker is given, so that it has one to do while the other's files arrive
const PACKS = 12; // pictures of four tiles kept ready, shared out between the workers

function hire(kind, setup) {
  const worker = new Worker(new URL('./tile-worker.js', import.meta.url), { type: 'module' }),
    waiting = [],
    spare = [], // jobs for when there is nothing else to do
    busy = new Map();
  let last = 0;
  const next = () => {
    while (waiting.length ? busy.size < AT_ONCE : spare.length && !busy.size) {
      const job = waiting.shift() || spare.shift();
      busy.set(++last, job);
      worker.postMessage({ id: last, kind, ...job.what });
    }
  };
  worker.onmessage = ({ data: { id, answer, error } }) => {
    const job = busy.get(id);
    busy.delete(id);
    if (error) job.no(new Error(error));
    else job.yes(answer);
    next();
  };
  worker.onerror = (e) => {
    // it could not start, or it stopped
    for (const job of [...busy.values(), ...waiting.splice(0)]) job.no(new Error(e.message || 'The tile worker stopped'));
    busy.clear();
  };
  // A tile that has gone out of view before its turn is never made.
  const ask = (what, signal, now = false) =>
    new Promise((yes, no) => {
      if (signal?.aborted) return no(signal.reason);
      const job = { what, yes, no };
      now ? waiting.unshift(job) : waiting.push(job);
      signal?.addEventListener('abort', () => {
        const i = waiting.indexOf(job);
        if (i < 0) return;
        waiting.splice(i, 1);
        no(signal.reason);
      });
      next();
    });
  const prepare = (whats) => {
    const none = () => {}; // the map asks again for what could not be made
    spare.splice(0, spare.length, ...whats.map((what) => ({ what: { ...what, ahead: true }, yes: none, no: none })));
    next();
  };
  const quit = () => {
    worker.terminate();
    for (const job of [...busy.values(), ...waiting.splice(0)])
      job.no(new DOMException('Another place was chosen', 'AbortError'));
    busy.clear();
    spare.length = 0;
  };
  return { ask, prepare, quit, started: ask({ setup }) };
}

// The picture of the whole country, which pipeline/nation.py paints. It is under every place, and stays when the place changes.
let nation;
export const COUNTRY = 7; // the sharpest zoom that it has
export function startNation() {
  nation = hire('ground', { frame: { origin: [0, 0] }, folder: `${location.origin}/img/country/*`, packs: PACKS });
  return nation.started;
}
export const nationTile = (z, x, y, season, signal) => nation.ask({ tile: [z, x, y, season] }, signal);

let painters = [],
  surveyor;
// `beside` is what is known already of the ground at places close by.
export async function startTiles(extent, phone, beside = []) {
  const n = phone ? 2 : Math.min(3, Math.max(1, (navigator.hardwareConcurrency || 2) - 1)),
    setup = { frame: { ...F }, extent, folder: file('landscape/*') };
  for (const worker of [surveyor, ...painters]) worker?.quit(); // those of the place before
  surveyor = hire('hills', { ...setup, beside });
  painters = Array.from({ length: n }, () => hire('ground', { ...setup, packs: Math.ceil(PACKS / n) }));
  const [heights] = await Promise.all([surveyor, ...painters].map((w) => w.started));
  setTerrain(extent, heights);
  addTerrain(beside);
}
// Four neighbouring tiles come from one picture, so the same worker makes them.
const painter = (x, y) => painters[((x >> 1) + (y >> 1)) % painters.length];
export const groundTile = (z, x, y, season, signal) => painter(x, y).ask({ tile: [z, x, y, season] }, signal);
export const hillTile = (z, x, y, signal) => surveyor.ask({ tile: [z, x, y] }, signal);

// The ground of places close by, each made by a worker of its own, which starts when some of it comes into view.
const besides = new Map();
export function joinGround(id, { frame, extent, folder, around }, phone) {
  leaveGround(id);
  let worker;
  const setup = { frame, extent, folder, around, packs: phone ? 2 : 4 };
  besides.set(id, { ask: (...job) => (worker ||= hire('ground', setup)).ask(...job), quit: () => worker?.quit() });
}
export function leaveGround(id) {
  besides.get(id)?.quit();
  besides.delete(id);
}
export const besideTile = async (id, z, x, y, season, signal) => besides.get(id)?.ask({ tile: [z, x, y, season] }, signal);

// Has the hills follow the ground of places close by, each an extent and the address of its heights. The map has to ask for them again.
export async function joinTerrain(beside) {
  const asked = surveyor,
    places = await asked.ask({ beside }, null, true); // before more hills, which would have to be made again
  if (asked === surveyor) addTerrain(places); // or another place has been chosen since
}

// Makes the hills of the whole place, and its ground at zoom `UNDER`, before the map asks for them. Without them the first
// flight across the place leaves holes in the ground, and buildings, cliffs and stones are drawn over nothing.
export const UNDER = 13;
const toMerc = (x, y) => {
  const [u, v] = toFlat(x - F.origin[0], y - F.origin[1]);
  return [F.mx + u * F.scale, F.my - v * F.scale];
};
export function prepareTiles([west, south, east, north], season, phone) {
  const corners = [toMerc(west, south), toMerc(west, north), toMerc(east, south), toMerc(east, north)],
    [left, right] = [Math.min, Math.max].map((most) => most(...corners.map((c) => c[0]))),
    [top, bottom] = [Math.min, Math.max].map((most) => most(...corners.map((c) => c[1]))),
    over = (z) => {
      const n = 2 ** z,
        all = [];
      for (let y = Math.floor(top * n); y <= bottom * n; y++)
        for (let x = Math.floor(left * n); x <= right * n; x++) all.push([z, x, y]);
      return all;
    };
  surveyor.prepare([UNDER, 14, 15].flatMap(over).map((tile) => ({ tile })));
  if (phone) return; // which has less memory
  for (const p of painters)
    p.prepare(
      over(UNDER)
        .filter(([, x, y]) => painter(x, y) === p)
        .map((tile, i) => ({ tile: [...tile, season], forget: !i })),
    );
}
