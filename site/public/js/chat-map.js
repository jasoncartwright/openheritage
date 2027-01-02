// The map that the tool show_map shows in a chat, with the places that were found.
import { begin, bigger, el, link, say } from './chat.js';

const SHARED = 'https://opencommons.uk/shared/',
  VERSION = '?v=6.21.0'; // of MapLibre
const STYLES = 'https://maptiles.opencommons.uk/styles/';
const CLOSEST = 12; // the zoom for one place, or for some that are side by side
const stage = document.getElementById('stage'),
  words = document.getElementById('words');
let map, theme;

const styleNow = () => STYLES + (document.documentElement.dataset.theme === 'dark' ? 'dark' : 'bright');
const about = (p) => [
  el('b', { textContent: p.name }),
  el('div', { className: 'quiet', textContent: [p.county || p.country, p.miles !== undefined && `${p.miles} miles away`].filter(Boolean).join(', ') }),
  p.description && el('div', { textContent: p.description }),
  link(p.url, p.has_model ? 'Open its page and 3D map' : 'Open its page'),
];

// The map's software draws with the help of a worker. Most chats let a page start only one that it made itself, and then only of the old kind,
// which has to get the software by itself. What it is sent before that comes is kept until then.
const WORKER = URL.createObjectURL(
  new Blob(
    [
      `const early = [];
const keep = (event) => early.push(event.data);
addEventListener('message', keep);
import('${SHARED}maplibre-gl-worker.mjs${VERSION}').then(() => {
  removeEventListener('message', keep);
  if (early[0] === 'try') postMessage('works');
  else for (const data of early) dispatchEvent(new MessageEvent('message', { data }));
});`,
    ],
    { type: 'text/javascript' },
  ),
);
// Some chats don't allow any, and then the map would stay empty.
const canWork = () =>
  new Promise((resolve) => {
    try {
      const worker = new Worker(WORKER);
      const done = (works) => {
        worker.terminate();
        resolve(works);
      };
      worker.onmessage = () => done(true);
      worker.onerror = () => done(false);
      setTimeout(done, 8000, false);
      worker.postMessage('try');
    } catch {
      resolve(false);
    }
  });

async function show({ places, near, total, attribution }) {
  map?.remove();
  map = null;
  stage.hidden = false;
  words.replaceChildren();
  if (!places.length) {
    say('No places were found.');
    return;
  }
  const count = total > places.length ? `${places.length} of ${total.toLocaleString('en-GB')} places` : `${total} place${total === 1 ? '' : 's'}`;
  const credit = el('p', { className: 'quiet', textContent: attribution });
  const summary = el('p', { textContent: near ? `${count}, nearest to ${near.name} first` : count });
  const asList = () => {
    stage.hidden = true;
    words.replaceChildren(summary, el('ul', {}, ...places.map((p) => el('li', {}, ...about(p)))), credit);
  };
  if (!(await canWork())) return asList();
  try {
    await draw(places, near);
    words.replaceChildren(summary, credit);
  } catch {
    asList();
  }
}

async function draw(places, near) {
  const { Map, Marker, Popup, LngLatBounds, NavigationControl, setWorkerUrl } = await import(`${SHARED}maplibre-gl.mjs${VERSION}`);
  setWorkerUrl(`${WORKER}#.cjs`); // the end of its name tells the software which kind it is
  const box = new LngLatBounds();
  for (const p of near ? [...places, near] : places) box.extend([p.longitude, p.latitude]);
  const holder = el('div');
  holder.style.cssText = 'position:absolute;inset:0;color:#26302a';
  stage.querySelector('.maplibregl-map')?.remove();
  stage.append(holder);
  theme = styleNow();
  map = new Map({
    container: holder,
    style: theme,
    bounds: box,
    fitBoundsOptions: { padding: 50, maxZoom: CLOSEST },
    cooperativeGestures: true, // so that scrolling the chat doesn't get stuck in it
    attributionControl: { compact: true },
  });
  map.addControl(new NavigationControl({ showCompass: false }), 'top-right');
  const fill = bigger();
  if (fill) stage.append(el('div', { className: 'tools', style: 'right:auto;left:10px' }, fill));
  if (near) new Marker({ element: el('div', { className: 'from', title: near.name }) }).setLngLat([near.longitude, near.latitude]).addTo(map);
  // The first ones are the best, so they are on top, and come first with the keyboard
  places.forEach((p, i) => {
    const pin = el('button', { type: 'button', className: p.has_model ? 'pin drawn' : 'pin', title: p.name, ariaLabel: p.name });
    pin.style.zIndex = places.length - i;
    const popup = new Popup({ offset: 12, maxWidth: '260px' }).setDOMContent(el('div', {}, ...about(p)));
    new Marker({ element: pin }).setLngLat([p.longitude, p.latitude]).setPopup(popup).addTo(map);
  });
  await new Promise((resolve, reject) => {
    map.once('load', resolve);
    setTimeout(reject, 15000, new Error('The map took too long'));
  });
  say('');
}

document.head.append(
  el('style', {
    textContent: `.pin { width: 16px; height: 16px; padding: 0; border: 2px solid #fff; border-radius: 50%; background: #1a5fb4; cursor: pointer; box-shadow: 0 0 3px #0008; }
.pin.drawn { background: #d9480f; width: 18px; height: 18px; }
.from { width: 12px; height: 12px; border: 3px solid #26302a; border-radius: 50%; background: #fff; }
.maplibregl-popup-content { color: #26302a; --link: #1a5fb4; --quiet: #5b655f; }
li { margin-bottom: 8px; }`,
  }),
);
begin('OpenHeritage map', show, () => {
  if (map && theme !== styleNow()) map.setStyle((theme = styleNow()));
  map?.resize();
});
