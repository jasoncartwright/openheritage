// Makes the ground pictures or the hills, away from the page. tiles.js starts these and says what to make.
import { setFrame } from './flat.js';
import { loadGround, groundTile } from './ground.js';
import { readTerrain, setTerrain, addTerrain, demTile } from './terrain.js';

let begun;
const start = {
  async ground({ frame, extent, folder, packs, around }) {
    setFrame(frame);
    await loadGround(extent, (name) => folder.replace('*', name), packs, around);
    return { tell: null };
  },
  // The page needs the same heights, but not the nation's, which are only for the map's hills.
  async hills({ frame, extent, folder, beside }) {
    setFrame(frame);
    const grids = await readTerrain(
      ['ground.png', 'ground-around.png', 'ground-nation.png'].map((name) => folder.replace('*', name)),
    );
    setTerrain(extent, grids);
    addTerrain(beside);
    return { tell: grids.slice(0, 2) };
  },
};
const make = { ground: groundTile, hills: demTile };
const kept = new Map(), // tiles made before the map asked for them. It is given copies, as it may ask again
  exact = { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }; // the colours of the hills are heights
onmessage = async ({ data: { id, kind, setup, tile, ahead, forget, beside } }) => {
  try {
    if (setup) return postMessage({ id, answer: (await (begun = start[kind](setup))).tell });
    await begun;
    if (beside) {
      const grids = await readTerrain(beside.map(({ url }) => url)),
        places = beside.map(({ extent }, i) => ({ extent, grid: grids[i] }));
      addTerrain(places);
      kept.clear();
      return postMessage({ id, answer: places });
    }
    const key = tile.join();
    if (forget) kept.clear();
    if (ahead) {
      if (!kept.has(key)) kept.set(key, await make[kind](...tile));
      return postMessage({ id });
    }
    const ready = kept.get(key),
      answer = ready ? await createImageBitmap(ready, exact) : await make[kind](...tile);
    postMessage({ id, answer }, answer ? [answer] : []);
  } catch (e) {
    postMessage({ id, error: e.message });
  }
};
