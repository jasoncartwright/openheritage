// Every place and organisation, from the lists that the pipeline publishes.
import { onMapOf } from '../public/js/guide.js';
import { tagId } from '../public/js/tags.js';

export const PAGE = 100; // places in one page of a list
const MINUTE = 60_000;
const FILES = ['places.geojson', 'organisations.json'];
// The rest works without these: photos of places with no model yet, videos, what is inside those with one, both by place, and the
// pictures for links that are shared. Last is how many photos there are with those that no page shows
const EXTRAS = ['photos.json', 'things.json', 'share.json', 'videos.json', 'photo-count.json'];
export const byName = new Intl.Collator('en', { numeric: true }).compare;
let kept; // reading the lists takes a while, so they are kept between requests, and once a minute we ask if they have changed

export const forget = () => (kept = null); // for the tests
// Some places are only drawn in the model of another, which their `model_in` says, and the rest that are modelled have their own.
export const hasOwn = (place) => place.modelled && !place.model_in;
// The page of a place with no model shows this many photos, and one that has more has a page for them all, /place/<slug>/photos.
export const SHOWN = 5;
export const hasMore = (place) => !place.modelled && place.photos.length > SHOWN;
export const drawn = new WeakMap(); // what the first kind are there, with what is searched for
// The bigger place that each one is drawn in or part of, for those that have one, and how to say so round a link to it.
export const belongs = new WeakMap();
export const slugOf = (name) => name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
// A county, or whatever area the council covers there, is known by its nation as well, as its address is: england/nottinghamshire.
export const countyOf = (place) => place.council && `${slugOf(place.country)}/${slugOf(place.council)}`;

// Nothing if the lists haven't been published.
export async function lists(env) {
  if (kept?.until > Date.now()) return kept;
  const objects = await Promise.all([...FILES, ...EXTRAS].map((key) => env.BUILDS.get(key)));
  if (FILES.some((_, i) => !objects[i])) return null;
  const etags = objects.map((object) => object?.httpEtag).join();
  const published = objects[0].uploaded; // when the list was last sent, whether or not it had changed
  if (kept?.etags === etags) {
    kept.published = published;
    kept.until = Date.now() + MINUTE;
    await Promise.all(objects.map((object) => object?.body?.cancel?.()));
    return kept;
  }
  const [found, bodies, photos, inside, shared, videos, counted] = await Promise.all(objects.map((object) => object && contents(object)));
  const places = found.features
    .map(({ id, geometry, properties }) => ({
      id,
      at: geometry.coordinates,
      modelled: 'json_url' in properties,
      photos: photos?.[id] || [],
      videos: videos?.[id] || [],
      ...properties,
    }))
    .sort((a, b) => byName(a.name, b.name));
  const byId = new Map(places.map((p) => [p.id, p]));
  belongings(places, byId);
  const elsewhere = drawnElsewhere(places);
  const things = Object.entries(inside || {}).flatMap(([id, some]) => {
    const place = byId.get(id); // one with no page of its own yet has nothing to open
    if (!place?.modelled) return [];
    return some.flatMap((thing) => {
      const itself = elsewhere.get(`${id}/${thing.id}`); // a place in the list, which is found as that and not twice
      if (itself) drawn.set(itself, thing);
      return itself ? [] : [{ ...thing, place }];
    });
  });
  const nations = new Map();
  for (const { country } of places) nations.set(country, (nations.get(country) || 0) + 1);
  const counties = new Map();
  for (const place of places) {
    const key = countyOf(place);
    if (!key) continue; // a rock at sea, or an island outside the UK
    const nation = { id: slugOf(place.country), name: place.country };
    if (!counties.has(key)) counties.set(key, { id: slugOf(place.council), key, name: place.council, nation, places: 0 });
    counties.get(key).places++;
  }
  const tags = new Map();
  for (const tag of places.flatMap((place) => place.tags || [])) tags.set(tag, (tags.get(tag) || 0) + 1);
  const { licence, licence_url, attribution } = found;
  return (kept = {
    etags,
    published,
    until: Date.now() + MINUTE,
    places,
    byId,
    elsewhere, // places that are drawn in another's model, by where they are in it: tower-of-london/tower-bridge
    shared: shared || {},
    photos: counted?.photos,
    things: things.sort((a, b) => byName(a.name, b.name)),
    nations: [...nations].map(([name, count]) => ({ id: slugOf(name), name, places: count })).sort((a, b) => b.places - a.places),
    counties: [...counties.values()].sort((a, b) => byName(a.name, b.name)),
    organisations: [...bodies.organisations].sort((a, b) => b.places - a.places),
    tags: [...tags].map(([name, count]) => ({ id: tagId(name), name, places: count })).sort((a, b) => byName(a.name, b.name)),
    terms: { licence, licence_url, attribution },
  });
}

