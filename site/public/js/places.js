// Every place, as dots on the map, and the panel that lists them at /places. main.js has the map, and opens a place on it.
import * as ml from 'https://opencommons.uk/shared/maplibre-gl.mjs?v=6.21.0';
import { learnInside } from './frame.js';
import { onMapOf } from './guide.js';
import { KINDS, kindOf } from './kinds.js';
import { addStreets, addStreetNames, goAt } from './streets.js';
import { suggestIn } from './suggest.js';
import { tagId, tagName } from './tags.js';

export const EVERY = '/places';
const ORANGE = '#ff6a2b'; // a place with a model, as on the front page
const PINS = ['shown', 'pictures', 'modelled', 'kinds', 'near-kinds'], // what marks a place, apart from the small dots
  NAMES = ['modelled-names', 'names'],
  DOTS = [...PINS, ...NAMES, 'dots']; // what can be tapped
const NEAR = 9; // the zoom from which places that are drawn in another's model show by themselves
let around = []; // what shows where nothing has been modelled
// The country's own towns and roads, because the map has no ground for the others.
const HERE = {
  type: 'Polygon',
  coordinates: [
    [
      [-11, 61.5],
      [2.2, 61.5],
      [2.2, 51.5],
      [1.55, 51.05],
      [0.5, 50.4],
      [-1.2, 50.2],
      [-1.95, 49.75],
      [-1.95, 49],
      [-11, 49],
      [-11, 61.5],
    ],
  ],
};
const WHOLE = [
  [-8.7, 49.15], // with Jersey
  [2, 60.9],
];
const MENUS = ['tag', 'period', 'nation', 'organisation']; // in the panel, and in the address
const MANY = 700, // with fewer places than this on the map, each can have a bigger dot
  FEW = 100; // and bigger still
const BESIDE = 150; // metres between places that are in the same spot, as a lighthouse and its headland are
const ROWS = 50; // in the list, until more are asked for
const byName = new Intl.Collator('en', { numeric: true }).compare;
const slugOf = (name) => name.toLowerCase().replace(/[^a-z0-9]+/g, '-'); // as in site/worker/list.js
const $ = (id) => document.getElementById(id);
const el = (tag, props, ...kids) => {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...kids);
  return node;
};

const byZoom = (...stops) => ['interpolate', ['linear'], ['zoom'], ...stops];
const SMALL_DOTS = byZoom(4, 1.6, 5.3, 2.4, 7, 3.6, 9, 5),
  BIG_DOTS = byZoom(4, 2.6, 5.3, 4, 7, 5, 9, 5.5),
  BIGGEST_DOTS = byZoom(4, 4, 5.3, 5, 9, 6);

let map, enter, room, lower, popup, form, listing, filling;
let places = [],
  pictures = {}, // [address, credit] of each place that has one, from the Worker
  me = null, // where somebody is, once they have pressed Near me
  rows = ROWS,
  listed = '', // what the list has now
  open = false, // whether the panel of every place is showing
  top = 24; // the zoom from which none of this shows, because the place itself does

