// The map, the lists of the place that is open on it, and what happens when something is tapped.
import * as ml from 'https://opencommons.uk/shared/maplibre-gl.mjs?v=6.21.0';
import {
  F,
  PLACE,
  REPOSITORY,
  setPlace,
  findLatest,
  hasHistory,
  gridIn,
  insideOf,
  itselfAt,
  modelOf,
  setFrame,
  flatToLngLat,
  gridToLngLat,
  lngLatToFlat,
  file,
  json,
} from './frame.js';
import { tagId, tagName } from './tags.js';
import { elevFlat, elevGrid, knownTerrain } from './terrain.js';
import { startNation, nationTile, startTiles, prepareTiles, groundTile, hillTile, joinGround, leaveGround, besideTile, COUNTRY, UNDER } from './tiles.js';
import { shade, whiten, DARK } from './streets.js';
import { around as closeTo, loadBeside } from './beside.js';
import { layer, addNear, forget, reframe, loadScene, unloadScene, view, screenOf, rayAt, groundHit, seasonFrom, seasonFade, snowFade, deepSnow } from './scene.js';
import { hit, prepare, describe, split, drawn, mapped, view as viewOf } from './features.js';
import { EVERY, addPlaces, allHere, everyPlace, follow as openPlace, showUpTo, loadPlaces, placeOf, showPlaces, hidePlaces, tapPlace, closePopup, country } from './places.js';
import { licence, listing, referred } from './credits.js';
import { enlarge } from './lightbox.js';
import { control, pace as paceOf } from './movements.js';
import { newShadows } from './built.js';
import { sayView, readView } from './camera-link.js';
import { lookUp, STEEPEST } from './look-up.js';
import { addGrades, addresses, chosen, ending, hasContents, howFar, inShort, isViewpoint, onMapOf, parts, size } from './guide.js';

const $ = (id) => document.getElementById(id),
  el = (tag, props = {}, ...kids) => {
    const n = document.createElement(tag);
    for (const [k, v] of Object.entries(props)) {
      if (v == null) continue;
      k in n && k !== 'list' ? (n[k] = v) : n.setAttribute(k, v);
    }
    n.append(...kids.filter((k) => k != null));
    return n;
  };
const small = matchMedia('(max-width:760px)'),
  still = matchMedia('(prefers-reduced-motion:reduce)');
const phone = small.matches || (navigator.maxTouchPoints > 1 && Math.min(screen.width, screen.height) < 820);
const SEASONS = ['Spring', 'Summer', 'Autumn', 'Winter'],
  SUMMER = 1,
  WINTER = 3;
const S = { season: SUMMER, snow: false, names: true, past: false, sel: null, walk: null, walking: 0, open: null };
let D, map, W, opt, FE, TH;
let wanted = PLACE; // the place that was asked for last, or null at /places

const step = (() => {
  let n = 0;
  const all = 5,
    show = (done) => ($('loadbar').style.width = Math.min(100, 4 + (done / all) * 96) + '%');
  const next = (t) => {
    show(++n);
    $('loadtext').textContent = t;
  };
  next.start = () => {
    n = 0;
    show(0);
    $('loadtext').textContent = 'Loading the ground';
  };
  next.part = (tiles) => show(n + tiles / (tiles + 12)); // nobody knows how many there will be
  return next;
})();
function lockWebgl() {
  try {
    return !!document.createElement('canvas').getContext('webgl2');
  } catch {
    return false;
  }
}

// Everything that can be read without the map.
async function words() {
  await findLatest();
  const [page, walks, listed, thumbs] = await Promise.all(
    ['page.json', 'landscape/walks.json', 'landscape/listed.json', 'photo/thumbs.json'].map(json),
  );
  D = {
    ...page,
    walks: addresses(walks, page.walks),
    listed,
  };
  TH = thumbs;
  for (const id in D.photos) D.photos[id].id = id;
  addGrades(D.guide, listed);
  D.parts = parts(D, D.walks);
  if (!S.all) takeOptions();
  $('name').textContent = D.name;
  const others = Object.entries(D.other_names || {}).flatMap(([lang, names]) => names.map((name) => [lang, name]));
  $('names').replaceChildren(...others.map(([lang, textContent]) => el('span', { lang, textContent })));
  $('names').hidden = !others.length;
  if (placeOf(PLACE)) tagsOf(placeOf(PLACE)); // another place in the same model may have been chosen
  $('lead').textContent = D.description;
  const official = (D.websites || []).map(website);
  if (official.length) $('websites').replaceChildren(many(official));
  $('websites').hidden = !official.length;
  if (!S.all) credit3D();
  lists();
  if (location.pathname !== HOME) $('detail').before($('load')); // the loading bar is in the part that is hidden
  if (wanted === PLACE) follows(false); // or somebody has gone back since, and this would change the address again
}
// Who to thank, and what the map is called, while a place is open.
function credit3D() {
  $('credits').href = `${HOME}/sources`;
  $('map').setAttribute('aria-label', `3D map of ${D.name}`);
  $('ground-credit').textContent = [...new Set([...D.sources, ...THANKS].map((s) => s.on_map).filter(Boolean))]
    .map((name) => `, ${name}`)
    .join('');
}

async function start() {
  if (!PLACE && location.pathname !== EVERY) throw new Error('There is no place in the address');
  if (!lockWebgl()) {
    const why = 'This browser cannot draw 3D (WebGL 2 is switched off or missing)';
    if (!PLACE) $('shown').textContent = `${why}, so there is no map.`;
    else {
      $('loadtext').textContent = `${why}, so only the lists below will work.`;
      await words();
    }
    return;
  }
  if (PLACE) return load(PLACE);
  S.all = true;
  $('map').setAttribute('aria-label', 'Map of places');
  $('tools').hidden = true;
  $('credits').href = '/sources';
  await begin();
  await everywhere(false);
}

// The map itself, with the whole country on it. There is only one, and places come and go on it.
let begun;
const FURTHEST = 3,
  LEVEL = ((90 - STEEPEST) * Math.PI) / 180,
  CLOSEST = 23.9, // about 4 metres from the ground. Layers can only show below 24
  clamp = (n, least, most) => Math.min(most, Math.max(least, n));