// Notes which bigger place each of these belongs to.
export function belongings(places, byId) {
  for (const p of places) {
    const [on, whole] = [p.model_in?.place, p.part_of].map((id) => byId.get(id));
    if (on || whole) belongs.set(p, on ? { place: on, words: onMapOf(on.name) } : { place: whole, words: ['Part of ', whole.name, ''] });
  }
}
// Those that are drawn in another's model, by where they are in it.
export const drawnElsewhere = (places) =>
  new Map(places.filter((p) => p.model_in).map((p) => [`${p.model_in.place}/${p.model_in.thing}`, p]));

async function contents(object) {
  if (object.httpMetadata?.contentEncoding !== 'gzip') return object.json();
  return new Response(object.body.pipeThrough(new DecompressionStream('gzip'))).json(); // R2 hands it over as it is stored
}

export const inNation = (id) => (place) => slugOf(place.country) === id;
export const inCounty = (key) => (place) => countyOf(place) === key;
export const lookedAfterBy = (id) => (place) => place.organisations.includes(id);
// Only the places in the nation, its county and of the organisation that an address asks for, or all of them if it asks for none.
export const within = (places, asked) => {
  const [nation, county, organisation] = ['nation', 'county', 'organisation'].map((name) => asked.get(name));
  return places.filter(
    (p) =>
      (!nation || inNation(nation)(p)) &&
      (!county || inCounty(`${nation}/${county}`)(p)) &&
      (!organisation || lookedAfterBy(organisation)(p)),
  );
};
export const tagged = (id) => (place) => !!place.tags?.some((tag) => tagId(tag) === id);

// The kinds of list that have a page: which places are in one, and where it is. Each is found by its id, or a county by its key.
export const IN = { nation: inNation, county: inCounty, organisation: lookedAfterBy, tag: tagged };
export const groupsOf = (all, kind) => ({ nation: all.nations, county: all.counties, organisation: all.organisations, tag: all.tags })[kind];
export const findGroup = (all, kind, id) => groupsOf(all, kind).find((g) => (g.key || g.id) === id);
export const pathOf = (kind, { id, key }) => (kind === 'county' ? `/nation/${key}` : `/${kind}/${id}`);

export const otherNames = (place) =>
  Object.entries(place.other_names || {}).flatMap(([lang, names]) => names.map((n) => [lang, n]));

// A place's ids in other lists, which are kept as [{ scheme, id, type, url }].
export const LISTS = { nhle: 'NHLE', hes: 'HES', cadw: 'Cadw', nismr: 'NISMR', dfc: 'DfC' }; // as in pipeline/identifiers.py
export const idFrom = (place, scheme) => place.identifiers?.find((entry) => entry.scheme === scheme);
export const listed = (place) => (place.identifiers || []).filter((entry) => LISTS[entry.scheme]);
export const written = ({ scheme, id }) => `${LISTS[scheme]} ${id}`; // such as NHLE 1201161

// Words as they are compared: no accents, apostrophes or capitals, and the ways people shorten names made the same.
export const plain = (text) =>
  text
    .normalize('NFD')
    .replace(/\p{M}|['’‘]/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .replace(/\bsaint\b/g, 'st')
    .replace(/\bha ha\b/g, 'haha') // or a ha-ha would be found wherever a word begins with ha
    .replace(/\band\b/g, ' ')
    .replace(/ +/g, ' ')
    .trim();

const SIMILAR = 0.65; // how much of two names has to be the same, from 0 to 1, for one to be a misspelling of the other
const spelt = new WeakMap(); // the names of each thing, ready to be compared
const pairs = (text) => {
  const padded = ` ${text} `;
  return new Set(Array.from({ length: padded.length - 1 }, (_, i) => padded.slice(i, i + 2)));
};

// What somebody may have wanted from an address that has nothing at it: the nations, counties, organisations, tags and places that are named in it
// or have almost the same name, best first. The words in the middle of our own addresses are left out.
export function near({ places, nations, counties, organisations, tags }, path, most) {
  const parts = path
    .slice(0, 200)
    .split('/')
    .filter((part) => !/^(places?|nations?|organisations?|tags?|walk|3d|)$/.test(part))
    .map((part) => plain(part.replace(/%20|\.html?$/g, ' ')))
    .filter((part) => part.length > 2)
    .slice(-3);
  const scored = (one) => {
    if (!spelt.has(one)) {
      const names = [one.id, one.name, ...otherNames(one).map(([, name]) => name)].map(plain);
      spelt.set(one, [...new Set(names)].map((name) => [` ${name} `, pairs(name)]));
    }
    return Math.max(0, ...parts.flatMap((part) => spelt.get(one).map(([name, has]) => alike(part, name, has))));
  };
  return [...nations, ...counties, ...organisations, ...tags, ...places]
    .map((one) => [scored(one), one])
    .filter(([score]) => score >= SIMILAR)
    .sort((a, b) => b[0] - a[0])
    .slice(0, most)
    .map(([, one]) => one);
}

function alike(part, name, has) {
  const wanted = pairs(part);
  let same = 0;
  for (const pair of wanted) if (has.has(pair)) same++;
  const score = (2 * same) / (wanted.size + has.size);
  return part.split(' ').every((word) => name.includes(` ${word} `)) ? Math.max(score, SIMILAR) : score;
}