// Puts the dots on the map. `opens` is called with the id of a place that has a model when somebody chooses it, and
// `pad` returns how much of the map the panel covers. `lowers` makes the panel of a phone leave room for
// the map, and returns a promise of that.
export function addPlaces(to, opens, pad, lowers) {
  map = to;
  room = pad;
  lower = lowers;
  enter = opens;
  const text = (size, paint, font = 'Noto Sans Regular') => ({
    type: 'symbol',
    layout: {
      'text-field': ['coalesce', ['get', 'name_en'], ['get', 'name']],
      'text-font': [font],
      'text-size': size,
      'text-max-width': 9,
    },
    paint: { 'text-color': '#fff', 'text-halo-color': 'rgba(8,24,34,0.8)', 'text-halo-width': 1.3, ...paint },
  });
  const modelled = ['get', 'modelled'];
  for (const [name, ...look] of KINDS) map.addImage(name, badge(...look), { pixelRatio: SHARP });
  map.addSource('around', { type: 'vector', url: 'https://maptiles.opencommons.uk/planet' });
  map.addSource('places', { type: 'geojson', data: chosen() });
  const streets = [...addStreets(map, HERE, 'former-fill'), ...addStreetNames(map, HERE)];
  map.addLayer({
    id: 'dots',
    type: 'circle',
    source: 'places',
    filter: ['!', modelled],
    paint: {
      'circle-color': ['match', ['get', 'kind'], ...KINDS.flatMap(([name, colour]) => [name, colour]), PALE],
      'circle-radius': SMALL_DOTS,
      'circle-stroke-color': PALE,
      'circle-stroke-width': byZoom(4, 0.4, 7, 1),
    },
  });
  // From nearer, a drawing of what each one is, where there is room. The others stay dots.
  const kinds = {
    type: 'symbol',
    source: 'places',
    filter: ['!', modelled],
    layout: { 'icon-image': ['get', 'kind'], 'icon-size': byZoom(6.5, 0.72, 11, 1.1), 'icon-padding': 1 },
  };
  map.addLayer({ ...kinds, id: 'kinds', minzoom: 6.5, maxzoom: NEAR });
  map.addLayer({
    id: 'modelled',
    type: 'circle',
    source: 'places',
    filter: modelled,
    paint: {
      'circle-color': ORANGE,
      'circle-radius': byZoom(4, 3.5, 5.3, 4.5, 12, 9),
      'circle-stroke-color': '#fff',
      'circle-stroke-width': 1.5,
    },
  });
  // The names of towns come before those of places, which come before those of villages and parts of towns
  const settled = (id, size, minzoom, ...classes) => {
    const layer = text(size, { 'text-opacity': 0.9 });
    Object.assign(layer.layout, { 'text-variable-anchor': ['center', 'top', 'bottom', 'left', 'right'], 'text-radial-offset': 0.8 });
    map.addLayer({
      ...layer,
      id,
      source: 'around',
      'source-layer': 'place',
      minzoom,
      filter: [
        'all',
        ['within', HERE],
        ['step', ['zoom'], ...classes.map((v) => (Array.isArray(v) ? ['match', ['get', 'class'], v, true, false] : v))],
      ],
    });
  };
  settled('villages', byZoom(10.5, 14, 14, 15), 10.5, ['village'], 12, ['village', 'suburb', 'hamlet'], 14, [
    ...['village', 'suburb', 'hamlet', 'quarter', 'neighbourhood', 'isolated_dwelling'],
  ]);
  // Their names, beside whichever side has room
  const names = text(13);
  Object.assign(names.layout, {
    'text-field': ['get', 'name'],
    'text-variable-anchor': ['top', 'left', 'right', 'bottom'],
    'text-radial-offset': 1.3,
    'text-justify': 'auto',
  });
  map.addLayer({ ...names, id: 'names', source: 'places', minzoom: NEAR, filter: ['!', modelled] });
  // The name of a whole city says nothing about the few streets that fit on the screen from 14
  settled('towns', byZoom(5, 12, 11, 16), 0, ['city'], 7.5, ['city', 'town'], 14, ['town']);
  // One that is drawn in the model of another is only a dot until the map is near, and gives way to that one, so the Tower of London
  // shows before Tower Bridge does
  const whole = ['!', ['get', 'inside']],
    wholeFirst = ['case', whole, 0, 1],
    near = ['step', ['zoom'], whole, NEAR, true];
  // Its name goes on whichever side has room. The pictures are in a layer above, because the map finds room for those first.
  const beside = text(byZoom(5, 12, 8, 14), {}, 'Noto Sans Bold');
  Object.assign(beside.layout, {
    'text-field': ['get', 'name'],
    'text-variable-anchor': ['left', 'right', 'top', 'bottom'],
    // The map only works this out at whole zooms, so each has to clear the picture as it is just before the next
    'text-radial-offset': ['step', ['zoom'], 1.32, 5, 1.52, 6, 1.75, 7, 1.97],
    'text-justify': 'auto',
    'text-padding': 1,
    'symbol-sort-key': wholeFirst,
  });
  map.addLayer({ ...beside, id: 'modelled-names', source: 'places', filter: ['all', modelled, near] });
  // The map keeps names off pictures but not off dots, so each dot has a picture that can't be seen. The drawings are above them, or
  // each would be kept off its own dot.
  map.addImage('nothing', { width: 10, height: 10, data: new Uint8Array(400) });
  map.addLayer({
    id: 'keep-off',
    type: 'symbol',
    source: 'places',
    minzoom: NEAR,
    layout: { 'icon-image': 'nothing', 'icon-size': ['case', modelled, 1.8, 1], 'icon-padding': 0, 'icon-overlap': 'always' },
  });
  map.addLayer({
    ...kinds,
    id: 'near-kinds',
    minzoom: NEAR,
    layout: { ...kinds.layout, 'icon-overlap': ['step', ['zoom'], 'never', 14, 'always'] },
  });
  // Its picture covers the orange dot, unless another one is in the way
  map.addLayer({
    id: 'pictures',
    type: 'symbol',
    source: 'places',
    filter: ['all', ['get', 'pictured'], near],
    layout: {
      'icon-image': ['get', 'id'],
      'icon-size': byZoom(4, 0.44, 5.3, 0.56, 8, 1),
      'icon-padding': 0,
      'symbol-sort-key': wholeFirst,
    },
  });
  // The place that has the pop-up always has its own drawing, even where that of another was. As the last layer it is given room first.
  map.addLayer({ ...kinds, id: 'shown', filter: only(), layout: { ...kinds.layout, 'icon-overlap': 'always' } });
  around = [...streets, 'villages', 'towns', 'keep-off', ...DOTS];
  map.on('moveend', list);
  let over = false;
  map.on('mousemove', (e) => {
    const now = !!under(e.point);
    if (now !== over) map.getCanvas().style.cursor = now ? 'pointer' : '';
    over = now;
  });
}

