// Which place is on the map, and where its files are. There is none at /places until one is chosen.
const [, page, slug] = location.pathname.split('/');
// What site/worker/index.js says in the page. There is nothing on a contributor's computer.
const { files, latest: told, inside } = JSON.parse(document.getElementById('settings')?.textContent || '{}');
// Places that are drawn in the model of another, by their ids: { place, thing, name }. Tower Bridge is in the Tower of London's.
// The page has those in the model that it opens, and the others come with the list of every place, before anybody can go to them.
const INSIDE = new Map(Object.entries(inside || {}));
export function learnInside(places) {
  for (const { id, name, model_in } of places) if (model_in) INSIDE.set(id, { place: model_in.place, thing: model_in.thing, name });
}
export const insideOf = (id) => INSIDE.get(id);
export const modelOf = (id) => INSIDE.get(id)?.place ?? id; // the place whose model shows it
export const itselfAt = (place, thing) => [...INSIDE.keys()].find((id) => modelOf(id) === place && INSIDE.get(id).thing === thing);
export let PLACE = page === 'place' && slug ? modelOf(decodeURIComponent(slug)) : null; // openheritage.uk/place/clumber-park
// Where "Suggest a fix" goes. A copy of the site that takes no suggestions can set it to null, which leaves the link out.
export const REPOSITORY = 'https://github.com/OpenCommonsUK/openheritage';
// On openheritage.uk the built files come straight from R2 at files.openheritage.uk, which site/worker/index.js says in the page.
const homeOf = (place) => new URL(`/place/${encodeURIComponent(place)}/`, files || location.origin);
let HOME = homeOf(PLACE);
let latest = told; // the folder that holds each kind of file, and its version, which is also in the page
export function setPlace(place) {
  if (place === PLACE) return;
  PLACE = place;
  HOME = homeOf(place);
  latest = null;
}
export async function findLatest() {
  if (latest) return;
  const r = await fetch(new URL('latest.json', HOME));
  if (!r.ok) throw new Error(`latest.json ${r.status}`);
  latest = await r.json();
}
// Says where the files of another place are, for what its neighbour's map shows of it.
export async function filesOf(place) {
  const home = homeOf(place),
    r = await fetch(new URL('latest.json', home));
  if (!r.ok) throw new Error(`${place} latest.json ${r.status}`);
  const theirs = await r.json();
  return (name) => address(name, home, theirs);
}
export const hasHistory = () => !!latest?.history; // a place on this computer has none, because publishing makes it
export const file = (name) => address(name, HOME, latest);
function address(name, home, latest) {
  const [, kind, rest] = name.match(/^(landscape|photo)\/(.+)/) || [, 'model', name];
  const version = latest.versions?.[kind]; // so that files kept from before a change are never mixed with newer ones
  return new URL(`${latest[kind]}/${rest}${version ? `?v=${version}` : ''}`, home).href;
}
export async function json(name) {
  const r = await fetch(file(name));
  if (!r.ok) throw new Error(`${name} ${r.status}`);
  return r.json();
}
export * from './flat.js';
export function unpack(b64, Type) {
  const s = atob(b64),
    a = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) a[i] = s.charCodeAt(i);
  return new Type(a.buffer);
}
