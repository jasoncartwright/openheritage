// What the lists of a place are, and what they say about each thing and walk in it. The Worker sends them with the page, and main.js draws them
// again with pictures, so both use this.
const TITLES = { Buildings: 'Buildings and gates', Former: 'Former buildings' };

// The kinds of thing, in the order that the guide first comes to each.
function sections(guide) {
  return [...new Set(guide.map((p) => p.group))].map((g) => ({
    id: g.toLowerCase(),
    name: g,
    title: TITLES[g] || g,
    things: guide.filter((p) => p.group === g),
  }));
}
// Spots to look from, which are in the guide beside the things to look at.
const VIEWPOINTS = 'Viewpoints';
export const isViewpoint = (p) => p?.group === VIEWPOINTS;
// Gives each thing the grade that it is listed at. `listed` is the official list entries at the place.
export function addGrades(guide, listed) {
  const grades = new Map(listed.map((l) => [l.listing, l.grade]));
  for (const p of guide) p.grade = p.listing?.map((n) => grades.get(n)).find(Boolean);
}
// Such as "Demolished in 1938", or "Moved on 22 October 2025" where the day is known.
export const ending = ({ former: { end, ended } }) => `${end[0].toUpperCase() + end.slice(1)} ${/^\d+ [A-Z][a-z]/.test(ended) ? 'on' : 'in'} ${ended}`;
export const inShort = (p) => (p.former ? ending(p) : [p.date, p.grade && 'Grade ' + p.grade].filter(Boolean).join(', '));
// Walks with what we say about them, such as their own addresses. `known` is that, and `walks` is every route on the map.
export function addresses(walks, known = []) {
  const ours = new Map(known.map((w) => [w.osm, w]));
  return walks.map((w) => ({ ...ours.get(w.id), ...w, address: ours.has(w.id) ? `walk/${ours.get(w.id).id}` : w.id }));
}
export const howFar = (w) => `${w.distance || w.km} km${w.laps ? `, ${w.laps} laps` : ''}`;

// Everything in the panel of a place, in order. Each part has an id, which is in the address of its list (?list=walks).
export function parts({ guide = [], photos = {} }, walks) {
  const shown = Object.values(photos).filter((p) => p.width),
    kinds = sections(guide),
    former = kinds.filter((p) => p.name === 'Former');
  return [
    ...kinds.filter((p) => p.name !== 'Former'),
    { id: 'walks', name: 'Walks', title: 'Walks', under: 'Routes from OpenStreetMap', walks },
    { id: 'photos', name: 'Photos', title: 'Photos', photos: shown.filter((p) => !p.species) },
    {
      id: 'wildlife',
      name: 'Wildlife',
      title: 'Wildlife seen here',
      under: 'Photographed here by visitors and recorded on iNaturalist.',
      photos: shown.filter((p) => p.species),
    },
    ...former,
  ].filter((p) => size(p));
}
// How many there are in a part.
export const size = (p) => (p.things || p.walks || p.photos).length;
// A place with a lot in it starts with its contents, a picture for each part that opens a list. Any other shows everything at once.
export const hasContents = (all) => all.reduce((n, p) => n + (p.photos ? 0 : size(p)), 0) > 5;
// The part whose list `id` asks for. There is none at the contents, or if it asks for something that doesn't exist.
export const chosen = (all, id) => (hasContents(all) && all.find((p) => p.id === id)) || null;

// What is said of a place that is drawn in the model of another, which it needn't be part of: "On the Conwy Castle map", in three
// pieces, because the name in the middle is a link to that one.
export const onMapOf = (name) => ['On the ', name.replace(/^The /, ''), ' map'];