const only = (id = '') => ['all', ['!', ['get', 'modelled']], ['==', ['get', 'id'], id]];

const SHARP = 2, // pixels of a marker's picture to one of the page
  PALE = '#fff3d6',
  FULL = Math.PI * 2;
function drawing(size) {
  const g = Object.assign(document.createElement('canvas'), { width: size * SHARP, height: size * SHARP }).getContext('2d');
  g.scale(SHARP, SHARP);
  return g;
}
const finished = (g) => g.getImageData(0, 0, g.canvas.width, g.canvas.height);
const disc = (g, middle, radius, colour) => {
  g.fillStyle = colour;
  g.beginPath();
  g.arc(middle, middle, radius, 0, FULL);
  g.fill();
};
function badge(colour, box, path) {
  const g = drawing(26);
  disc(g, 13, 13, 'rgba(0,0,0,0.45)');
  disc(g, 13, 12, PALE);
  disc(g, 13, 10.8, colour);
  g.translate(5, 5);
  g.scale(16 / box, 16 / box);
  g.fillStyle = '#fff';
  g.fill(new Path2D(path));
  return finished(g);
}
// The small picture of a place's model, in a ring. Without one it is an orange dot.
async function picture(place) {
  const image = Object.assign(new Image(), { src: `/img/places/small/${place.id}.webp` });
  await image.decode();
  const g = drawing(52),
    side = image.naturalHeight;
  disc(g, 26, 26, 'rgba(0,0,0,0.25)');
  disc(g, 26, 25.2, ORANGE);
  g.beginPath();
  g.arc(26, 26, 22.2, 0, FULL);
  g.clip();
  g.drawImage(image, (image.naturalWidth - side) / 2, 0, side, side, 3.5, 3.5, 45, 45);
  map.addImage(place.id, finished(g), { pixelRatio: SHARP });
  place.pictured = true;
}