const BLANK = { type: 'FeatureCollection', features: [] };
const part = (u) => u.replace(/^\w+:\/\//, '').split(/[/?]/),
  blank = () => createImageBitmap(new ImageData(1, 1));
let count = 0,
  loading = false;
const got = (data) => {
  if (loading) step.part(++count);
  return { data };
};
const begin = () => (begun ||= makeMap()),
  live = () => !!map?.getLayer('dots'); // it is there, with every place on it
async function makeMap() {
  await startNation();
  ml.addProtocol('nation', async (r, { signal }) => {
    const [z, x, y, s] = part(r.url);
    return got((await nationTile(+z, +x, +y, s, signal)) ?? (await blank()));
  });
  ml.addProtocol('ground', async (r, { signal }) => {
    const [, z, x, y, s] = part(r.url);
    return got((await groundTile(+z, +x, +y, s, signal)) ?? (await blank()));
  });
  ml.addProtocol('beside', async (r, { signal }) => {
    const [id, z, x, y, s] = part(r.url);
    return got((await besideTile(id, +z, +x, +y, s, signal)) ?? (await blank()));
  });
  ml.addProtocol('hills', async (r, { signal }) => {
    const [, z, x, y] = part(r.url);
    return got(await hillTile(+z, +x, +y, signal));
  });
  map = new ml.Map({
    container: 'map',
    attributionControl: false,
    maxPitch: STEEPEST,
    maxZoom: CLOSEST,
    minZoom: FURTHEST,
    transformCameraUpdate: outside,
    // The middle of the map stays over these islands. maxBounds would keep the whole screen there, and so a wide one too
    // far in to show all of the country.
    transformConstrain: ({ lng, lat }, zoom) => ({
      center: new ml.LngLat(clamp(lng, -11, 4), clamp(lat, 48, 61.5)), // with room under Cornwall for a pop-up on a phone
      zoom: clamp(zoom, FURTHEST, CLOSEST),
    }),
    clickTolerance: 8, // pixels. With the usual 3, a click that slips a little is taken as a drag and nothing opens
    fadeDuration: 0,
    canvasContextAttributes: { antialias: true, powerPreference: 'high-performance' },
    pixelRatio: Math.min(devicePixelRatio || 1, phone ? 1.6 : 2),
    style: {
      version: 8,
      glyphs: 'https://maptiles.opencommons.uk/fonts/{fontstack}/{range}.pbf',
      sources: {
        nation: {
          type: 'raster',
          tiles: ['nation://{z}/{x}/{y}'],
          tileSize: phone ? 1024 : 512,
          minzoom: 2, // ground.js makes those below 5 from four sharper ones
          maxzoom: COUNTRY,
        },
        walk: { type: 'geojson', data: BLANK },
        sel: { type: 'geojson', data: BLANK },
        former: { type: 'geojson', data: BLANK },
      },
      layers: [
        { id: 'sea', type: 'background', paint: { 'background-color': '#102c3a' } },
        { id: 'nation', type: 'raster', source: 'nation', paint: { 'raster-fade-duration': 0 } },
        { id: 'former-fill', type: 'fill', source: 'former', paint: { 'fill-color': '#fff7e0', 'fill-opacity': 0.2 } },
        {
          id: 'former-line',
          type: 'line',
          source: 'former',
          minzoom: 14,
          layout: { 'line-join': 'round' },
          paint: { 'line-color': '#fff7e0', 'line-width': 2.5, 'line-dasharray': [2.5, 1.8] },
        }, // plan of what stood here
        {
          id: 'sel-fill',
          type: 'fill',
          source: 'sel',
          filter: ['==', ['geometry-type'], 'Polygon'],
          paint: { 'fill-color': '#1a5fb4', 'fill-opacity': 0.3 },
        },
        {
          id: 'sel-line',
          type: 'line',
          source: 'sel',
          layout: { 'line-cap': 'round', 'line-join': 'round' },
          paint: { 'line-color': '#fff', 'line-width': 4 },
        },
        {
          id: 'walk-case',
          type: 'line',
          source: 'walk',
          layout: { 'line-cap': 'round', 'line-join': 'round' },
          paint: { 'line-color': '#fff', 'line-width': 9 },
        },
        {
          id: 'walk',
          type: 'line',
          source: 'walk',
          layout: { 'line-cap': 'round', 'line-join': 'round' },
          paint: { 'line-color': '#1a5fb4', 'line-width': 5 },
        },
      ],
      sky: {
        'sky-color': '#7fa9c9',
        'horizon-color': '#bfd2de',
        'fog-color': '#a3b9c8',
        'sky-horizon-blend': 0.6,
        'horizon-fog-blend': 0.6,
        'fog-ground-blend': 1, // scene.js sets it
      },
    },
  });
  looking = lookUp(map, {
    metres: (zoom) => screens() / (512 * 2 ** zoom * F.scale),
    zoomAt: (away) => Math.log2(screens() / (512 * F.scale * away)),
    ready: () => measured && !S.all && !S.walking,
    built: () => W?.built,
    still: () => still.matches,
    room: () => !!standing?.view.inside && (W?.built.roomBox() ?? true),
  });
  // Before anything is drawn, or the map would jump aside for the panel later. A new map takes no padding itself.
  map.jumpTo(camera(D ? opening || linked(D.view) : linked({ ...country(map, pad), back: 0 })));
  map.addControl(new ml.NavigationControl({ visualizePitch: true }), 'top-right');
  compass();
  map.touchZoomRotate.enable();
  map.keyboard.enable();
  map.getCanvas().setAttribute('aria-label', 'Map. Arrow keys move, plus and minus zoom, Shift with arrow keys turns and tilts.');
  window.addEventListener('resize', () => {
    map.resize(); // it would only see the new size later, and until then it has the camera somewhere else, perhaps under the ground
    fit();
    looking.again();
    far();
  });
  box = el('div', { className: 'labels' });
  map.getCanvasContainer().append(box);
  map.on('render', place);
  map.on('error', (e) => e.error?.name !== 'AbortError' && console.log('map:', e.error?.message || e));
  map.on('click', tap);
  map.on('wheel', wheel);
  map.on('movestart', (e) => {
    if (!e.aimed) aim = null;
    if (e.originalEvent) touched = true;
    if (e.originalEvent || e.aimed || e.compass || e.own) own = true;
    else if (e.going) own = false;
  });
  // Dragging the compass says nothing about where it came from
  for (const turn of ['rotatestart', 'pitchstart']) map.on(turn, (e) => !e.going && !S.walking && (own = true));
  map.on('moveend', () => (landing = null));
  map.on('moveend', keepView);
  map.on('dragstart', () => S.walking && stop(false));
  map.getCanvas().addEventListener('webglcontextlost', () => {
    $('load').hidden = false;
    $('loadtext').textContent = 'The graphics card ran out of room. Reload the page to carry on.';
  });
  await new Promise((r) => map.once('load', r));
  addPlaces(map, enter, pad, async () => small.matches && $('panel').classList.contains('up') && sheetTo(''));
  upTo();
  pace();
}

// Puts a place on the map, in place of the one before.
async function load(slug) {
  busy = true;
  try {
    await bring(slug);
  } finally {
    busy = false;
  }
}
async function bring(slug) {
  const other = () => wanted && wanted !== slug; // somebody has chosen another one since
  // To a place close by, what is on the map stays there. A phone hasn't the memory for two whole models.
  const hop = W && NEAR.some((near) => near.id === slug),
    ground = hop ? knownTerrain().filter(({ extent }) => extent.join() !== NEAR.find((near) => near.id === slug).extent.join()) : [];
  clear(hop ? new Map([...(phone ? [] : [[PLACE, W.built.group]]), ...NEAR.map((near) => [near.id, near.group])]) : undefined);
  setPlace(slug);
  HOME = homeOf(slug);
  step.start();
  count = 0;
  loading = true;
  await words();
  if (other()) return;
  setFrame(D.frame);
  reframe();
  framed = true;
  whenSwitch();
  const direct = !begun, // the address was this place's, so the map opens on it
    base = begin();
  await startTiles(D.extent, phone, ground);
  measured = !other();
  const scones = D.organisations?.some((o) => o.id === 'national-trust');
  step(scones ? 'Baking the scones' : 'Loading the map');
  await base;
  if (other()) return;
  await whereItIs();
  if (other()) return;
  loading = false;
  lay(slug);
  if (direct && !touched) {
    const to = camera(opening || linked(D.view)); // a viewpoint needs the heights to say where that is
    looking.release({ pitch: to.pitch, jumps: true });
    map.jumpTo({ elevation: elevFlat(...lngLatToFlat(...to.center)), ...to }); // as high as the ground there, which takes longer to load
  }
  names();
  upTo();
  step('Planting the trees');
  opt ||= phone
    ? { shadow: 1024, texture: 256, leafSize: 128, near: 65, mid: 290, far: 1200, herb: 130 }
    : { texture: 512, leafSize: 256, near: 130, mid: 420, far: 1900, herb: 260, grass: groundLook };
  far();
  if (!map.getLayer(layer.id)) map.addLayer(layer, 'dots');
  const [w, fe, tags] = await Promise.all([
    loadScene(opt, D, () => step('Putting up the buildings')),
    json('landscape/features.json'),
    json('landscape/buildings.json'),
  ]);
  await whereItIs(); // it can have been chosen while this was loading
  if (other()) return;
  W = w;
  layRivers(w.water.userData.beyond);
  forget(slug); // the simple copy of it
  layGround();
  FE = fe;
  prepare(FE, tags, D, W.built);
  layButtons();
  W.plants.visible = $('t-trees').checked;
  seasonFrom(S.season, S.season); // it can be in the address, or chosen while this was loading
  seasonFade(1);
  snowFade(+snowing());
  far();
  $('load').hidden = true;
  ready();
  window.heritage = { map, W, S, near: NEAR, go, open, stand: (v) => looking.raised(stand(v)), room: (v) => showInside(roomOf(v)), view, D };
  loadPlaces() // the others, for when somebody looks further out
    .then(() => beside(slug))
    .catch((e) => console.log(e));
  if (S.all) return; // and it is there if somebody comes back to it
  if (S.past) {
    const here = S.pastHere;
    showPast(true);
    S.pastHere = here;
  }
  arriving = direct;
  if (S.open) {
    // again, now that there is a model to describe and somewhere to fly to
    const top = $('main-content').scrollTop;
    open({ ...S.open, key: false }, S.early, null);
    $('main-content').scrollTop = top;
  } else follows(false);
  if (!S.moved && !(hop && own)) go(linked(D.view), hop ? 1200 : 6500);
  if (arriving && touched) keepView(); // it wasn't kept while this was loading
  arriving = false;
  hint();
}
// Shows what stands at the places close by. They come last, so nobody waits for them.
const ALONE = location.search === '?pictures'; // pipeline/camera.py wants the same picture every time
let NEAR = [];
async function beside(slug) {
  const here = placeOf(slug);
  try {
    if (slug === PLACE) liftBeside(); // its own ground is there now
    if (!here || ALONE || slug !== PLACE) return;
    await loadBeside(closeTo(everyPlace(), here), D, W.built, phone, (near) => {
      if (!near) return map.getSource(hills).setTiles([`${hillsOf(slug)}?beside`]);
      layBeside(near.id, near.ground);
      NEAR.push(near);
      addNear(near);
      nameNear(near);
      about(near);
    });
  } finally {
    if (slug === PLACE) forget(); // what was left of the others
  }
}
// Who to thank for what is shown of a place close by, and what its buildings are called. Only its own page says.
async function about(near) {
  try {
    const r = await fetch(near.page);
    if (!r.ok) throw new Error(`${near.page} ${r.status}`);
    const { sources, guide } = await r.json();
    if (!NEAR.includes(near)) return; // another place has been chosen
    THANKS.push(...sources);
    if (!S.all) credit3D();
    const named = new Set([near.name, ...D.guide.map((p) => p.name)]);
    near.guide = guide.filter((p) => p.group === 'Buildings' && !p.former && near.has.has(p.model));
    // A statue is too small to be named from another place. Parliament Square has twelve.
    const large = ({ model, height }) => height > 10 || near.has.get(model) > 8;
    nameThings(
      near,
      near.guide.filter((p) => !named.has(p.name) && large(p)),
    );
  } catch (e) {
    console.log(e);
  }
}
// The ground of the places close by, over the blurred surroundings of the one that is open.
let GROUNDS = [], // their ids
  THANKS = []; // and the sources of what is shown of them
const besideOf = (id) => `beside://${id}/{z}/{x}/{y}?${groundLook()}`;
function layBeside(id, ground) {
  joinGround(id, ground, phone);
  const { frame, extent } = ground,
    at = extent.map((v, i) => v - frame.origin[i % 2]),
    corners = [0, 2].flatMap((i) => [1, 3].map((k) => gridIn(frame, at[i], at[k]))),
    [lngs, lats] = [0, 1].map((k) => corners.map((c) => c[k]));
  map.addSource(`beside-${id}`, {
    type: 'raster',
    tiles: [besideOf(id)],
    tileSize: phone ? 1024 : 512,
    bounds: [Math.min(...lngs), Math.min(...lats), Math.max(...lngs), Math.max(...lats)],
    minzoom: UNDER,
    maxzoom: 19,
  });
  map.addLayer({ id: `beside-${id}`, type: 'raster', source: `beside-${id}`, paint: { 'raster-fade-duration': 0 } }, 'water');
  GROUNDS.push(id);
}
// Takes them off again, but for one that is being gone to, whose own ground takes a while.
function liftBeside(but) {
  for (const id of GROUNDS) {
    if (id === but) continue;
    map.removeLayer(`beside-${id}`);
    map.removeSource(`beside-${id}`);
    leaveGround(id);
  }
  GROUNDS = GROUNDS.filter((id) => id === but);
  THANKS = [];
}
// The rivers of a place go on past its edge in the same colour, over the country's own water and under its roads.
function layRivers(beyond) {
  if (!beyond) return;
  map.addSource('beyond', { type: 'geojson', data: beyond.data, tolerance: 0.2 });
  const paint = { 'fill-color': beyond.colour, 'fill-opacity': ['interpolate', ['linear'], ['zoom'], 11, 0, 12.5, 1] };
  map.addLayer({ id: 'beyond', type: 'fill', source: 'beyond', minzoom: 11, paint }, 'open-sea');
}
// The ground and hills of a place, which replace those of the place before.
let hills;
const hillsOf = (slug) => `hills://${slug}/{z}/{x}/{y}`;
function lay(slug) {
  for (const id of ['under', 'ground'])
    if (map.getLayer(id)) {
      map.removeLayer(id);
      map.removeSource(id);
    }
  layGround();
  const picture = { type: 'raster', tiles: [tiles()], tileSize: phone ? 1024 : 512 },
    paint = { 'raster-fade-duration': 0 };
  map.addSource('under', { ...picture, minzoom: UNDER, maxzoom: UNDER });
  map.addSource('ground', { ...picture, minzoom: phone ? COUNTRY : COUNTRY + 1, maxzoom: 19 });
  map.addLayer({ id: 'under', type: 'raster', source: 'under', paint }, 'water'); // seen until sharper ground is ready
  map.addLayer({ id: 'ground', type: 'raster', source: 'ground', paint }, 'water');
  if (map.getLayer('beyond')) map.removeLayer('beyond'), map.removeSource('beyond');
  liftBeside(slug);
  for (const id of GROUNDS) map.moveLayer(`beside-${id}`, 'water');
  const before = hills;
  hills = `hills-${slug}`;
  if (before !== hills) {
    const heights = {
      type: 'raster-dem',
      tiles: [hillsOf(slug)],
      tileSize: 256,
      maxzoom: 15,
      encoding: 'terrarium',
    };
    map.addSource(hills, heights);
    map.setTerrain({ source: hills, exaggeration: 1 });
    if (before) map.removeSource(before);
  }
  map.getSource('former').setData(formerPlan());
}
// Takes the place that was open off the map.
function clear(keep) {
  if (S.past) showPast(false);
  if (map) {
    if (S.walking) stop();
    looking.down();
    mark(null);
    walk(null);
    map.getSource('former').setData(BLANK);
  }
  for (const l of L.splice(0)) l.n.remove();
  takeButtons();
  pin.uv = null;
  unloadScene(keep);
  if (map && !keep) liftBeside();
  framed = measured = false;
  standing = null;
  NEAR = [];
  D = W = FE = TH = whenMenu = null;
  Object.assign(S, { sel: null, walk: null, open: null, inside: null, moved: false, top: 0, list: null, kind: null });
  const when = $('when').cloneNode(false); // without its menu, and what that listens for
  when.hidden = true;
  $('when').replaceWith(when);
}

// ---------- going between places, and to the map of them all
let queue = Promise.resolve(), // places load one at a time, because they share the map and everything on it
  busy = false, // while one of them does
  from = null; // how the map of them all was left, to go back to
const failed = (e) => {
  console.error(e);
  $('load').hidden = false;
  $('loadtext').textContent = PLACE
    ? 'Something did not load, so the 3D map cannot be shown. Reload the page to try again.'
    : 'No place was chosen. Add one to the end of the address, such as /clumber-park';
};
// The dots, roads and towns only show from further out than a place opens, or everywhere on the map of them all.
function upTo() {
  if (S.all) showUpTo();
  else if (D) showUpTo((view.top = Math.min(OUT, D.view.zoom - 1.2)));
  if (S.all) {
    view.top = 24;
    shade(map, 0);
  } else if (D) dusk();
  // The ground of the last place stays on the map of them all, and gives way to the streets there as the picture of the country does
  const seen = S.all ? ['interpolate', ['linear'], ['zoom'], 10.5, 1, OUT, 0] : 1;
  for (const id of ['under', 'ground']) if (map.getLayer(id)) map.setPaintProperty(id, 'raster-opacity', seen);
}
// Makes the country round a place as dark as the place's own ground, which comes from other pictures, so that one can run into the
// other. It compares the two over one tile.
const DUSK = 10; // the zoom of the tile
async function dusk() {
  const slug = PLACE,
    [x, y] = ((at) => [at.x, at.y])(ml.MercatorCoordinate.fromLngLat(D.view.center)).map((v) => Math.floor(v * 2 ** DUSK)),
    parts = 2 ** (DUSK - COUNTRY), // tiles along the side of one of the country's
    pixels = (picture, left = 0, top = 0, share = 1) => {
      const g = new OffscreenCanvas(64, 64).getContext('2d'),
        side = picture?.width / share;
      if (picture) g.drawImage(picture, left * side, top * side, side, side, 0, 0, 64, 64);
      return g.getImageData(0, 0, 64, 64).data;
    };
  try {
    const [ground, country] = await Promise.all([
        groundTile(DUSK, x, y, 'summer'),
        nationTile(COUNTRY, Math.floor(x / parts), Math.floor(y / parts)),
      ]),
      own = pixels(ground),
      all = pixels(country, x % parts, y % parts, parts);
    let light = 0,
      wanted = 0,
      n = 0;
    for (let i = 0; i < own.length; i += 4) {
      if (own[i + 3] < 250 || all[i + 2] > all[i + 1]) continue; // it has none there, or that is the sea
      wanted += own[i + 1];
      light += all[i + 1];
      n++;
    }
    const dark = parseInt(DARK.slice(3, 5), 16);
    if (S.all || slug !== PLACE) return; // somebody has gone elsewhere since
    shade(map, n && Math.min(0.7, Math.max(0, (light - wanted) / (light - dark * n))));
  } catch (e) {
    console.log(e); // it is only paler
  }
}
// Who made the model of the place that is open, its videos and the places around it. The Worker puts them in the
// page of each place, so for a place that was opened from another one's page they come from there. The page of a building or a photo has none.
const PANELS = ['videos', 'nearby', 'maker'].map($);
let around = null; // the place whose they are to be
async function under(id) {
  around = id;
  for (const box of PANELS) box.hidden = !id || box.dataset.of !== id || !box.children.length;
  if (PANELS[0].hidden) for (const video of PANELS[0].querySelectorAll('video')) video.pause();
  if (!id || PANELS.every((box) => box.dataset.of === id)) return;
  try {
    const answer = await fetch(homeOf(id));
    if (!answer.ok) throw new Error(`${id} ${answer.status}`);
    const page = new DOMParser().parseFromString(await answer.text(), 'text/html');
    if (around !== id) return; // another place has been opened since
    for (const box of PANELS) {
      box.replaceChildren(...[...page.getElementById(box.id).childNodes].map((n) => document.importNode(n, true)));
      box.dataset.of = id;
      box.hidden = !box.children.length;
    }
  } catch (e) {
    console.log(e); // the rest of the panel is there without it
  }
}
$('nearby').onclick = (e) => {
  const id = e.target.closest('[data-place]')?.dataset.place; // the others have no model, and a page with no map
  if (!id || !live()) return;
  S.top = 0; // it is a different page, so it starts at the top
  openPlace(e, id);
};
// The Worker puts them in the page of the place that it is asked for.
function tagsOf(place) {
  const tags = (place?.tags || []).map((tag) => el('a', { href: `/tag/${tagId(tag)}`, textContent: tagName(tag) }));
  $('tags').replaceChildren(el('h2', { textContent: 'More places like this' }), el('p', {}, many(tags)));
  $('tags').hidden = !tags.length;
}
// Opens a place that has a model or is in one. `address` is whether it needs a step in the browser's history, or has one already.
// `inside` is for something in it that is to be open: its address, and its view if that is known.
function enter(id, address = true, inside = null) {
  const path = inside?.path ?? homeOf(id),
    slug = modelOf(id);
  // Until the list has come, nothing here knows whose model shows another place, but that place's own page does
  if (!live() || (address && !allHere())) return location.assign(path);
  if (S.all) {
    from = { center: map.getCenter(), zoom: map.getZoom(), pitch: map.getPitch(), bearing: map.getBearing(), own };
    S.all = false;
    $('every').hidden = true;
    $('tools').hidden = false;
    hidePlaces();
  }
  wanted = slug;
  if (address && location.pathname !== path) {
    const kept = ['season', 'snow'].map((name) => [name, OPTIONS[name].say()]).filter(([, value]) => value);
    history.pushState(null, '', kept.length ? `${path}?${new URLSearchParams(kept)}` : path);
    at = spot(); // so that Back is noticed while it loads
  }
  if (slug === PLACE && D && (W || busy)) {
    // it is still there
    credit3D();
    upTo();
    layGround();
    snowFade(+snowing());
    takeOptions();
    S.moved = false;
    follows(true);
    if (W && !S.moved) go(address ? D.view : linked(D.view));
    if (W) hint();
    return;
  }
  const it = placeOf(id),
    near = W && NEAR.find((one) => one.id === slug);
  $('detail').hidden = true;
  $('home').hidden = false;
  $('home').querySelector('.about').after($('load'));
  $('load').hidden = false;
  $('main-content').scrollTop = 0;
  for (const id of ['names', 'websites']) $(id).hidden = true;
  tagsOf(it);
  under(id);
  $('lists').replaceChildren();
  $('model').hidden = true;
  $('name').textContent = it?.name || '';
  $('lead').textContent = it?.description || '';
  document.title = it ? `${it.name} - OpenHeritage` : 'OpenHeritage';
  step.start();
  if (near) go(inside?.view ?? near.view, 4000);
  else if (it) go({ center: it.at, zoom: 9, pitch: 0, bearing: 0 }, 2500); // nearer, while it loads
  $('main-content').focus({ preventScroll: true });
  queue = queue
    .then(() => wanted === slug && !(W && PLACE === slug) && load(slug)) // it can have been loading already
    .catch((e) => wanted === slug && failed(e));
}
// The map of every place. The place that was open stays on it, further in.
async function everywhere(address = true) {
  const back = !S.all;
  if (back) {
    if (S.walking) stop();
    if (S.past) showPast(false);
    showInside(null);
    S.sel = S.open = standing = null;
    mark(null);
    if (S.walk) walk(null);
    S.all = true;
    layGround();
    snowFade(0);
    if (address) history.pushState(null, '', EVERY);
  }
  wanted = null;
  under(null);
  at = spot();
  shown = thing();
  $('home').hidden = $('detail').hidden = $('tools').hidden = $('hint').hidden = true;
  $('every').hidden = false;
  $('main-content').scrollTop = 0;
  $('map').setAttribute('aria-label', 'Map of places');
  $('ground-credit').textContent = '';
  $('credits').href = '/sources';
  document.querySelector('link[type="application/json"]')?.setAttribute('href', '/places.geojson');
  document.title = 'Map of places - OpenHeritage';
  upTo();
  if (small.matches && $('panel').classList.contains('down')) sheetTo('');
  const flat = { pitch: 0, bearing: 0, back: 0 },
    fly = (v, ms = 2500) => go({ ...flat, ...v }, ms);
  try {
    const view = await showPlaces(fly);
    if (!S.all) return; // a place was chosen meanwhile
    if (view || back) fly(linked(view || from || country()), back ? 2500 : 0);
    if (back) $('every').querySelector('h1').focus({ preventScroll: true });
  } catch (e) {
    console.log(e);
    if (back) return location.assign(EVERY + location.search);
    $('shown').textContent = 'The places could not be loaded. Reload the page to try again.';
  }
}
// Shows what the address says, after Back or Forward.
function arrive() {
  if (location.pathname === EVERY) return everywhere(false);
  const id = decodeURIComponent(location.pathname.split('/')[2]);
  if (S.all || modelOf(id) !== wanted) return enter(id, false);
  if (!D) return; // it is loading, and looks at the address when it can
  takeOptions();
  if (thing() !== shown) return follows(true);
  at = spot(); // only the options changed, so the panel and the camera stay as they are
  keepView();
  freshen();
}
document.querySelector('.back.all').onclick = (e) => {
  if (!live() || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
  e.preventDefault();
  everywhere();
};
const ready = () => W && prepareTiles(D.extent, groundLook(), phone);
const tiles = () => `ground://${PLACE}/{z}/{x}/{y}?${groundLook()}`;
function pad() {
  // The panel of a phone covers the ground in front of a viewpoint. Above the panel there wouldn't be room for what it is for.
  return small.matches ? { left: 0, top: 0, right: 0, bottom: standing ? 0 : sheet() } : { left: 368, top: 0, right: 0, bottom: 0 };
}
function sheet() {
  return small.matches ? Math.min($('panel').offsetHeight, $('stage').clientHeight * 0.46) : 0;
}
function fit() {
  document.documentElement.style.setProperty('--sheet', $('panel').offsetHeight + 'px');
  if (standing && map?.isMoving()) return; // it is on its way there, and this would stop it
  if (standing && W && !own) {
    const to = camera(standing.view); // or a taller window would be further back
    looking.release({ pitch: to.pitch, jumps: true });
    return void map.jumpTo(to, { going: true });
  }
  map?.setPadding(pad());
}
function far() {
  if (!opt) return;
  const H = $('stage').clientHeight;
  opt.far = (phone ? 420 + H * 0.95 : 420 + H * 1.68) * (opt.cut || 1);
  if (W) {
    W.plants.mat.uniforms.uFar.value = opt.far;
    map.triggerRepaint();
  }
}
let opening = null, // the view of what the address says, if that isn't the whole place, for when there is a map
  arriving = false, // while a place that the map opened on is finished, so there is nowhere to fly from
  touched = false; // somebody has moved the map
let standing = null, // the viewpoint that the camera was sent to, for as long as that is open
  framed = false, // whether metres on the ground can be worked out for this place yet,
  measured = false; // and how high it is
// The camera of a viewpoint: on the spot, turned to what it is for. The others are as they come. It looks at the ground, and what is
// far away is in the top half of the picture, unless the viewpoint says how high above the ground to look. Then that is in the middle,
// and the camera may look up to it. The rest is then as look-up.js has it: where the camera would be if it looked as low as STEEPEST.
function stand({ from, to, height = 1.6, to_height: above, ...v }) {
  if (!from) return v;
  if (!framed) return { center: from, zoom: 19, pitch: 60, bearing: 0, back: 0 }; // there is no map to show it on yet
  const [a, b] = [from, to].map((at) => lngLatToFlat(...at)),
    ahead = [b[0] - a[0], b[1] - a[1]],
    far = Math.hypot(...ahead),
    turn = Math.atan2(...ahead),
    high = (at) => (measured ? elevFlat(...at) : 0),
    eye = [...a, high(a) + height],
    wanted = Math.atan2(eye[2] - high(b) - (above ?? 0), far),
    down = Math.max(wanted, LEVEL),
    way = [Math.sin(turn) * Math.cos(down), Math.cos(turn) * Math.cos(down), -Math.sin(down)],
    hit = measured && groundHit({ o: eye, d: way }, 20000, -Infinity),
    t = hit ? hit.t : height / Math.sin(down), // as if it were flat, until the heights are there
    center = flatToLngLat(a[0] + way[0] * t, a[1] + way[1] * t);
  return {
    center,
    zoom: Math.log2(screens() / (512 * F.scale * t)),
    pitch: 90 - ((above == null ? down : wanted) * 180) / Math.PI,
    bearing: (turn * 180) / Math.PI,
    back: 0,
  };
}
// A view, a little further out on smaller screens unless it says how far `back`.
const smaller = () => (small.matches ? 0.75 : $('stage').clientWidth < 1000 ? 0.35 : 0),
  camera = (view) => {
    const { own, back = smaller(), ...v } = stand(view);
    return { ...looking.raised({ ...v, zoom: v.zoom - back }), padding: pad() };
  };
// Move the camera to a view. If it is the visitor's `own`, and not that of what is open, the address says it.
function go(v, ms = 3200) {
  if (!map) return void (opening = v);
  if (arriving && touched) return; // it stays where they put it
  const why = v.own ? { own: true } : { going: true },
    jumps = still.matches || arriving,
    view = stand(v),
    up = !jumps && view.pitch > STEEPEST,
    to = camera(up ? { ...view, pitch: STEEPEST } : view);
  const high = looking.release({ pitch: to.pitch, then: up && view.pitch, to: to.center, jumps, data: why });
  if (jumps) map.jumpTo(to, why);
  else {
    const low = map.getCenterElevation();
    map.flyTo({ ...to, duration: ms, essential: true, curve: 1.3 }, why);
    if ((v.from && measured) || high)
      landing = { low, high: measured && !S.all ? elevFlat(...lngLatToFlat(...to.center)) : 0, start: performance.now(), ms };
  }
}
// The map only knows how high the ground is where it has loaded it, and until then a flight ends as high as where it began. That is
// nothing from far away, but a long drop for somebody standing there. So this says how high the ground is on the way to a viewpoint,
// and on the way from a view that looked up, whose middle was in the air.
let landing = null;
const lands = () => {
  if (!landing) return {};
  const left = 1 - clamp((performance.now() - landing.start) / landing.ms, 0, 1);
  return { elevation: landing.high + (landing.low - landing.high) * left ** 3 };
};
// Once a visitor has moved the map, where the camera is stays in the address after the #, so that a link shows exactly the same.
// The address of a view that comes with a place or a building needs nothing more. Moving isn't a step that Back undoes.
let looking = null, // what lets the camera look up
  own = false, // whether the camera is where the visitor put it
  keeping;
// The shorter side of the part of the map that the panel leaves free, in pixels. What fits in it here has to fit on other screens.
// From a spot where it looks up, the camera can't stand further back on a smaller screen, so only the height of the window counts.
const room = (pitch = 0) => {
  if (pitch > STEEPEST) return Math.max(100, $('stage').clientHeight);
  const { left, bottom } = pad();
  return Math.max(100, Math.min($('stage').clientWidth - left, $('stage').clientHeight - bottom));
};
const viewHere = () => readView(location.hash, room),
  linked = (v) => viewHere() || v, // what the address says goes before the view that something comes with
  hashHere = () => (viewHere() ? location.hash : ''); // and not that of the skip link
function viewNow() {
  const up = looking.said();
  if (up) return { ...up, lng: up.center[0], lat: up.center[1] };
  return { ...map.getCenter(), zoom: map.getZoom(), bearing: map.getBearing(), pitch: map.getPitch() };
}
function keepView() {
  clearTimeout(keeping);
  keeping = setTimeout(() => {
    // Browsers only allow so many changes to the address, so it waits until the map is still
    if (map.isMoving() || S.walking || (busy && !S.all)) return;
    const hash = own ? sayView(viewNow(), room(map.getPitch())) : '';
    if (hash !== hashHere()) history.replaceState(history.state, '', location.pathname + location.search + hash);
  }, 300);
}
// Keeps the camera out of buildings and above stones, however far somebody zooms in. Where it would be inside something, or
// a wall would be less than 3 metres in front of it, it stays further back.
function outside({ center, zoom, pitch, bearing, elevation: loaded }) {
  const known = lands(),
    { elevation = loaded } = known;
  if (!W || zoom < 15 || looking.keeps() || standing?.view.inside) return known;
  const [tilt, turn] = [pitch, bearing].map((a) => (a * Math.PI) / 180),
    back = [-Math.sin(turn) * Math.sin(tilt), -Math.cos(turn) * Math.sin(tilt), Math.cos(tilt)], // from the ground to it
    away = screens() / (512 * 2 ** zoom * F.scale),
    ground = [...lngLatToFlat(center.lng, center.lat), elevation],
    at = (far) => ground.map((v, k) => v + back[k] * far),
    ahead = Math.min(3, away);
  let far = away + W.built.wayOut(at(away - ahead), back, 0);
  far += W.built.wayOut(at(far), back, 0.4);
  if (W.rocks)
    for (let tries = 0; tries < 40; tries++) {
      const [u, v, z] = at(far),
        low = W.rocks.top(u, v) + 1 - z;
      if (low <= 0) break;
      far += Math.max(0.2, low / 2);
    }
  return far > away ? { ...known, zoom: zoom - Math.log2(far / away) } : known;
}
// By itself the map zooms towards the ground behind the pointer, and so past anything tall. When the wheel or trackpad starts
// on a building, this goes straight to that spot instead, and keeps to it until the pointer or the map is moved.
function wheel(event) {
  const e = event.originalEvent;
  if (e.deltaY) own = touched = true; // MapLibre doesn't say that a move came from the wheel
  if (looking.is()) event.preventDefault();
  if (!W || !view.ready || map.getZoom() < 15 || !e.deltaY || e.shiftKey) return;
  if (!aim || Math.hypot(e.clientX - aim.x, e.clientY - aim.y) > 10) {
    const box = map.getCanvas().getBoundingClientRect(),
      ray = rayAt(e.clientX - box.left, e.clientY - box.top),
      hit = W.built.pick(ray.o, ray.d, groundHit(ray)?.t ?? 1e4);
    aim = hit && {
      x: e.clientX,
      y: e.clientY,
      far: hit.t,
      way: ray.d,
      on: ray.o.map((v, k) => v + ray.d[k] * hit.t),
      now: 0, // how many times the distance has been halved
      goal: 0,
    };
  }
  if (!aim) {
    if (looking.is()) looking.forward(-clamp(e.deltaY * (e.deltaMode === 1 ? 40 : 1), -200, 200) / 300, { own: true });
    return;
  }
  event.preventDefault();
  // As much for each turn of a wheel or slide on a trackpad as MapLibre does, which tells them apart like this too
  const delta = e.deltaY * (e.deltaMode === 1 ? 40 : 1),
    since = e.timeStamp - (aim.time ?? -1e3);
  aim.time = e.timeStamp;
  if (e.deltaMode === 1 || delta % 4.000244140625 === 0) aim.slide = false;
  else if (Math.abs(delta) < 4) aim.slide = true;
  else if (since > 400) aim.slide = null;
  else aim.slide ??= Math.abs(since * delta) < 200;
  const step = Math.log2(2 / (1 + Math.exp(-Math.abs(delta) * (aim.slide ? 1 / 100 : 1 / 450))));
  aim.goal = Math.min(aim.goal - Math.sign(delta) * step, Math.log2(Math.max(1, aim.far / BESIDE)));
  if (!aim.drawing) approach(aim, performance.now());
}
const BESIDE = 1.5; // metres from what the pointer is on
let aim = null;
function approach(to, before) {
  to.drawing = requestAnimationFrame((time) => {
    to.drawing = 0;
    if (aim !== to || !W) return;
    const left = to.goal - to.now,
      done = still.matches || Math.abs(left) < 0.003;
    const now = done ? to.goal : to.now + left * (1 - Math.exp(-Math.max(0, time - before) / 90)),
      far = to.far / 2 ** now,
      eye = to.on.map((v, k) => v - to.way[k] * far);
    if (looking.is()) {
      to.now = now;
      looking.stand(eye, { aimed: true });
      return void (done || approach(to, time));
    }
    const [tilt, turn] = [map.getPitch(), map.getBearing()].map((a) => (a * Math.PI) / 180),
      ahead = [Math.sin(turn) * Math.sin(tilt), Math.cos(turn) * Math.sin(tilt), -Math.cos(tilt)],
      ground = groundHit({ o: eye, d: ahead });
    // What is in the middle of the view has to be on the ground for the map, and no nearer than its closest zoom
    const zoom = ground && Math.log2(screens() / (512 * F.scale * ground.t));
    if (!ground || zoom > map.getMaxZoom() || zoom < 14) {
      to.goal = to.now;
      return;
    }
    to.now = now;
    map.jumpTo({ center: flatToLngLat(...ground.at), zoom, elevation: elevFlat(...ground.at) }, { aimed: true });
    if (!done) approach(to, time);
  });
}
// How far the camera is from the middle of the view, in pixels
const screens = () => ($('stage').clientHeight * 0.5) / Math.tan((map.getVerticalFieldOfView() * Math.PI) / 360);
// The compass faces north and looks straight down, and a second press goes back to how the map was turned before.
function compass() {
  let before = null;
  map.resetNorthPitch = () => {
    const now = { bearing: map.getBearing(), pitch: map.getPitch() },
      flat = Math.abs(now.bearing) < 0.5 && now.pitch < 0.5,
      to = before || (flat && D && !S.all ? { bearing: D.view.bearing, pitch: D.view.pitch } : { bearing: 0, pitch: 0 });
    before = before || flat ? null : now;
    if (looking.is() || to.pitch > STEEPEST) looking.glideTo(to.pitch, to.bearing, 1000, { compass: true });
    else map.easeTo({ ...to, duration: 1000 }, { compass: true });
  };
  const turned = (e) => {
    if (!e.compass) before = null;
  };
  map.on('rotatestart', turned);
  map.on('pitchstart', turned);
  const button = document.querySelector('.maplibregl-ctrl-compass');
  button.title = 'Face north, or turn back';
  // MapLibre tilts the needle as much as the map, and so nothing of it shows when that is level
  const needle = () => {
    const tilt = Math.min(75, map.getPitch());
    button.firstElementChild.style.transform = `scale(${1 / Math.cos((tilt * Math.PI) / 180) ** 0.5}) rotateX(${tilt}deg) rotateZ(${-map.getBearing()}deg)`;
  };
  map.on('pitch', needle);
  map.on('rotate', needle);
  button.setAttribute('aria-label', button.title);
}
// Says how to turn the map, which nothing on the screen shows, on the first few visits or until somebody does it or closes this.
// How often it has been shown is the only thing kept in the browser, and opencommons.uk/privacy says so.
function hint() {
  const ENOUGH = 3,
    kept = 'times-shown-how-to-turn';
  let times = 0;
  const keep = (n) => {
    times = n;
    try {
      localStorage.setItem(kept, n);
    } catch {} // some browsers don't allow it, and then it is shown every time
  };
  try {
    times = +localStorage.getItem(kept) || 0;
  } catch {}
  if (times >= ENOUGH || hint.said) return;
  hint.said = true;
  const key = (textContent) => el('kbd', { textContent }),
    mac = /mac/i.test(navigator.userAgentData?.platform || navigator.platform),
    words = matchMedia('(pointer: coarse)').matches
      ? ['Twist two fingers to turn the map. Slide both up or down to tilt it.']
      : [
          'Hold ',
          key(mac ? '⌃ Control' : 'Ctrl'),
          ' and drag to turn and tilt the map, or use ',
          key('Shift'),
          ' and the arrow keys.',
        ];
  let done = false;
  const box = $('hint'),
    end = () => {
      if (done) return;
      done = box.hidden = true;
      keep(ENOUGH);
      map.triggerRepaint();
    },
    turned = (e) => {
      if (e.originalEvent) end(); // and not when the map was flown somewhere
    },
    show = () => {
      if (done || S.all) return;
      box.hidden = false;
      keep(times + 1);
      map.triggerRepaint();
    };
  $('hinttext').replaceChildren(...words);
  $('hintclose').onclick = end;
  map.on('rotatestart', turned);
  map.on('pitchstart', turned);
  // It comes once the map has arrived.
  setTimeout(() => (map.isMoving() ? map.once('moveend', show) : show()), 500);
}
// steady the frame rate on slower machines by drawing a little less
function pace() {
  let t0 = 0,
    a = [],
    lvl = 0;
  map.on('render', () => {
    const t = performance.now();
    if ((map.isMoving() || movers.some(({ it }) => it.moving)) && t - t0 < 400) a.push(t - t0);
    t0 = t;
    if (a.length < 45) return;
    a.sort((x, y) => x - y);
    const m = a[22];
    a = [];
    if (m < 42 || lvl >= 4 || (lvl && !opt)) return; // there are no plants to draw less of until a place has been opened
    lvl++;
    if (lvl === 1) map.setPixelRatio(Math.max(1, map.getPixelRatio() * 0.66));
    else if (lvl === 2) {
      opt.near *= 0.5;
      opt.mid *= 0.5;
      opt.herb *= 0.6;
      opt.grass = null;
      if (W?.grass) W.grass.on = false;
    } else if (lvl === 3) {
      opt.cut = 0.7;
      far();
    } else map.setPixelRatio(0.75);
  });
}

// ---------- buttons that move something in the model, such as a bridge. Each shows while what it moves can be seen
let movers = [];
function layButtons() {
  let shaded = 0;
  const draw = (last) => {
    const now = performance.now();
    if (last || now - shaded > 120) {
      newShadows(); // they take as long to draw as the buildings do, so they come a little behind
      shaded = now;
    }
    map.triggerRepaint();
  };
  movers = W.built.movements.map((movement) => {
    const button = el('button', { type: 'button', className: 'btn', onclick: () => it.press() }),
      speed = el('p', { role: 'status' }),
      changed = () => {
        button.textContent = it.words;
        speed.textContent = it.moving ? paceOf(movement) : '';
      },
      it = control(movement, { draw, changed, jumps: () => still.matches });
    changed();
    return { it, n: el('div', { hidden: true }, button, speed) };
  });
  $('actions').replaceChildren(...movers.map(({ n }) => n));
}
function takeButtons() {
  for (const { it } of movers) it.halt();
  movers = [];
  $('actions').replaceChildren();
  $('actions').hidden = true;
}
function showButtons() {
  if (!movers.length) return;
  const { left, bottom } = pad(),
    [right, low] = [$('stage').clientWidth, $('stage').clientHeight - bottom];
  const seen = ({ it: { movement } }) => {
    if (S.all || S.inside || S.walking || (still.matches && !movement.shows)) return false;
    const q = movement.space(),
      at = [0, 1, 2].map((k) => (q[k] + q[k + 3]) / 2),
      middle = screenOf(...at);
    if (!middle || middle[0] < left || middle[0] > right || middle[1] < 0 || middle[1] > low) return false;
    const end = screenOf(at[0], at[1], at[2] + Math.hypot(q[3] - q[0], q[4] - q[1], q[5] - q[2])); // as long as the whole, upwards
    return !end || Math.hypot(end[0] - middle[0], end[1] - middle[1]) > 60;
  };
  for (const one of movers) {
    const is = seen(one);
    if (one.n.hidden === is) one.n.hidden = !is;
  }
  const none = movers.every(({ n }) => n.hidden);
  if ($('actions').hidden !== none) $('actions').hidden = none;
}

// ---------- names on the map
// The sign of a viewpoint: somebody's spot, and what opens out in front of it.
const rays = () =>
  el('span', {
    className: 'rays',
    innerHTML:
      '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="19" r="2.6"/><path d="M6.6 16.4 1.9 14M8.6 13.6 5.4 8.2M12 12.4V4M15.4 13.6l3.2-5.4M17.4 16.4l4.7-2.4"/></svg>',
  });
const L = [];
let box; // that they are in
const OUT = 12.4; // the zoom from which the names in a place show, and the other places don't
// Where a name can go to keep clear of the others: how many pixels up, and how far along the name its line is.
const SPOTS = [0, 24, 48, 72, 96].flatMap((up) => [0.5, 0.12, 0.88].map((along) => [up, along]));
// A place close by is often at the top of the map, where the buttons are, so its name can also go under it.
const BELOW = -1;
const NEAR_SPOTS = [...SPOTS, ...[0.5, 0.12, 0.88].map((along) => [BELOW, along])];
const pin = { z0: 0, z1: 30, p: 0, uv: null }; // where a photograph was taken
function names() {
  const add = (n, o) => {
    box.append(n);
    L.push({ n, w: 0, ...o });
  };
  const icon =
    '<svg viewBox="0 0 24 32" aria-hidden="true"><path d="M12 31C12 31 23 19 23 12a11 11 0 0 0-22 0c0 7 11 19 11 19z"/></svg>';
  pin.n = el('span', { className: 'lab pin', innerHTML: `Taken here${icon}` });
  box.append(pin.n);
  L.push(pin);
  // Where there isn't room for every name, what people take the most photographs of is named first.
  // Viewpoints come after all of those.
  const known = [...D.guide].sort((a, b) => isViewpoint(a) - isViewpoint(b) || b.photos.length - a.photos.length);
  for (const p of D.guide) {
    add(
      el(
        'button',
        {
          className: 'lab' + (p.former ? ' former' : isViewpoint(p) ? ' viewpoint' : ''),
          type: 'button',
          tabIndex: -1,
          onclick: (e) => {
            e.stopPropagation();
            open({ place: p.id });
          },
        },
        ...(p.former ? [el('i', { textContent: 'Site of ' }), p.name, el('small', { textContent: ending(p) })] : isViewpoint(p) ? [rays(), p.name] : [p.name]),
      ),
      { place: p, uv: lngLatToFlat(...p.at), z0: OUT, z1: 30, p: 20 + known.indexOf(p) },
    );
  }
  L.sort((a, b) => a.p - b.p);
  document.fonts?.ready.then(() => {
    for (const l of L) l.w = 0;
    place();
  });
}
// A place close by has its name on the map too, which goes there.
function nameNear({ id, name, uv, height }) {
  const n = el('a', { className: 'lab near', href: homeOf(id), tabIndex: -1, onclick: (e) => (e.stopPropagation(), openPlace(e, id)) }, name);
  box.append(n);
  L.push({ n, w: 0, near: true, uv, height, z0: OUT, z1: 30, p: 19 });
  L.sort((a, b) => a.p - b.p);
  place();
}
// And so have its buildings, closer in, where the names of the place that is open leave room. They open at their own place.
const CLOSER = 14.5;
function nameThings(near, things) {
  const first = 1000 * (1 + NEAR.indexOf(near)),
    known = [...things].sort((a, b) => b.photos.length - a.photos.length);
  for (const [i, p] of known.entries()) {
    const n = el('a', { className: 'lab near', href: homeIn(near, p), tabIndex: -1 }, p.name);
    n.onclick = (e) => {
      e.stopPropagation();
      if (!live() || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
      e.preventDefault();
      enterIn(near, p);
    };
    box.append(n);
    L.push({ n, w: 0, uv: lngLatToFlat(...p.at), height: p.height, z0: CLOSER, z1: 30, p: first + i });
  }
  L.sort((a, b) => a.p - b.p);
  place();
}
// Some of them are places in the list themselves, with an address of their own
const homeIn = (near, { id }) => {
  const itself = itselfAt(near.id, id);
  return itself ? homeOf(itself) : `${homeOf(near.id)}/${encodeURIComponent(id)}`;
};
const enterIn = (near, p) => enter(itselfAt(near.id, p.id) ?? near.id, true, { path: homeIn(near, p), view: p.view });
// The parts of the map that buttons cover. They are only measured again when something could have moved.
function controls() {
  const key = [
    innerWidth,
    $('stage').clientHeight,
    $('panel').className,
    $('tools').className,
    S.past,
    S.season,
    $('hint').hidden,
    $('actions').hidden || $('actions').innerText,
  ].join();
  if (controls.key !== key || controls.until > performance.now()) {
    if (controls.key !== key) controls.until = performance.now() + 500; // the panel slides
    controls.key = key;
    const { left, top } = $('stage').getBoundingClientRect();
    controls.boxes = [$('past'), $('hint'), $('actions'), ...$('tools').children, ...document.querySelectorAll('.maplibregl-ctrl-group')]
      .map((n) => n.getBoundingClientRect())
      .filter((r) => r.width)
      .map((r) => [r.left - left, r.top - top, r.right - left, r.bottom - top]);
  }
  return [...controls.boxes];
}
function place() {
  showButtons();
  const z = map.getZoom(),
    used = controls(),
    w = $('stage').clientWidth,
    h = $('stage').clientHeight,
    x0 = small.matches ? 0 : 368,
    y1 = h - (small.matches ? $('panel').offsetHeight : 0),
    eye = view.eye;
  for (const l of L) {
    let s = null;
    const sel = l.place && S.sel === 'p:' + l.place.id;
    const here = sel && l.place === standing; // the camera is on it
    if (!S.all && !here && (S.names || l === pin || sel) && z >= l.z0 && z < l.z1 && !(l.place?.former && !S.past && z < 14)) {
      if (l.ll) {
        const q = map.project(l.ll);
        s = [q.x, q.y];
      } else if (l === pin) {
        s = pin.uv && screenOf(...pin.uv, elevFlat(...pin.uv));
      } else {
        const g = elevFlat(l.uv[0], l.uv[1]);
        s = screenOf(l.uv[0], l.uv[1], g + (l.place?.former && !S.past ? 1.5 : (l.place ?? l).height + 2));
        if (
          s &&
          !l.near &&
          Math.hypot(eye[0] - l.uv[0], eye[1] - l.uv[1], eye[2] - g) > 500 + 40 * Math.max(0, eye[2] - g) // from the ground, far names would only pile up on the horizon
        )
          s = null;
      }
    }
    let on = !!s && s[0] > x0 - 40 && s[0] < w + 40 && s[1] > (S.past ? 104 : 10) && s[1] < y1 + 10;
    if (on) {
      if (!l.w) {
        l.w = l.n.offsetWidth;
        l.h = l.n.offsetHeight;
      }
      // The words, and the line from them down to the spot.
      const boxes = ([up, along], gap = 0) => {
          const y = up === BELOW ? s[1] + l.h : s[1] - up; // where the words' own box ends
          const [a, b] = up === BELOW ? [13, 5] : [5, 13]; // the empty part of it above and below them
          return [
            [s[0] - l.w * along - gap, y - l.h + a - gap, s[0] + l.w * (1 - along) + gap, y - b + gap],
            up === BELOW ? [s[0] - 2, s[1], s[0] + 2, s[1] + 12] : [s[0] - 2, s[1] - up, s[0] + 2, s[1]],
          ];
        },
        inside = (b) => b[0][0] > x0 && b[0][2] < w && b[0][1] > 0 && (!l.near || b[0][3] < y1),
        free = (b) => !used.some((u) => b.some((c) => c[0] < u[2] && c[2] > u[0] && c[1] < u[3] && c[3] > u[1]));
      // A name that has moved stays there until there is plenty of room in the usual spot, so that it doesn't jump about.
      let spot =
        l.on && l.spot && !free(boxes(SPOTS[0], 8)) && free(boxes(l.spot))
          ? l.spot
          : (l === pin ? SPOTS.slice(0, 1) : l.near ? NEAR_SPOTS : SPOTS).find((n) => (inside(boxes(n)) || l === pin) && free(boxes(n)));
      if (!spot && sel) spot = SPOTS[0];
      on = !!spot;
      if (on) {
        const [up, along] = spot;
        used.push(...boxes(spot));
        l.n.style.transform = `translate(${(s[0] - l.w * along).toFixed(1)}px,${(up === BELOW ? s[1] : s[1] - l.h - up).toFixed(1)}px)`;
        if (spot !== l.spot) {
          l.spot = spot;
          l.n.classList.toggle('under', up === BELOW);
          l.n.style.setProperty('--up', `${up === BELOW ? 0 : up}px`);
          l.n.style.setProperty('--along', `${along * 100}%`);
        }
      }
    }
    if (on !== l.on) {
      l.on = on;
      l.n.classList.toggle('on', on);
    }
    if (l.place) l.n.classList.toggle('sel', sel);
  }
}

// ---------- addresses: /place/clumber-park/chapel opens the chapel, and Back closes it again. What is a place in the list itself has
// an address of its own, such as /place/tower-bridge in the model of the Tower of London
const homeOf = (slug) => `/place/${encodeURIComponent(slug)}`;
let HOME = homeOf(PLACE);
const UNNAMED = /^([nwr]\d+|os-\d+-\d+)$/; // an id on OpenStreetMap, or our own for an outline from Ordnance Survey
// What something is called in the address, or nothing if it doesn't have one of its own.
function slugOf(q) {
  if (q.place) return q.place;
  if (q.walk) return D.walks.find((w) => w.id === q.walk).address;
  if (UNNAMED.test(q.id) || D.others?.some((b) => b.id === q.id)) return q.id;
}
// What we have our own facts about has them at the same address with .json after it. Other things on the map are only OpenStreetMap's.
const dataLink = (path) =>
  el(
    'ul',
    { className: 'data-links' },
    el('li', {}, el('a', { className: 'format-json', href: `${path}.json`, textContent: 'JSON' })),
  );
const hasData = (slug) => !!slug && !UNNAMED.test(slug);
// The opposite. An OpenStreetMap id can only be looked up once the model has loaded.
function named(slug) {
  if (D.guide.some((p) => p.id === slug)) return { place: slug };
  const w = D.walks.find((x) => x.address === slug || x.id === slug);
  if (w) return { walk: w.id };
  if (!W) return null;
  return drawn(slug) ? building(slug) : mapped(slug) || D.guide.some((p) => split(p.osm).includes(slug)) ? ground(slug) : null;
}
// A tapped building or thing on the ground belongs to the guide if it is in it.
const building = (id) => {
  const p = D.guide.find((x) => x.model === id) || D.guide.find((x) => x.group !== 'Gardens' && split(x.osm).includes(id)); // a garden's wall isn't the garden
  return p ? { place: p.id } : { id };
};
const ground = (id) => {
  const p = D.guide.find((x) => split(x.osm).includes(id));
  return p ? { place: p.id } : { id };
};
// Options that change what is shown are in the address, such as ?season=winter&year=1908, so that a link shows the same and Back
// undoes them. To add one, give it a name here, what to `say` in the address of a page (null for what that page shows anyway) and how
// to `take` what an address says, which can be null or something that doesn't exist. Then call chose() after a visitor changes it.
// Switches that only change how the same view looks, such as Names and Plants, don't belong here.
const OPTIONS = {
  season: {
    say: () => (S.season === SUMMER ? null : SEASONS[S.season].toLowerCase()),
    take: (value) => {
      const i = SEASONS.findIndex((name) => name.toLowerCase() === value);
      setSeason(i < 0 ? SUMMER : i);
    },
  },
  snow: {
    say: () => (snowing() ? 'yes' : null),
    take: (value) => setSnow(value === 'yes'),
  },
  year: {
    // The page of a former building shows its year unless the address says today. The others show today.
    say: (path) => {
      if (!D) return asked('year'); // which years there are isn't known yet
      const p = FORMER();
      if (!p) return null;
      if (!isFormer(path)) return S.past ? p.former.drawn_as_in : null;
      return S.past || !S.open || path !== pathOf(S.open) ? null : 'today';
    },
    take: (value) => {
      const p = D && FORMER();
      if (!p) return;
      const picked = value === p.former.drawn_as_in,
        past = picked || (value !== 'today' && isFormer(location.pathname));
      if (past !== S.past) {
        showPast(past);
        S.pastHere = past;
      }
      if (picked) S.pastHere = false; // it stays when the page is closed
    },
  },
  // Which list of the place its panel shows. Without one it shows the contents.
  list: {
    say: (path) => {
      if (path !== HOME) return null;
      if (!D) return asked('list');
      return chosen(D.parts, S.list)?.id;
    },
    take: (value) => {
      if (location.pathname === HOME) showList(value); // the page of one thing leaves it as it was
    },
  },
};
const asked = (name) => new URLSearchParams(location.search).get(name);
const isFormer = (path) => D.guide.some((p) => p.former && path === `${HOME}/${p.id}`);
const pathOf = (q) => {
  const slug = q && slugOf(q),
    itself = slug && itselfAt(PLACE, slug);
  return itself ? homeOf(itself) : slug ? `${HOME}/${slug}` : HOME;
};
// The opposite of slugOf: what the address says is open, or nothing if it is the place.
const slugHere = () => {
  const [, , place, ...rest] = location.pathname.split('/').map(decodeURIComponent);
  return insideOf(place)?.thing ?? rest.join('/');
};
function takeOptions() {
  for (const [name, { take }] of Object.entries(OPTIONS)) take(asked(name));
}
// A page's address with the options in it. Anything else after the ? stays for as long as the page does.
function withOptions(path) {
  const words = new URLSearchParams(path === location.pathname ? location.search : '');
  for (const [name, { say }] of Object.entries(OPTIONS)) {
    const value = say(path);
    if (value == null) words.delete(name);
    else words.set(name, value);
  }
  return String(words) ? `${path}?${words}` : path;
}
// Links have the options too, for opening in a new tab.
function freshen() {
  for (const a of document.querySelectorAll('a[data-path]')) a.href = withOptions(a.dataset.path);
  for (const a of $('lists').querySelectorAll('a[data-list]')) a.href = withList(a.dataset.list);
}
// A visitor chose an option, which is a step that Back undoes.
function chose() {
  const address = withOptions(location.pathname);
  if (address !== location.pathname + location.search) history.pushState(history.state, '', address + hashHere());
  at = spot();
  freshen();
}
const thing = () => location.pathname + JSON.stringify(history.state),
  spot = () => thing() + location.search;
let at, shown; // the whole address that is on the screen, and the thing in it
function visit(q, title, replace = false, stays = replace) {
  // `stays` is whether the camera does
  const slug = q && slugOf(q),
    path = pathOf(q),
    address = withOptions(path),
    // what has no address is remembered with the visit instead, so that Back and Forward still work
    state = !q || slug ? null : q.photo ? { photo: q.photo } : q.id ? { id: q.id } : { plant: 1 };
  if (path + JSON.stringify(state) + address.slice(path.length) !== spot())
    history[replace ? 'replaceState' : 'pushState'](state, '', address + (stays ? hashHere() : ''));
  at = spot();
  shown = thing();
  freshen();
  const itself = slug && itselfAt(PLACE, slug);
  under(itself || (q ? null : PLACE));
  document.querySelector('link[type="application/json"]')?.setAttribute('href', `${hasData(slug) ? path : HOME}.json`);
  document.title = `${itself ? title : `${title ? title + ', ' : ''}${D.name}`} - OpenHeritage`;
}
// Shows what the address says.
function follows(focus) {
  if (S.all) return;
  const slug = slugHere(),
    s = history.state,
    q = slug ? named(slug) : s?.photo || (s?.id && W) ? s : null;
  at = spot();
  shown = thing();
  if (q) return open({ ...q, key: focus }, true, true);
  if (slug && !W && lockWebgl()) return; // it may be known once the model has loaded
  close(true);
}
addEventListener('popstate', () => {
  $('large').close();
  if (spot() !== at) arrive();
  else if (viewHere() && live()) go(viewHere()); // somebody changed it by hand. It also happens when the skip link is used
});
// A link that opens something here, and still works in a new tab.
const to = (q) => ({
  href: withOptions(pathOf(q)),
  'data-path': pathOf(q),
  onclick: (e) => {
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    open(q);
  },
});

// ---------- the front page of the panel
const pic = (id, cls) => {
  const p = D.photos[id];
  return p?.width ? el('img', { src: TH[id], alt: '', width: 200, height: 150 }) : null;
};
function row(img, name, sub, q) {
  return el(
    'li',
    {},
    el(
      'a',
      { className: 'row', ...to(q) },
      img,
      el('span', {}, el('b', { textContent: name }), el('small', { textContent: sub })),
    ),
  );
}
// A small drawing of a walk from above, with north at the top.
function routeShape(w) {
  const [x, y] = [0, 1].map((k) => w.parts.flatMap((p) => p.filter((_, i) => i % 2 === k))),
    [left, right, low, high] = [Math.min(...x), Math.max(...x), Math.min(...y), Math.max(...y)],
    scale = Math.min(52 / (right - left), 36 / (high - low)),
    at = (px, py) =>
      `${(32 + (px - (left + right) / 2) * scale).toFixed(1)} ${(24 - (py - (low + high) / 2) * scale).toFixed(1)}`,
    lines = w.parts.map((p) => 'M' + Array.from({ length: p.length / 2 }, (_, i) => at(p[2 * i], p[2 * i + 1])).join('L'));
  return el('span', {
    className: 'route',
    innerHTML: `<svg viewBox="0 0 64 48" aria-hidden="true"><path d="${lines.join('')}"/></svg>`,
  });
}
// The address of one part of the panel, with the other options as they are.
function withList(id) {
  const was = S.list;
  S.list = id;
  const address = withOptions(HOME);
  S.list = was;
  return address;
}
// A link to one part of the panel, or back to the contents. It can also be opened in a new tab or shared.
function partLink(id, props, ...kids) {
  return el(
    'a',
    {
      ...props,
      href: withList(id),
      'data-list': id ?? '',
      onclick: (e) => {
        if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
        e.preventDefault();
        const from = S.list;
        showList(id);
        chose();
        const next = id ? 'h1' : `.tiles [data-list="${from}"]`;
        $('lists').querySelector(next).focus({ preventScroll: true });
      },
    },
    ...kids,
  );
}
const first = (p) => p.photos.map((i) => pic(i)).find(Boolean);
// The contents: a picture for each part, which opens its list. No two have the same picture if there are others.
function contents() {
  const used = new Set();
  const fresh = (photos) => {
    const all = photos.filter((i) => D.photos[i]?.width),
      id = all.find((i) => !used.has(i)) ?? all[0];
    used.add(id);
    return id && pic(id);
  };
  const cover = (p) => {
    if (p.things) return fresh(p.things.flatMap((t) => t.photos)) || el('span', { className: 'no' }, p.things.every(isViewpoint) ? rays() : '3D');
    return p.walks ? routeShape(p.walks[0]) : fresh(inOrder(p.photos).map((photo) => photo.id));
  };
  const covers = new Map(D.parts.toSorted((a, b) => !!a.photos - !!b.photos).map((p) => [p, cover(p)])); // photos have the most to choose from
  return el(
    'nav',
    { className: 'tiles', ariaLabel: 'What is here' },
    ...D.parts.map((p) =>
      partLink(p.id, {}, covers.get(p), el('span', {}, el('b', { textContent: p.name }), ' ', el('small', { textContent: size(p) }))),
    ),
  );
}
// Shows one list, or the contents if there is none with that id. A small place has neither, because everything in it shows at once.
function showList(id) {
  if (!D) return void (S.list = id); // it is looked at again once there is something to show
  const box = $('lists'),
    now = chosen(D.parts, id),
    scroll = $('main-content');
  S.list = now?.id;
  if (!box.querySelector('section[data-part]') || !hasContents(D.parts)) return; // not drawn yet, or everything shows at once
  const was = box.dataset.shown;
  if (was === '') S.contentsTop = scroll.scrollTop;
  for (const s of box.querySelectorAll('section')) {
    const on = s.dataset.part === now?.id;
    s.hidden = !on;
    const title = s.querySelector('h1, h2');
    title.replaceWith(el(on ? 'h1' : 'h2', { textContent: title.textContent, tabIndex: on ? -1 : null }));
  }
  box.querySelectorAll(':scope > :is(nav, .back)').forEach((n) => n.remove());
  box.prepend(now ? partLink(null, { className: 'back', textContent: `Back to ${D.name}` }) : contents());
  box.dataset.shown = S.list ?? '';
  if (was !== undefined && was !== box.dataset.shown) scroll.scrollTop = now ? 0 : S.contentsTop || 0;
}
// Photographs with those of the guide first.
function inOrder(photos) {
  const order = [...new Set(D.guide.flatMap((p) => p.photos))],
    rank = ({ id }) => {
      const n = order.indexOf(id);
      return n < 0 ? 1e6 : n;
    };
  return photos.toSorted((a, b) => rank(a) - rank(b));
}
function lists() {
  const box = $('lists'),
    on = box.contains(document.activeElement) && document.activeElement.getAttribute('href'); // a link that the page came with
  const picture = (t) => first(t) || el('span', { className: 'no' }, isViewpoint(t) ? rays() : '3D');
  // Each opens over the page, where left and right go through them all. What else is known of it is in a page of its own.
  const grid = (photos, n = 24) => {
    const all = inOrder(photos);
    const more = (p) =>
      el('button', {
        type: 'button',
        className: 'about-photo',
        textContent: 'More about this photo',
        onclick: () => {
          $('large').close();
          open({ photo: p.id });
        },
      });
    const large = all.map((p) => forLarge(p, () => more(p)));
    // The focus goes to the one that was showing last, which can be one that the list doesn't have yet
    const after = (i) => {
      if (!g.checkVisibility()) return;
      if (!g.children[i]) rest();
      g.children[i].focus();
    };
    const tile = (p, i) => {
      const img = pic(p.id);
      img.alt = p.title;
      img.loading = 'lazy';
      return el('button', { type: 'button', title: p.title, onclick: (e) => enlarge(large, i, e.detail > 0, after) }, img);
    };
    const tiles = all.map((p, i) => [p, i]),
      g = el('div', { className: 'grid' }, ...tiles.slice(0, n).map((t) => tile(...t)));
    if (all.length <= n) return [g];
    const acts = el(
      'div',
      { className: 'acts' },
      el('button', {
        type: 'button',
        className: 'btn two',
        textContent: `Show all ${all.length}`,
        onclick: () => {
          rest();
          g.children[n].focus();
        },
      }),
    );
    const rest = () => {
      g.append(...tiles.slice(n).map((t) => tile(...t)));
      acts.remove();
    };
    return [g, acts];
  };
  const inPart = (p) => {
    if (p.things) return [el('ul', {}, ...p.things.map((t) => row(picture(t), t.name, inShort(t), { place: t.id })))];
    if (p.walks) return [el('ul', {}, ...p.walks.map((w) => row(routeShape(w), w.name, howFar(w), { walk: w.id })))];
    return grid(p.photos);
  };
  $('model').replaceChildren(
    el('h2', { textContent: 'About this model' }),
    el('p', {
      textContent:
        'The model and its data are free to use under the Open Database Licence. Photos keep their own licences and are credited one by one.',
    }),
    el(
      'ul',
      { className: 'plist' },
      el('li', {}, link(`${HOME}/sources`, 'Sources, credits and licence')),
      hasHistory() ? el('li', {}, link(`${HOME}/history`, 'How this model has changed')) : null,
      REPOSITORY
        ? el('li', {}, link(`${REPOSITORY}/tree/main/data/models/places/${PLACE}`, 'The files of this model, on GitHub'))
        : null,
    ),
    dataLink(HOME),
  );
  $('model').hidden = false;
  delete box.dataset.shown;
  S.contentsTop = 0;
  box.replaceChildren(
    ...D.parts.map((p) =>
      el(
        'section',
        { 'data-part': p.id },
        el('h2', { textContent: p.title }),
        p.under ? el('p', { className: 'under', textContent: p.under }) : null,
        ...inPart(p),
      ),
    ),
  );
  showList(S.list);
  if (on) [...box.querySelectorAll('a')].find((a) => a.getAttribute('href') === on)?.focus({ preventScroll: true });
}
const link = (href, t) => el('a', { href, target: '_blank', rel: 'noopener', textContent: t });
const many = (links) => (links.length ? el('span', {}, ...links.flatMap((l, i) => (i ? [', ', l] : [l]))) : null);
const host = (url) => new URL(url).hostname.replace(/^www\./, '');
// An official website, with the icon of the organisation whose site it is. docs/logos.md says what the icons are.
const website = (url) => {
  const to = link(referred(url), host(url)),
    whose = D.organisations?.find((o) => host(o.website) === host(url)); // not there if the place was published before the icons
  if (whose) {
    const icon = el('img', { className: 'site-icon', src: `/img/logos/${whose.id}.svg`, alt: '' });
    icon.onerror = () => icon.remove();
    to.prepend(icon);
  }
  return to;
};
const osmLinks = (ids) =>
  many(
    split(ids)
      .filter((id) => /^[wrn]\d+$/.test(id))
      .map((id) => link(`https://www.openstreetmap.org/${{ w: 'way', r: 'relation', n: 'node' }[id[0]]}/${id.slice(1)}`, id)),
  );
const listLinks = (entries) => many((entries || []).map((n) => (listing(n) ? link(listing(n), n) : n)));
// Opens an issue on GitHub with the name already filled in. Left out if there is no REPOSITORY.
const fix = (name) => {
  if (!REPOSITORY) return '';
  // The page's own address changes only once this has been drawn
  const here = location.origin + pathOf(S.open),
    about = new URLSearchParams({ template: 'fix.yml', title: `${D.name}: ${name}`, place: D.name, building: name, link: here });
  return el('p', { className: 'fix' }, link(`${REPOSITORY}/issues/new?${about}`, 'Suggest a fix'));
};
function table(rows) {
  const d = el('dl');
  for (const [k, v] of rows) if (v != null && v !== '') d.append(el('dt', { textContent: k }), el('dd', {}, v));
  return d;
}
const ORIGINS = { commons: 'Wikimedia Commons', geograph: 'Geograph', inaturalist: 'iNaturalist', own: 'where it was given' };
function credit(p) {
  return el(
    'figcaption',
    {},
    p.title + (p.year ? `, ${p.year}` : '') + '. ' + (p.by === 'Unknown' ? 'Photographer unknown' : 'By ' + p.by) + ', ',
    ...licence(p.license, link),
    ', ',
    link(p.url, ORIGINS[p.id.split('-')[0]]),
    '.',
  );
}
const whole = (p) => el('img', { src: file(`photo/${p.id}.webp`), alt: p.title, width: p.width, height: p.height });
// The same for over the page. `more` makes something to go after its credit.
const forLarge = (p, more) => ({
  src: file(`photo/${p.id}.webp`),
  alt: p.title,
  width: p.width,
  height: p.height,
  credit: () => {
    const says = credit(p);
    if (more) says.append(' ', more());
    return says;
  },
});
function shots(ids) {
  const P = ids.map((i) => D.photos[i]).filter((p) => p?.width);
  if (!P.length) return [];
  const f = el('figure'),
    bar = el('div', { className: 'shots' }),
    large = P.map((p) => forLarge(p)),
    // The one that was showing over the page is the one left here
    after = (i) => {
      if (!f.isConnected || bar.children[i]?.getAttribute('aria-pressed') !== 'false') return;
      show(P[i]);
      f.querySelector('.larger').focus({ preventScroll: true });
    },
    show = (p) => {
      const open = el(
        'button',
        // A click by keyboard has no detail
        { type: 'button', className: 'larger', title: 'Show larger', onclick: (e) => enlarge(large, P.indexOf(p), e.detail > 0, after) },
        whole(p),
      );
      f.replaceChildren(open, credit(p));
      for (const b of bar.children) b.setAttribute('aria-pressed', b.dataset.i === p.id);
    };
  for (const p of P) {
    const i = pic(p.id);
    i.alt = p.title;
    const b = el('button', { type: 'button', onclick: () => show(p) }, i);
    b.dataset.i = p.id;
    bar.append(b);
  }
  show(P[0]);
  return P.length > 1 ? [f, bar] : [f];
}

// ---------- opening something
function mark(q) {
  // outline on the ground and tint on the model
  pin.uv = null;
  const s = map?.getSource('sel');
  if (!s) return;
  s.setData(q?.geo ? { type: 'Feature', properties: {}, geometry: q.geo } : { type: 'FeatureCollection', features: [] });
  W?.built.highlight(q?.built || null);
  map.triggerRepaint();
}
function walk(w) {
  const s = map?.getSource('walk');
  S.walk = w?.id || null;
  if (s)
    s.setData(
      w
        ? {
            type: 'Feature',
            properties: {},
            geometry: {
              type: 'MultiLineString',
              coordinates: w.parts.map((p) => {
                const o = [];
                for (let i = 0; i < p.length; i += 2) o.push(gridToLngLat(p[i], p[i + 1]));
                return o;
              }),
            },
          }
        : { type: 'FeatureCollection', features: [] },
    );
}
function close(replace = false) {
  const was = S.open;
  if (S.walking) stop();
  if (S.pastHere) showPast(false);
  showInside(null);
  S.sel = S.open = standing = null;
  $('lists').before($('load'));
  $('detail').hidden = true;
  $('home').hidden = false;
  $('main-content').scrollTop = S.top || 0;
  mark(null);
  if (S.walk) walk(null);
  if (map) place();
  visit(null, '', replace);
  if (was && W) go(linked(D.view));
  else {
    S.moved = false; // it goes there once everything has loaded
    opening = null;
  }
}
const closes = (e) => {
  if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
  e.preventDefault();
  close();
};
// Nothing at all, without its heading, where there is nothing to say
function howMade({ how, guessed = [], ...p }) {
  if (!how && !guessed.length) return '';
  return el(
    'details',
    {},
    el('summary', { textContent: isViewpoint(p) ? 'How we chose this viewpoint' : 'How we made this model' }),
    how ? el('p', { innerHTML: how }) : null, // markdown.py makes this HTML, and the next line's
    guessed.length ? el('p', { innerHTML: `Guessed: ${guessed.join('. ')}.` }) : null,
  );
}
// `replace` keeps the browser's history as it is, for when it was the address that asked for this.
function open(q, move = true, replace = false) {
  if (S.walking) stop();
  showInside(null);
  S.moved = true;
  S.open = q;
  S.early = !map;
  if (replace !== null) standing = null;
  if ($('detail').hidden) S.top = $('main-content').scrollTop;
  const box = $('detail'),
    inn = el('div', { className: 'in' }),
    kids = [
      el('a', {
        className: 'back',
        href: withOptions(HOME),
        'data-path': HOME,
        textContent: `Back to ${chosen(D.parts, S.list)?.title || D.name}`,
        onclick: closes,
      }),
    ];
  let title,
    goes = false;
  const show = (v) => {
    if (!move) return;
    goes = true;
    go(replace === false ? v : linked(v));
  };
  if (S.walk && !q.walk) walk(null);
  const head = (t, s) => {
      title = t;
      inn.append(el('h1', { textContent: t, tabIndex: -1 }), ...(s ? [el('p', { className: 'sub', textContent: s })] : []));
    },
    para = (t) => t && inn.append(el('p', { textContent: t }));
  if (q.place) {
    const p = D.guide.find((x) => x.id === q.place),
      itself = itselfAt(PLACE, p.id);
    S.sel = 'p:' + p.id;
    kids.push(...shots(p.photos));
    head(itself ? insideOf(itself).name : p.name, [p.date, !p.former && p.grade && 'Listed Grade ' + p.grade].filter(Boolean).join('. '));
    if (p.former) inn.append(formerNote(p));
    if (itself) inn.append(partOf());
    para(p.description);
    if (itself) inn.append(listFacts(itself));
    const acts = [p.former?.drawn_as_in && whenButton(p), p.inside && insideButton(p)].filter(Boolean);
    if (acts.length) inn.append(el('div', { className: 'acts' }, ...acts));
    inn.append(
      table([
        ['OpenStreetMap', osmLinks(p.osm)],
        ['Listing', listLinks(p.listing)],
        ['Since then', p.events && el('div', {}, ...p.events.map((e) => el('div', { textContent: e })))],
        ...(W && (p.model || p.osm) ? describe(p.model || split(p.osm)[0]).rows.filter(([k]) => k !== 'Model') : []),
      ]),
      howMade(p),
      fix(p.name),
    );
    const more = p.photos.filter((i) => D.photos[i] && !D.photos[i].width);
    if (more.length)
      inn.append(
        el(
          'details',
          {},
          el('summary', { textContent: 'More photos elsewhere' }),
          el(
            'ul',
            { className: 'plist' },
            ...more.map((i) => el('li', {}, link(D.photos[i].url, D.photos[i].title), ', by ' + D.photos[i].by)),
          ),
        ),
      );
    if (p.former?.drawn_as_in && !S.past && (replace === false || asked('year') !== 'today')) {
      showPast(true);
      S.pastHere = true;
    }
    mark(null);
    showInside(roomOf(p.view));
    if (move && isViewpoint(p)) {
      standing = p;
      S.early ||= !measured; // it goes there again once it is known how high that is
    }
    show(p.view);
  } else if (q.walk) {
    const w = D.walks.find((x) => x.id === q.walk);
    S.sel = 'w:' + w.id;
    head(w.name, howFar(w) + (w.laps ? '' : ', about ' + time(w.km)));
    walk(w);
    mark(null);
    const line = w.parts[0],
      n = line.length / 2;
    para(
      'The line on the map follows the paths that OpenStreetMap volunteers have recorded for this route. Check signs on the ground before you rely on it.',
    );
    inn.append(
      profile(line),
      el(
        'div',
        { className: 'acts' },
        el('button', { type: 'button', className: 'btn', textContent: 'Fly along it', onclick: () => follow(line) }),
      ),
      table([
        ['OpenStreetMap', osmLinks(w.id)],
        ['Full name', w.full],
      ]),
    );
    if (move && map) {
      let a = [1e9, 1e9, -1e9, -1e9];
      for (const p of w.parts)
        for (let i = 0; i < p.length; i += 2) {
          a = [Math.min(a[0], p[i]), Math.min(a[1], p[i + 1]), Math.max(a[2], p[i]), Math.max(a[3], p[i + 1])];
        }
      const cam = map.cameraForBounds([gridToLngLat(a[0], a[1]), gridToLngLat(a[2], a[3])], { padding: 30 });
      show({
        center: gridToLngLat((a[0] + a[2]) / 2, (a[1] + a[3]) / 2),
        zoom: Math.min(15.4, cam.zoom + (small.matches ? 0.7 : 0)),
        pitch: 48,
        bearing: 0,
      });
    }
  } else if (q.photo) {
    const p = D.photos[q.photo];
    S.sel = 'f:' + p.id;
    kids.push(...shots([p.id]));
    head(
      p.title,
      p.species
        ? p.species +
            ', seen here in ' +
            [
              'January',
              'February',
              'March',
              'April',
              'May',
              'June',
              'July',
              'August',
              'September',
              'October',
              'November',
              'December',
            ][p.month - 1] +
            ' ' +
            p.year
        : p.year
          ? 'Taken in ' + p.year
          : '',
    );
    mark(null);
    if (p.at && map)
      inn.append(
        el(
          'div',
          { className: 'acts' },
          el('button', {
            type: 'button',
            className: 'btn',
            textContent: 'Go to where it was taken',
            onclick: () => {
              pin.uv = lngLatToFlat(...p.at);
              if (small.matches) sheetTo('');
              go({ center: p.at, zoom: 19, pitch: 60, bearing: map.getBearing(), own: true });
              place(); // for when the map is already there
            },
          }),
        ),
      );
    const all = D.guide.filter((x) => x.photos.includes(p.id));
    for (const [title, at] of [
      ['Shows', all.filter((x) => !isViewpoint(x))],
      ['Seen from', all.filter(isViewpoint)],
    ]) {
      if (!at.length) continue;
      inn.append(
        el('h2', { textContent: title }),
        el(
          'div',
          { className: 'acts' },
          ...at.map((x) =>
            el('button', { type: 'button', className: 'btn two', textContent: x.name, onclick: () => open({ place: x.id }) }),
          ),
        ),
      );
    }
  } else if (q.plant) {
    const p = q.plant,
      t = p.type;
    S.sel = 't';
    head(t.vernacularName, t.scientificName || '');
    inn.append(
      table([
        ['Height', p.height.toFixed(p.height < 3 ? 1 : 0) + ' m'],
        ['Spread', p.spread.toFixed(p.spread < 3 ? 1 : 0) + ' m'],
      ]),
      el('h2', { textContent: 'How sure is this?' }),
    );
    para(
      [
        'The kind is recorded for this tree or row, in OpenStreetMap, a list of trees or a photograph. Its size is measured by laser.',
        'Forestry England records this kind as the main one in this block of wood. The tree itself, its place and its height are measured by laser.',
        'The laser measured this tree, but nobody has recorded its kind. The woodland survey only says whether the wood is broadleaved or conifer.',
        'The garden is known to grow this, but the exact spot is a guess.',
        'A guess: typical planting for a bed like this one.',
      ][p.basis],
    );
    mark({ geo: ring(p.at, p.spread / 2 + 0.4) });
    inn.append(
      el(
        'div',
        { className: 'acts' },
        el('button', {
          type: 'button',
          className: 'btn',
          textContent: 'Go closer',
          onclick: () => {
            const g = flatToLngLat(p.at[0], p.at[1]);
            go({ center: g, zoom: 19, pitch: 70, back: 0, own: true }, 2000);
          },
        }),
      ),
    );
  } else {
    const f = describe(q.id);
    S.sel = q.id;
    kids.push(...shots(f.photos || []));
    head(f.title, f.kind);
    para(f.text);
    inn.append(table([['OpenStreetMap', osmLinks(f.osm)], ['Listing', listLinks(f.listing)], ...f.rows]), fix(f.title));
    if (f.tags.length) inn.append(el('details', {}, el('summary', { textContent: 'All OpenStreetMap tags' }), table(f.tags)));
    mark({ geo: f.geo, built: f.built });
    if (move) show(viewOf(q.id));
  }
  const slug = slugOf(q);
  if (hasData(slug)) inn.append(dataLink(pathOf(q)));
  kids.push(inn);
  box.replaceChildren(...kids);
  sayWhen();
  box.before($('load'));
  box.hidden = false;
  $('home').hidden = true;
  $('main-content').scrollTop = 0;
  const covers = goes && standing && $('panel').classList.contains('up'); // the whole of what it is there to show
  if (small.matches && (covers || $('panel').classList.contains('down'))) sheetTo('');
  if (map) place();
  if (replace !== null) visit(q, title, replace, replace || !goes);
  if (q.key !== false) inn.querySelector('h1')?.focus({ preventScroll: true });
}
// For what is a place in the list itself: whose map it is on, and what the list says about it. site/worker/inside.js does the same.
const partOf = () => {
  const [before, textContent, after] = onMapOf(D.name);
  return el('p', { className: 'part-of' }, before, el('a', { href: withOptions(HOME), 'data-path': HOME, textContent, onclick: closes }), after);
};
const listed = new Map(); // the file of each such place, once it has been asked for
function listFacts(id) {
  const box = el('div');
  const show = (it) => {
    const names = Object.entries(it.other_names || {}).flatMap(([lang, all]) => all.map((name) => el('span', { lang, textContent: name })));
    if (names.length) box.closest('.in')?.querySelector('h1').after(el('p', { className: 'names' }, many(names)));
    const [, lang, title] = it.wikipedia?.match(/^([a-z-]+):(.+)$/) || [];
    const wiki = lang && link(`https://${lang}.wikipedia.org/wiki/${encodeURIComponent(title.replaceAll(' ', '_'))}`, 'Wikipedia');
    const elsewhere = (it.identifiers || []).filter(({ scheme }) => scheme === 'wikidata').map(({ url }) => link(url, 'Wikidata'));
    box.replaceChildren(
      table([
        ['Looked after by', many(it.organisations.map((slug, i) => el('a', { href: `/organisation/${slug}`, textContent: it.operator[i] })))],
        ['Tags', it.tags && many(it.tags.map((tag) => el('a', { href: `/tag/${tagId(tag)}`, textContent: tagName(tag) })))],
        ['Official website', it.websites && many(it.websites.map((url) => link(referred(url), host(url))))],
        ['Read more', many([...(wiki ? [wiki] : []), ...elsewhere])],
      ]),
    );
  };
  const kept = listed.get(id);
  if (kept) queueMicrotask(() => show(kept)); // after it is in the panel
  else
    fetch(`${homeOf(id)}.json`)
      .then((answer) => (answer.ok ? answer.json() : Promise.reject(new Error(`${id}.json ${answer.status}`))))
      .then((it) => {
        listed.set(id, it);
        show(it);
      })
      .catch((e) => console.log(e)); // the rest of the panel is there without it
  return box;
}
const time = (km) => {
  const m = Math.round((km / 4.5) * 12) * 5;
  return m < 60 ? m + ' minutes on foot' : `${Math.floor(m / 60)} h${m % 60 ? ' ' + (m % 60) + ' min' : ''} on foot`;
};
const ring = (c, r) => ({
  type: 'Polygon',
  coordinates: [
    Array.from({ length: 33 }, (_, i) => {
      const g = flatToLngLat(c[0] + Math.cos((i / 16) * Math.PI) * r, c[1] + Math.sin((i / 16) * Math.PI) * r);
      return [g[0], g[1]];
    }),
  ],
});
function profile(line) {
  // ground height along the walk
  if (!W) return '';
  const N = 160,
    d = [0];
  for (let i = 2; i < line.length; i += 2)
    d.push(d[d.length - 1] + Math.hypot(line[i] - line[i - 2], line[i + 1] - line[i - 1]));
  const T = d[d.length - 1],
    h = [];
  let k = 0;
  for (let i = 0; i <= N; i++) {
    const s = (T * i) / N;
    while (k < d.length - 2 && d[k + 1] < s) k++;
    const f = (s - d[k]) / Math.max(0.01, d[k + 1] - d[k]);
    h.push(
      elevGrid(line[k * 2] + (line[k * 2 + 2] - line[k * 2]) * f, line[k * 2 + 1] + (line[k * 2 + 3] - line[k * 2 + 1]) * f),
    );
  }
  const lo = Math.min(...h),
    hi = Math.max(...h),
    up = h.reduce((a, v, i) => a + (i && v > h[i - 1] ? v - h[i - 1] : 0), 0),
    y = (v) => 62 - ((v - lo) / Math.max(12, hi - lo)) * 52,
    ns = 'http://www.w3.org/2000/svg',
    s = document.createElementNS(ns, 'svg'),
    p = document.createElementNS(ns, 'path');
  s.setAttribute('viewBox', '0 0 320 64');
  s.setAttribute('preserveAspectRatio', 'none');
  s.style.cssText = 'width:100%;height:64px;display:block';
  s.setAttribute('role', 'img');
  s.setAttribute('aria-label', `Ground between ${lo.toFixed(0)} and ${hi.toFixed(0)} metres above sea level`);
  p.setAttribute('d', 'M0 64' + h.map((v, i) => `L${i * 2} ${y(v).toFixed(1)}`).join('') + 'L320 64Z');
  p.setAttribute('fill', 'var(--color-link)');
  s.append(p);
  return el(
    'div',
    {},
    s,
    el('p', {
      className: 'sub',
      textContent: `Between ${lo.toFixed(0)} and ${hi.toFixed(0)} m above sea level, about ${Math.round(up / 5) * 5} m of climbing.`,
    }),
  );
}

// ---------- tapping the map
function tap(e) {
  if (tapPlace(e.point) || !W || S.all || map.getZoom() < OUT) return;
  const ray = rayAt(e.point.x, e.point.y),
    g = groundHit(ray),
    max = g ? g.t + 1 : 1e4,
    b = W.built.pick(ray.o, ray.d, max),
    p = W.plants.visible && map.getZoom() > 13.5 ? W.plants.pick(ray.o, ray.d, b ? b.t : max) : null;
  const far = NEAR.map((near) => ({ near, ...near.pick(ray.o, ray.d, max) })).sort((a, b) => a.t - b.t)[0];
  if (far?.t < Math.min(b?.t ?? Infinity, p?.t ?? Infinity)) {
    const it = far.near.guide?.find((q) => q.model === far.id && q.name !== far.near.name);
    return it ? enterIn(far.near, it) : enter(far.near.id);
  }
  if (p && p.t < opt.far) return open({ plant: p, key: false }, false);
  if (b) {
    return open({ ...building(b.id.split('/')[0]), key: false }, false);
  }
  if (!g) return;
  const site = D.guide.find((q) => q.former && within(g.at, q.former.plan));
  if (site) return open({ place: site.id, key: false }, false);
  const px = (g.t / $('stage').clientHeight) * 1.5,
    f = hit(flatToLngLat(g.at[0], g.at[1]), Math.max(2.5, px * 9));
  if (f) open({ ...ground(f), key: false }, false);
}

// ---------- flying
let timer;
const later = (f, ms) => {
  clearTimeout(timer);
  timer = setTimeout(f, ms);
};
function stop(halt = true) {
  S.walking = 0;
  clearTimeout(timer);
  if (halt) map.stop();
  $('caption').hidden = true;
  mark(null);
  S.sel = null;
  place();
}
function follow(line) {
  stop();
  if (small.matches) sheetTo('down');
  const id = (S.walking = Date.now()),
    pts = [[line[0], line[1], 0]];
  for (let i = 2; i < line.length; i += 2) {
    const q = pts[pts.length - 1],
      d = Math.hypot(line[i] - q[0], line[i + 1] - q[1]);
    if (d > 0.5) pts.push([line[i], line[i + 1], q[2] + d]);
  }
  const T = pts[pts.length - 1][2],
    at = (s) => {
      let a = 0,
        b = pts.length - 1;
      while (b - a > 1) {
        const m = (a + b) >> 1;
        pts[m][2] <= s ? (a = m) : (b = m);
      }
      const p = pts[a],
        q = pts[b],
        f = Math.max(0, Math.min(1, (s - p[2]) / Math.max(0.01, q[2] - p[2])));
      return [p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f];
    };
  const dir = (s) => {
    const a = at(Math.max(0, s - 45)),
      b = at(Math.min(T, s + 75));
    return (Math.atan2(b[0] - a[0], b[1] - a[1]) * 180) / Math.PI;
  };
  let br = dir(0),
    s = 0,
    t0 = 0,
    smooth = at(0);
  $('caption').hidden = false;
  $('captext').textContent = 'Following the walk';
  go({ center: gridToLngLat(...at(0)), zoom: 18, pitch: 68, bearing: br }, 2600);
  const run = (t) => {
    if (S.walking !== id) return;
    const dt = Math.min(0.1, t0 ? (t - t0) / 1000 : 0);
    t0 = t;
    s += dt * 26;
    if (s >= T) return stop();
    const want = dir(s);
    br += (((want - br + 540) % 360) - 180) * Math.min(1, dt * 0.9);
    const p = at(s);
    smooth = [smooth[0] + (p[0] - smooth[0]) * Math.min(1, dt * 2.2), smooth[1] + (p[1] - smooth[1]) * Math.min(1, dt * 2.2)];
    map.jumpTo({ center: gridToLngLat(smooth[0], smooth[1]), zoom: small.matches ? 17.3 : 18, pitch: 68, bearing: br });
    $('captext').textContent = `${(s / 1000).toFixed(1)} of ${(T / 1000).toFixed(1)} km`;
    requestAnimationFrame(run);
  };
  if (still.matches) {
    $('captext').textContent = 'Start of the walk';
    return;
  }
  later(() => requestAnimationFrame(run), 2700);
}

// ---------- seasons and switches
function setSeason(i) {
  if (i === S.season) return;
  const from = S.season,
    white = snowing();
  S.season = i;
  seasonMenu.show(i);
  $('snow').hidden = i !== WINTER;
  if (!map) return;
  seasonFrom(from, i);
  repaint(white);
}
// It only lies in winter. The tick stays for when winter comes back.
const snowing = () => S.snow && S.season === WINTER && !S.all; // the map of all places has no seasons
function setSnow(on) {
  const white = snowing();
  S.snow = $('t-snow').checked = on;
  if (!map || white === snowing()) return;
  seasonFrom(S.season, S.season);
  repaint(white);
}
// What the ground is painted as. Snow lies deeper in Scotland.
const inScotland = () => placeOf(PLACE)?.country === 'Scotland',
  groundLook = () => (snowing() ? (inScotland() ? 'deep-snow' : 'snow') : SEASONS[S.season].toLowerCase());
// Asks for the ground again if it should look different now. Under snow the country around the place is white too.
let laid = '',
  beyondIt = '';
function layGround() {
  const beyond = snowing() ? groundLook() : '';
  deepSnow(inScotland());
  whiten(map, snowing());
  box.classList.toggle('snowy', snowing());
  map.setPaintProperty('former-line', 'line-color', snowing() ? '#8a6500' : '#fff7e0');
  if (beyond !== beyondIt) map.getSource('nation').setTiles([`nation://{z}/{x}/{y}?${(beyondIt = beyond)}`]);
  if (tiles() === laid) return;
  laid = tiles();
  for (const source of ['ground', 'under']) map.getSource(source)?.setTiles([laid]);
  for (const id of GROUNDS) map.getSource(`beside-${id}`).setTiles([besideOf(id)]);
}
// Which country it is in is on the list of places, which the page can do without until then.
const whereItIs = () => snowing() && loadPlaces().catch((e) => console.log(e));
let fading = 0; // only the last change goes on
function repaint(white) {
  layGround();
  ready();
  const me = ++fading,
    snow = snowing(),
    show = (k) => {
      seasonFade(k);
      if (snow !== white) snowFade(snow ? k : 1 - k);
    };
  if (still.matches) return show(1);
  const t0 = performance.now(),
    f = (t) => {
      if (me !== fading) return;
      const k = Math.min(1, Math.max(0, (t - t0) / 1600));
      show(k);
      if (k < 1) requestAnimationFrame(f);
    };
  requestAnimationFrame(f);
}
// Former buildings: today's view shows only their plan on the ground. The past view shows them as they were, without what is in
// their place now, and says so for as long as it is on.
const FORMER = () => D.guide.find((p) => p.former?.drawn_as_in);
const within = (at, plan) => {
  // Crossing any edge changes sides, so courtyards and separate wings need nothing more. A plan can also be just a point.
  const rings = { Polygon: plan.coordinates, MultiPolygon: plan.coordinates.flat() }[plan.type] ?? [];
  let c = false;
  for (const ring of rings) {
    const Q = ring.map((q) => lngLatToFlat(...q));
    for (let i = 0, j = Q.length - 1; i < Q.length; j = i++)
      if (
        Q[i][1] > at[1] !== Q[j][1] > at[1] &&
        at[0] < ((Q[j][0] - Q[i][0]) * (at[1] - Q[i][1])) / (Q[j][1] - Q[i][1]) + Q[i][0]
      )
        c = !c;
  }
  return c;
};
function formerPlan() {
  return {
    type: 'FeatureCollection',
    features: D.guide
      .filter((p) => p.former)
      .map((p) => ({ type: 'Feature', properties: { id: p.id }, geometry: p.former.plan })),
  };
}
function formerNote(p) {
  const left = D.guide.find((q) => p.former.still_here.includes(q.id));
  return el(
    'div',
    { className: 'formerbox' },
    el('p', {}, el('b', { textContent: 'Former building. ' }), `${ending(p)}. ${p.former.today}`),
    left
      ? el('button', {
          type: 'button',
          textContent: 'See what is left',
          onclick: () => {
            showPast(false);
            open({ place: left.id });
          },
        })
      : '',
  );
}
function whenButton(p) {
  return el('button', { type: 'button', className: 'btn when', textContent: '', onclick: () => choosePast(!S.past) });
}
function insideButton(p) {
  const says = () => (S.inside ? 'Back outside' : 'See inside');
  return el('button', {
    type: 'button',
    className: 'btn',
    textContent: says(),
    onclick: (e) => {
      showInside(S.inside ? null : p.inside);
      e.target.textContent = says();
      if (S.inside) go(p.view);
    },
  });
}
// The room that a viewpoint is in, if it is in one
const roomOf = (v) => (v?.inside && D.guide.find((x) => x.id === v.inside)?.inside) || null;
function showInside(id) {
  if (!W || (S.inside ?? null) === id) return;
  S.inside = id;
  W.built.showInside(id);
  map.triggerRepaint();
}
function choosePast(on) {
  showPast(on);
  chose();
}
function showPast(on) {
  S.past = on;
  S.pastHere = false;
  const p = FORMER();
  whenMenu?.show(on ? 1 : 0);
  $('when').classList.toggle('past', on);
  sayWhen();
  $('past').hidden = !on;
  if (on)
    $('pasttext').replaceChildren(
      el('b', { textContent: `${p.former.drawn_as_in} view. ` }),
      `${p.name} is not there now. `,
      el('span', { className: 'far', textContent: 'Everything around it is as today.' }),
    );
  if (W) {
    W.built.showPast(on);
    W.plants.leaveOut(on && W.built.inFormer);
    map.setLayoutProperty('former-fill', 'visibility', on ? 'none' : 'visible');
    for (const l of L)
      if (l.place?.former) {
        l.n.classList.toggle('past', on);
        l.w = 0;
      }
    map.triggerRepaint();
  }
}
function sayWhen() {
  for (const b of document.querySelectorAll('.btn.when'))
    b.textContent = S.past ? 'Show today' : `Show it in ${FORMER().former.drawn_as_in}`;
}
// A small menu that says what is chosen, and opens a list to choose from. show() changes what it says is chosen.
function menu(box, name, choices, pick) {
  const says = el('span'),
    button = el('button', { type: 'button', 'aria-haspopup': 'menu', 'aria-expanded': 'false' }, says),
    list = el('div', { role: 'menu', 'aria-label': name, hidden: true });
  button.insertAdjacentHTML('beforeend', ARROW);
  const items = choices.map(({ text, icon = '' }, i) => {
    const b = el('button', { type: 'button', role: 'menuitemradio', tabIndex: -1, innerHTML: icon });
    b.append(el('span', { textContent: text }));
    b.insertAdjacentHTML('beforeend', TICK);
    b.onclick = () => {
      shut();
      button.focus();
      pick(i);
    };
    return b;
  });
  list.append(...items);
  box.append(button, list);
  const shut = () => {
    list.hidden = true;
    button.setAttribute('aria-expanded', 'false');
  };
  const show = (i) => {
    says.textContent = choices[i].text;
    button.setAttribute('aria-label', `${name}: ${choices[i].text}`);
    items.forEach((b, k) => b.setAttribute('aria-checked', k === i));
  };
  const unfold = () => {
    list.hidden = false;
    button.setAttribute('aria-expanded', 'true');
    items.find((b) => b.getAttribute('aria-checked') === 'true').focus({ focusVisible: false });
  };
  button.onclick = () => (list.hidden ? unfold() : shut());
  box.addEventListener('keydown', (e) => {
    if (list.hidden) {
      if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
      e.preventDefault();
      return unfold();
    }
    if (e.key === 'Escape') {
      e.stopPropagation(); // it closes the menu, and not the panel as well
      shut();
      return button.focus();
    }
    const at = items.indexOf(document.activeElement),
      to = { ArrowDown: at + 1, ArrowUp: at - 1, Home: 0, End: -1 }[e.key];
    if (to == null) return;
    e.preventDefault();
    items.at(to % items.length).focus();
  });
  box.addEventListener('focusout', (e) => e.relatedTarget && !box.contains(e.relatedTarget) && shut());
  shutOutside(box, () => !list.hidden, shut);
  show(0);
  return { show };
}
// A tap on the map while something is open only closes it.
function shutOutside(box, isOpen, shut) {
  let closing = false;
  document.addEventListener('pointerdown', (e) => {
    closing = isOpen() && !box.contains(e.target);
    if (closing) shut();
  });
  $('map').addEventListener(
    'click',
    (e) => {
      if (closing) e.stopPropagation();
      closing = false;
    },
    true,
  );
}
const drawing = (d, size, width) =>
  `<svg viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
const ARROW = drawing('<path d="m6 9 6 6 6-6"/>', 14, 2.4),
  TICK = drawing('<path d="m5 12.5 4.5 4.5L19 7.5"/>', 15, 2.6),
  // A flower, the sun, a leaf and a snowflake.
  SEASON_ICONS = [
    '<circle cx="12" cy="6.2" r="3.6"/><circle cx="17.5" cy="10.2" r="3.6"/><circle cx="15.4" cy="16.7" r="3.6"/><circle cx="8.6" cy="16.7" r="3.6"/><circle cx="6.5" cy="10.2" r="3.6"/><circle cx="12" cy="12" r="1.6"/>',
    '<circle cx="12" cy="12" r="4.2"/><path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.5 1.5M17.2 17.2l1.5 1.5M18.7 5.3l-1.5 1.5M6.8 17.2l-1.5 1.5"/>',
    '<path d="M5 19C4 10 9 4 20 4c0 11-6 16-13 14.5M5 21c0-5 4-9 9-11"/>',
    '<path d="M12 2.5v19M3.8 7.2l16.4 9.6M20.2 7.2 3.8 16.8M9.5 4.5 12 7l2.5-2.5M9.5 19.5 12 17l2.5 2.5"/>',
  ].map((d) => drawing(d, 17, 1.8));
const seasonMenu = menu(
  $('seasons'),
  'Season',
  SEASONS.map((text, i) => ({ text, icon: SEASON_ICONS[i] })),
  (i) => {
    setSeason(i);
    chose();
  },
);
seasonMenu.show(S.season);
takeOptions(); // so that a season chosen while the page loads isn't undone, and the first ground is right
$('t-names').onchange = (e) => {
  S.names = e.target.checked;
  if (map) place();
};
$('t-trees').onchange = (e) => {
  if (!W) return;
  W.plants.visible = e.target.checked;
  map.triggerRepaint();
};
$('t-snow').onchange = (e) => {
  setSnow(e.target.checked);
  chose();
};
// On a phone the seasons and switches are behind one button.
{
  const box = $('tools'),
    button = $('options'),
    isOpen = () => box.classList.contains('open'),
    show = (on) => {
      box.classList.toggle('open', on);
      button.setAttribute('aria-expanded', on);
      if (map) place(); // names keep clear of what is open
    };
  button.insertAdjacentHTML('beforeend', ARROW);
  button.onclick = () => show(!isOpen());
  shutOutside(box, isOpen, () => show(false));
  box.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || !isOpen()) return;
    e.stopPropagation();
    show(false);
    button.focus();
  });
}
let whenMenu; // only where there is a former building to show
function whenSwitch() {
  const p = FORMER();
  if (!p) return;
  $('when').hidden = false;
  whenMenu = menu($('when'), 'Time shown', [{ text: 'Today' }, { text: p.former.drawn_as_in }], (i) => {
    if (!i) return choosePast(false);
    showPast(true);
    open({ place: p.id });
  });
  whenMenu.show(S.past ? 1 : 0);
}
$('pastback').onclick = () => choosePast(false);
$('stop').onclick = () => stop();
function sheetTo(c) {
  $('panel').className = c;
  $('grip').setAttribute('aria-expanded', c === 'up');
  return new Promise((done) => setTimeout(() => done(fit()), 270));
}
$('grip').onclick = () => {
  const c = $('panel').className;
  sheetTo(c === 'down' ? '' : c === '' ? 'up' : '');
};
{
  let y0 = null;
  $('grip').addEventListener('pointerdown', (e) => {
    y0 = e.clientY;
    $('grip').setPointerCapture(e.pointerId);
  });
  $('grip').addEventListener('pointerup', (e) => {
    const d = e.clientY - y0;
    if (Math.abs(d) > 24) {
      const c = $('panel').className;
      sheetTo(d < 0 ? (c === 'down' ? '' : 'up') : c === 'up' ? '' : 'down');
      const kill = (v) => {
        v.stopImmediatePropagation();
      };
      $('grip').addEventListener('click', kill, { capture: true, once: true });
      setTimeout(() => $('grip').removeEventListener('click', kill, true), 60);
    }
  });
}
document.addEventListener('keydown', (e) => {
  if (e.key !== 'Escape' || $('large').open) return;
  if (S.walking) stop();
  else if (!closePopup() && !$('detail').hidden) close();
});
fit();
queue = start().catch(failed);