// Which zooms the dots, roads and names of towns show at: all of them, or only from further out than a place that is open.
export function showUpTo(zoom = 24) {
  top = zoom;
  goAt(map, around, zoom);
}

export function loadPlaces() {
  return (listing ||= (async () => {
    const answer = await fetch('/places.geojson');
    if (!answer.ok) throw new Error(`places.geojson ${answer.status}`);
    places = (await answer.json()).features.map(({ id, geometry, properties }) => ({
      id,
      at: geometry.coordinates,
      modelled: 'json_url' in properties,
      kind: kindOf(properties.tags),
      ...properties,
    }));
    places.sort((a, b) => byName(a.name, b.name));
    learnInside(places);
    if (form && location.pathname === EVERY) takeAddress();
    draw();
    Promise.allSettled(places.filter((p) => p.modelled).map(picture)).then(() => draw());
  })().catch((error) => {
    listing = null; // so that it is tried again
    throw error;
  }));
}
// Small pictures for the list and the pop-ups, which both work without them.
let picturing;
const loadPictures = () =>
  (picturing ||= fetch('/places/pictures.json')
    .then((answer) => (answer.ok ? answer.json() : Promise.reject(new Error(`pictures.json ${answer.status}`))))
    .then((found) => (pictures = found))
    .catch((error) => {
      picturing = null;
      console.log(error);
    }));
export const allHere = () => places.length > 0; // the list has come
export const everyPlace = () => places;
export const placeOf = (id) => places.find((p) => p.id === id);

// The panel is in the page already at /places. On the page of a place, it comes from there the first time it is asked for.
function fill() {
  return (filling ||= (async () => {
    if (!$('filters')) {
      const answer = await fetch(EVERY, { cache: 'no-cache' }); // an older page might not go with this script
      if (!answer.ok) throw new Error(`${EVERY} ${answer.status}`);
      const page = new DOMParser().parseFromString(await answer.text(), 'text/html');
      $('every').replaceChildren(...[...page.getElementById('every').childNodes].map((n) => document.importNode(n, true)));
    }
    form = $('filters');
    form.addEventListener('change', (e) => {
      if (e.target.name === 'nation') offerCounty(null); // the one that was chosen is in another nation
      popup?.remove();
      rows = ROWS;
      refresh();
      remember();
      goTo((me && nearMe()) || bounds() || country());
    });
    $('in-view').addEventListener('click', (e) => {
      const { place, whole } = e.target.closest('a')?.dataset || {};
      if (whole || placeOf(place)?.modelled) follow(e, whole || place);
      else if (place) look(e, placeOf(place));
    });
    $('more-places').onclick = () => {
      const last = $('in-view').querySelectorAll('li').length;
      rows += ROWS;
      list();
      $('in-view').querySelectorAll('li')[last]?.querySelector('a').focus({ preventScroll: true });
    };
    $('near-me').hidden = !navigator.geolocation;
    $('near-me').onclick = () => (me ? forgetMe() : findMe());
    suggestIn(document.querySelector('#every input[name="q"]'), ({ id }) => {
      const place = placeOf(id);
      if (!place || place.modelled) return place ? enter(id) : location.assign(`/place/${id}`);
      if (!wanted().includes(place)) clear();
      show(place);
      lower().then(() => goTo({ center: place.at, zoom: 11 }));
    });
  })().catch((error) => {
    filling = null;
    throw error;
  }));
}
// A link to a place opens it on this map, and still works in a new tab.
const elsewhere = (e) => e.metaKey || e.ctrlKey || e.shiftKey || e.altKey;
export function follow(e, id) {
  if (elsewhere(e)) return;
  e.preventDefault();
  enter(id);
}
// One with no model only has a pop-up. It is on the part of the map that shows already, so the list stays as it is.
function look(e, place) {
  if (elsewhere(e)) return;
  e.preventDefault();
  lower().then(() => show(place));
}

// Sets the menus to what the address says.
function takeAddress() {
  const asked = new URLSearchParams(location.search);
  offerTag(asked.get('tag'));
  for (const name of MENUS) {
    form.elements[name].value = asked.get(name) || '';
    if (form.elements[name].selectedIndex < 0) form.elements[name].value = ''; // there isn't one like that
  }
  offerCounty(asked.get('county'));
  return asked;
}

let goTo; // moves the map to a camera
// Makes the panel say what the address does, and returns where the map should go for that, if anywhere.
export async function showPlaces(go) {
  goTo = go;
  // site/worker/index.js sends people here from /place with a ? or & at the end
  if (/[?&]$/.test(location.href)) history.replaceState(history.state, '', location.href.slice(0, -1));
  await Promise.all([fill(), loadPlaces()]);
  open = true;
  loadPictures().then(() => {
    listed = ''; // the same places, with their pictures
    list();
  });
  const asked = takeAddress();
  refresh();
  const one = placeOf(asked.get('place'));
  if (one) {
    show(one);
    return { center: one.at, zoom: 11 };
  }
  return narrowed() ? bounds() : null;
}
export function hidePlaces() {
  open = false;
  popup?.remove();
  forgetMe();
  clear();
}
// Everything is on the map again, whatever was chosen in the panel.
function clear() {
  if (form) for (const name of MENUS) form.elements[name].value = '';
  offerCounty(null);
  rows = ROWS;
  refresh();
}

// The menu only has the kinds that most people want. An address can ask for any tag, which then joins them.
function offerTag(id) {
  const menu = form.elements.tag;
  if (!id || [...menu.options].some((option) => option.value === id)) return;
  const tag = places.flatMap((p) => p.tags || []).find((one) => tagId(one) === id);
  if (tag) menu.add(new Option(tagName(tag).replace(/^./, (c) => c.toUpperCase()), id));
}

// A county's own page links to the map of it. Only then is there a menu for it, to go back to the whole nation.
function offerCounty(id) {
  form?.elements.county?.remove();
  const one = id && places.find((p) => p.council && slugOf(p.country) === picked('nation') && slugOf(p.council) === id);
  if (!one) return;
  const options = [new Option(`All of ${one.country}`, ''), new Option(one.council, id, true, true)];
  const menu = el('select', { name: 'county', autocomplete: 'off' }, ...options);
  menu.setAttribute('aria-label', 'County');
  form.elements.nation.after(menu);
}

const picked = (name) => form?.elements[name]?.value;
const narrowed = () => MENUS.some(picked);
const wanted = () =>
  places.filter(
    (p) =>
      (!picked('tag') || p.tags?.some((tag) => tagId(tag) === picked('tag'))) &&
      (!picked('period') || slugOf(p.period || '') === picked('period')) &&
      (!picked('nation') || slugOf(p.country) === picked('nation')) &&
      (!picked('county') || slugOf(p.council || '') === picked('county')) &&
      (!picked('organisation') || p.organisations.includes(picked('organisation'))),
  );

const chosen = () => ({
  type: 'FeatureCollection',
  features: wanted().map(({ id, at, name, modelled, kind, model_in, pictured = false }) => ({
    type: 'Feature',
    geometry: { type: 'Point', coordinates: at },
    properties: { id, name, modelled, kind, inside: !!model_in, pictured },
  })),
});
// A part of the map that has nothing on it any more can be finished before the places that were there, which then stay (MapLibre 6.21). So
// if the map is still busy with the last change, it gets this one again afterwards.
let waiting;
function draw() {
  const source = map.getSource('places');
  clearInterval(waiting);
  if (!map.isSourceLoaded('places'))
    waiting = setInterval(() => {
      if (!map.isSourceLoaded('places')) return;
      clearInterval(waiting);
      source.setData(chosen());
    }, 500);
  source.setData(chosen());
}
function refresh() {
  draw();
  if (!form) return;
  const many = wanted().length;
  map.setPaintProperty('dots', 'circle-radius', many < FEW ? BIGGEST_DOTS : many < MANY ? BIG_DOTS : SMALL_DOTS);
  list();
}

// The places on the part of the map that the panel leaves free, those with a model first. Once we know where somebody is, the nearest
// are first instead.
function inView() {
  const { left, top, right, bottom } = room(),
    { clientWidth, clientHeight } = map.getContainer();
  const some = wanted().filter(({ at }) => {
    const { x, y } = map.project(at);
    return x >= left && y >= top && x <= clientWidth - right && y <= clientHeight - bottom;
  });
  return me ? some.sort((a, b) => away(a) - away(b)) : some.sort((a, b) => b.modelled - a.modelled); // by name already
}
function list() {
  if (!open || !places.length) return;
  const some = inView(),
    all = wanted().length,
    shown = some.slice(0, rows),
    now = [me, ...shown.map((p) => p.id)].join();
  const count = (n) => n.toLocaleString('en-GB');
  const said = `${some.length < all ? `${count(some.length)} of ` : ''}${count(all)} ${all === 1 ? 'place' : 'places'}${some.length < all ? ' in view' : ''}`;
  if ($('shown').textContent !== said) $('shown').textContent = said; // it is read aloud whenever it changes
  $('more-places').hidden = some.length <= rows;
  if (now === listed) return;
  listed = now;
  const none = all ? 'None on this part of the map. Zoom out to see more.' : 'No places are all of these. Try changing one of the menus.';
  $('in-view').querySelector('ul').replaceChildren(...(shown.length ? shown.map(row) : [el('li', { className: 'none', textContent: none })]));
}
// As `map` in site/worker/pages.js makes the first ones
function row(place) {
  const [src, credit] = pictures[place.id] || [];
  const picture = src
    ? el('img', { src, alt: '', title: credit || '', width: 64, height: 48, loading: 'lazy' })
    : el('span', { className: 'no', textContent: place.modelled ? '3D' : '' });
  const where = [me && far(away(place)), place.council, !(me && place.council) && place.country].filter(Boolean).join(', ');
  const a = el('a', { className: 'row', href: `/place/${place.id}` }, picture, el('span', {}, el('b', { textContent: place.name }), el('small', { textContent: where })));
  a.dataset.place = place.id;
  const on = placeOf(place.model_in?.place),
    whole = on || placeOf(place.part_of);
  if (!whole) return el('li', {}, a);
  const [before, name, after] = on ? onMapOf(on.name) : ['Part of ', whole.name, ''];
  const link = el('a', { href: `/place/${whole.id}`, textContent: name });
  link.dataset[whole.modelled ? 'whole' : 'place'] = whole.id;
  return el('li', {}, a, el('p', { className: 'whole' }, before, link, after));
}

// Where somebody is. We aren't sent it, and it isn't kept or put in the address. The map only gets its usual tiles of that part.
const MILE = 1609.344;
const away = (place) => (place.metres?.from === me ? place.metres : (place.metres = { from: me, n: new ml.LngLat(...me).distanceTo(new ml.LngLat(...place.at)) })).n;
const far = (metres) => {
  const miles = metres / MILE,
    said = miles < 9.95 ? miles.toFixed(1) : Math.round(miles).toLocaleString('en-GB');
  return miles < 0.1 ? 'Here' : `${said} ${said === '1.0' ? 'mile' : 'miles'} away`;
};
let spot; // their dot on the map
function findMe() {
  const button = $('near-me'),
    sorry = (words) => {
      button.disabled = false;
      $('shown').textContent = words;
    };
  button.disabled = true;
  navigator.geolocation.getCurrentPosition(
    ({ coords }) => {
      button.disabled = false;
      if (!open) return;
      me = [coords.longitude, coords.latitude];
      if (away(places.reduce((a, b) => (away(b) < away(a) ? b : a))) > 100 * MILE) {
        me = null;
        return sorry('You are a long way from all of these places.');
      }
      button.setAttribute('aria-pressed', 'true');
      spot = new ml.Marker({ element: el('div', { className: 'me', title: 'You are here' }) }).setLngLat(me).addTo(map);
      popup?.remove();
      rows = ROWS;
      list();
      lower().then(() => me && goTo(nearMe()));
    },
    ({ code }) => sorry(code === 1 ? "Your browser didn't let us see where you are." : "We couldn't find out where you are."),
    { timeout: 15000, maximumAge: 300000 },
  );
}
function forgetMe() {
  me = null;
  spot?.remove();
  $('near-me')?.setAttribute('aria-pressed', 'false');
  list();
}
// Shows where they are with the nearest few places.
function nearMe() {
  const box = new ml.LngLatBounds(me, me);
  for (const p of wanted().sort((a, b) => away(a) - away(b)).slice(0, 8)) box.extend(p.at);
  return fitting(box);
}
// The whole country, in the part of the map that the panel leaves free. The map asks before it has places too.
export const country = (on = map, pad = room) => fitting(WHOLE, on, pad);
function bounds() {
  const box = new ml.LngLatBounds();
  for (const p of wanted()) box.extend(p.at);
  return box.isEmpty() || !narrowed() ? null : fitting(box);
}
const MARGIN = { top: 32, right: 60, bottom: 56, left: 60 }; // for the picture of a place at the edge, and its name
function fitting(box, on = map, pad = room) {
  const around = Object.fromEntries(Object.entries(pad()).map(([side, covered]) => [side, covered + MARGIN[side]]));
  const { center, zoom } = on.cameraForBounds(box, {
    padding: around,
    absolutePadding: true,
    maxZoom: 11,
    bearing: 0,
    pitch: 0,
  });
  return { center, zoom };
}

// Keeps what is shown in the address, so that it can be sent to somebody.
function remember(place) {
  if (location.pathname !== EVERY) return;
  const said = { tag: picked('tag'), period: picked('period'), nation: picked('nation'), county: picked('county'), organisation: picked('organisation'), place },
    query = new URLSearchParams(Object.entries(said).filter(([, v]) => v));
  history.replaceState(null, '', (query.size ? `?${query}` : EVERY) + location.hash); // main.js keeps the camera after the #
}

// The place at a point on the screen, with a little room for fingers: the one whose drawing or name is there, or else the nearest. One
// with a model wins, and one whose dot is behind the drawing of another can't be meant.
function under({ x, y }, room = 6) {
  if (map.getZoom() >= top) return null;
  const at = (f) => map.project(f.geometry.coordinates);
  const away = (f) => {
    const p = at(f);
    const { modelled, inside } = f.properties;
    return Math.hypot(p.x - x, p.y - y) - (modelled ? 1000 : 0) + (inside && map.getZoom() < NEAR ? 500 : 0);
  };
  const near = (some) => some.sort((a, b) => away(a) - away(b));
  const box = [
    [x - room, y - room],
    [x + room, y + room],
  ];
  const found = near(map.queryRenderedFeatures(box, { layers: DOTS }));
  if (!found.length) return null;
  const topmost = (point, layers) => {
    const all = map.queryRenderedFeatures(point, { layers }); // the top layer comes first
    return near(all.filter((f) => f.layer.id === all[0].layer.id))[0];
  };
  const behind = (f) => {
    const pin = topmost(at(f), PINS);
    return pin && pin.properties.id !== f.properties.id;
  };
  return topmost([x, y], PINS) || topmost([x, y], NAMES) || found.find((f) => !behind(f)) || found[0];
}
// Returns whether there was a place there.
export function tapPlace(point) {
  const found = under(point, matchMedia('(pointer: coarse)').matches ? 16 : 6),
    place = found && placeOf(found.properties.id);
  if (place?.modelled) enter(place.id);
  else if (place) show(place);
  return !!place;
}

function show(place) {
  popup?.remove();
  const names = Object.entries(place.other_names || {}).flatMap(([lang, all]) => all.map((name) => [lang, name]));
  const name = el('a', { href: `/place/${place.id}`, textContent: place.name });
  if (place.modelled) name.onclick = (e) => follow(e, place.id);
  const more = el('a', { href: name.href, textContent: place.modelled ? 'Open in 3D' : 'See more' });
  more.onclick = name.onclick;
  const middle = new ml.LngLat(...place.at),
    others = wanted().filter((p) => p !== place && Math.abs(p.at[1] - place.at[1]) < 0.01 && middle.distanceTo(new ml.LngLat(...p.at)) < BESIDE);
  const also = others.flatMap((p, i) => {
    const link = el('a', { href: `/place/${p.id}`, textContent: p.name });
    link.onclick = (e) => (p.modelled ? follow(e, p.id) : look(e, p));
    return i ? [', ', link] : [link];
  });
  const words = el(
    'div',
    {},
    el('b', {}, name),
    ...names.map(([lang, textContent]) => el('p', { className: 'muted', lang, textContent })),
    el('p', { textContent: place.description }),
    el('p', { className: 'muted', textContent: place.operator.join(', ') }),
    ...(also.length ? [el('p', {}, 'Also here: ', ...also)] : []),
    el('p', {}, more),
  );
  const mine = (popup = new ml.Popup({ offset: 12, maxWidth: '280px', focusAfterOpen: false }).setLngLat(place.at).setDOMContent(words).addTo(map));
  map.setFilter('shown', only(place.id));
  remember(place.id);
  mine.on('close', () => {
    map.setFilter('shown', only());
    remember();
  });
  loadPictures().then(() => {
    const [src, credit] = pictures[place.id] || [];
    if (src && mine.isOpen())
      words.prepend(el('figure', {}, el('img', { src, alt: '', width: 252, height: 130 }), ...(credit ? [el('figcaption', { textContent: credit })] : [])));
    setTimeout(fitPopup, 300, mine); // the map may be about to go there, and the panel of a phone may be sliding
  });
}
// Moves the map just enough for the whole of a pop-up to be seen, beside or above the panel.
function fitPopup(mine, tries = 3) {
  if (!mine.isOpen()) return;
  if (map.isMoving()) return void map.once('moveend', () => fitPopup(mine, tries));
  mine.setOffset(12); // it chooses its side again, now that it has its picture
  const box = mine.getElement().getBoundingClientRect(),
    all = map.getContainer().getBoundingClientRect(),
    covered = room(),
    gap = 8;
  const over = (from, to, low, high) => (from < low ? from - low : Math.max(0, Math.min(to - high, from - low)));
  const x = over(box.left, box.right, all.left + covered.left + gap, all.right - covered.right - gap),
    y = over(box.top, box.bottom, all.top + covered.top + gap, all.bottom - covered.bottom - gap);
  if ((!x && !y) || !tries) return;
  map.once('moveend', () => setTimeout(fitPopup, 0, mine, tries - 1)); // it can change sides on the way
  map.panBy([x, y], { duration: matchMedia('(prefers-reduced-motion: reduce)').matches ? 0 : 300 });
}
// For the Escape key. Returns whether there was one to close.
export function closePopup() {
  if (!popup?.isOpen()) return false;
  const inside = popup.getElement().contains(document.activeElement);
  popup.remove();
  if (inside) map.getCanvas().focus({ focusVisible: false }); // so that the keyboard goes on from the map
  return true;
}
