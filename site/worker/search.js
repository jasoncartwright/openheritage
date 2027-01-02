// Searches every place, and the buildings, gardens and walks inside those with a model.
import { drawn, listed, otherNames, plain, written } from './list.js';

const POSTCODES = 'https://openpostcodes.uk';
const POSTCODE = /^[a-z]{1,2}\d[a-z\d]? ?\d[a-z]{2}$/i;
const NEAR = /^(.*?)\b(?:near|around|close to) +(.+)$/i;
const FAR = 50; // miles. Anything further away isn't near
const SMALL = new Set('a an at by for in near of on the to with'.split(' ')); // these say nothing about what is wanted
const IN_3D = '3d';
const IN_FACTS = 3; // the rank from which the words aren't all in the name
const GROUPS = 5; // the most nations, counties, organisations and tags to offer

// What somebody asked for:
//   places, things  what was found, the best first. Each is { rank, one, miles }, and miles are only there if `near` is
//   groups          nations, counties, organisations and tags with that name, as [kind, it]
//   corrected       what was searched for instead, if a word seems to be misspelt
//   near            where distances are from, as { name, at }
//   unknown         where they should have been from, if we don't know where that is
export async function search(all, asked) {
  const query = asked.trim();
  const [, before, where] = POSTCODE.test(query) ? [null, '', query] : query.match(NEAR) || [];
  const from = where && (await whereIs(all, where));
  if (from) {
    const by = (some) =>
      some
        .map((found) => ({ ...found, miles: distance(from.at, placed(found.one)) }))
        .filter(({ one, miles }) => miles <= FAR && one !== from.itself)
        .sort((a, b) => a.miles - b.miles);
    const { places, things, corrected } = words(all, before);
    const nearby = { places: all.places.map((one) => ({ rank: 0, one })), things: [], corrected: null };
    const found = wantedIn(before).length ? { places, things, corrected } : nearby;
    return { ...found, places: by(found.places), things: by(found.things), groups: [], near: from };
  }
  return { ...words(all, query), groups: groupsIn(all, query), near: null, unknown: where || null };
}

// The same for a program, which can ask for each thing by itself. `keep` says which places or things to look at, and `near` is a postcode, the id
// or name of a place, or a latitude and longitude, such as 54.6,-3.13. What is found is { rank, one, miles }, the nearest first if there is
// a `near`, and `unknown` says that we don't know where that is.
export async function find(all, { kind = 'places', query, keep = () => true, near, within = FAR }) {
  const from = near && (at(near) || placeAt(all, near) || (await whereIs(all, near)));
  if (near && !from) return { found: [], corrected: null, near: null, unknown: near };
  const some = { ...all, places: kind === 'places' ? all.places : [], things: kind === 'things' ? all.things : [] };
  const searched = wantedIn(query || '').length ? words(some, query, all) : { [kind]: some[kind].map((one) => ({ rank: 0, one })), corrected: null };
  let found = searched[kind].filter(({ one }) => keep(one));
  if (from)
    found = found
      .map((one) => ({ ...one, miles: distance(from.at, placed(one.one)) }))
      .filter(({ one, miles }) => miles <= within && one !== from.itself)
      .sort((a, b) => a.miles - b.miles);
  return { found, corrected: searched.corrected, near: from || null, unknown: null };
}
// People also write a question as they would for the search on the site: castles near York.
export const splitNear = (query) => {
  const [, before, where] = query.match(NEAR) || [];
  return where ? { query: before.trim(), near: where } : POSTCODE.test(query) ? { query: '', near: query } : { query };
};
const placeAt = (all, id) => all.byId.has(id) && { name: all.byId.get(id).name, at: all.byId.get(id).at, itself: all.byId.get(id) };
function at(near) {
  const [, first, second] = near.match(/^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$/) || [];
  if (first === undefined) return null;
  const [latitude, longitude] = +first < +second ? [+second, +first] : [+first, +second]; // in the UK, the bigger one is always the latitude
  return { name: `${latitude}, ${longitude}`, at: [longitude, latitude] };
}

const placed = (one) => one.at || one.place.at; // we don't say where a walk is

// Only places, by their words. The page about contributing asks for these.
export const searchPlaces = (all, query) => look(all.places, query).map(({ one }) => one);

// For suggestions while somebody types: only places with the words in one of their names, the best first.
export const named = (all, query) =>
  look(all.places, query)
    .filter(({ rank }) => rank < IN_FACTS)
    .map(({ one }) => one);

// Looks for the words as they are and, if nothing has them all, for the most similar ones that we know, which are in any of `known`.
function words(all, query, known = all) {
  const found = (text) => ({ places: look(all.places, text), things: look(all.things, text) });
  const first = found(query);
  if (first.places.length || first.things.length) return { ...first, corrected: null };
  const corrected = respelt(known, query);
  const second = corrected && found(corrected);
  return second && (second.places.length || second.things.length) ? { ...second, corrected } : { ...first, corrected: null };
}

const wantedIn = (query) => plain(query).split(' ').filter(Boolean);

// Everything that has all of the words, or the beginnings of them, in any order. Those with them in the name come first, then
// those where they are in the facts, then those where they are only in the description.
function look(some, query) {
  const all = wantedIn(query);
  const wanted = all.filter((word) => word !== IN_3D).join(' ');
  if (!all.length) return [];
  const in3d = all.includes(IN_3D);
  const useful = wanted.split(' ').filter((word) => word && !SMALL.has(word));
  const tests = (useful.length ? useful : wanted.split(' ').filter(Boolean)).map((word) => [` ${word}`, ...singulars(word)]);
  const has = (text) => tests.every((ways) => ways.some((way) => text.includes(way)));
  // Whole words come before the beginnings of longer ones, so that a pub is found before anything public
  const whole = (text) => (tests.every(([start, ...others]) => [`${start} `, ...others].some((way) => text.includes(way))) ? 0 : 0.5);
  const joined = wanted.replaceAll(' ', '');
  const found = [];
  for (const one of some) {
    if (in3d && one.modelled === false) continue;
    const { names, facts, everything, own } = wordsOf(one);
    // Or a search for a place would find everything in it
    if (own && wanted && !tests.some((ways) => ways.some((way) => own.includes(way)))) continue;
    const rank = !wanted
      ? 0
      : names.includes(` ${wanted} `)
        ? 0
        : names.some((name) => name.startsWith(` ${wanted}`) || (joined.length > 4 && name.replaceAll(' ', '') === joined))
          ? 1
          : names.some(has)
            ? 2 + Math.min(...names.filter(has).map(whole))
            : has(facts)
              ? IN_FACTS + whole(facts)
              : has(everything)
                ? 4 + whole(everything)
                : null;
    if (rank !== null) found.push({ rank, one });
  }
  return found.sort((a, b) => a.rank - b.rank); // they are in order of name already
}

// "castles" also finds a castle. It has to be the whole word, or "barns" would find Barnsley.
function singulars(word) {
  if (word.length < 4 || !word.endsWith('s') || word.endsWith('ss')) return [];
  const found = [word.slice(0, -1)];
  if (word.endsWith('ies')) found.push(`${word.slice(0, -3)}y`);
  if (/(ch|sh|s|x)es$/.test(word)) found.push(word.slice(0, -2));
  return found.map((one) => ` ${one} `);
}

const known = new WeakMap(); // the words of each place and thing, ready to be compared. Each has a space on both sides
function wordsOf(one) {
  if (!known.has(one)) known.set(one, one.place ? ofThing(one) : ofPlace(one));
  return known.get(one);
}

const spaced = (parts) => ` ${plain(parts.flat().filter(Boolean).join(' '))} `;

function ofPlace(place) {
  const names = [place.name, ...otherNames(place).map(([, name]) => name)];
  const said = [place.council, place.country, place.period, place.operator, place.tags, listed(place).map(written)];
  const it = drawn.get(place) || {}; // in another place's model
  const facts = spaced([names, ...said, it.name, it.kind, it.date, it.architect, it.artist_name, it.listing].flat());
  return { names: names.map((name) => spaced([name])), facts, everything: facts + spaced([place.description, it.description]) };
}

function ofThing({ place, name, kind, date, former, architect, artist_name, listing, description }) {
  const where = [place.name, otherNames(place).map(([, other]) => other), place.council, place.country];
  const its = [name, kind, former, date, architect, artist_name, listing];
  const facts = spaced([its, ...where].flat());
  return { names: [spaced([name])], facts, everything: facts + spaced([description]), own: spaced([its, description].flat()) };
}

// Nations, counties, organisations and tags that have every word in their names.
function groupsIn({ nations, counties, organisations, tags }, query) {
  const wanted = wantedIn(query).filter((word) => !SMALL.has(word));
  if (!wanted.length) return [];
  const has = ({ name }) => wanted.every((word) => [` ${word} `, ...singulars(word)].some((way) => spaced([name]).includes(way)));
  return Object.entries({ nation: nations, county: counties, organisation: organisations, tag: tags })
    .flatMap(([kind, some]) => some.filter(has).map((one) => [kind, one]))
    .sort(([, a], [, b]) => plain(a.name).length - plain(b.name).length || b.places - a.places) // the closest name first
    .slice(0, GROUPS);
}

// Spelling

const vocabularies = new WeakMap(); // every word in a name or a fact, and how often it is there, for each version of the lists
function vocabulary(all) {
  if (!vocabularies.has(all.places)) {
    const found = new Map();
    for (const one of [...all.places, ...all.things])
      for (const word of wordsOf(one).facts.split(' ')) if (/^[a-z]{4,}$/.test(word)) found.set(word, (found.get(word) || 0) + 1);
    vocabularies.set(all.places, found);
  }
  return vocabularies.get(all.places);
}

// The query with each word that we have never seen changed to the most similar one that we have, or nothing if that can't be done.
function respelt(all, query) {
  const seen = vocabulary(all);
  const spellings = [...seen.keys()];
  let changed = false;
  const right = wantedIn(query).map((word) => {
    if (word.length < 4 || SMALL.has(word) || /\d/.test(word) || spellings.some((one) => one.startsWith(word))) return word;
    const most = word.length < 7 ? 1 : 2;
    let best = [most + 1, 0, null];
    for (const [one, times] of seen) {
      const away = difference(word, one, most);
      if (away < best[0] || (away === best[0] && away <= most && times > best[1])) best = [away, times, one];
    }
    if (!best[2]) return word;
    changed = true;
    return best[2];
  });
  return changed ? right.join(' ') : null;
}

// How many letters have to be added, left out, changed or swapped with the next to turn one word into the other. It stops
// counting once there are more than `most`.
function difference(a, b, most) {
  if (Math.abs(a.length - b.length) > most) return most + 1;
  let before = [],
    last = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const row = [i];
    for (let j = 1; j <= b.length; j++) {
      const same = a[i - 1] === b[j - 1];
      row[j] = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (same ? 0 : 1));
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) row[j] = Math.min(row[j], before[j - 2] + 1);
    }
    if (Math.min(...row) > most) return most + 1;
    [before, last] = [last, row];
  }
  return last[b.length];
}

// Where things are

// A postcode, a place or thing in the lists, or a council, which is where the middle one of its places is.
async function whereIs(all, where) {
  if (POSTCODE.test(where)) return postcode(where);
  const name = plain(where).replace(/^the /, '');
  const named = (one) => wordsOf(one).names.includes(` ${name} `);
  const council = all.places.filter((place) => place.council && plain(place.council) === name);
  const itself = all.places.find(named) || (!council.length && all.things.find((thing) => thing.at && named(thing)));
  const one = itself || (!council.length && best(all, where)); // near Bath is near Bath Abbey, which can be found too
  if (one) return { name: one.name, at: placed(one), itself };
  if (!council.length) return null;
  const middle = (i) => council.map(({ at }) => at[i]).sort((a, b) => a - b)[council.length >> 1];
  return { name: council[0].council, at: [middle(0), middle(1)] };
}

const best = (all, where) => {
  const [found] = look(all.places, where);
  return found?.rank < IN_FACTS ? found.one : null;
};

async function postcode(asked) {
  const tidy = asked.replace(/ /g, '').toUpperCase();
  try {
    const answer = await fetch(`${POSTCODES}/${tidy}.json`, {
      signal: AbortSignal.timeout(3000),
      cf: { cacheTtlByStatus: { '200-299': 86400 } },
    });
    if (!answer.ok) return null;
    const { postcode: name, latitude, longitude } = await answer.json();
    return Number.isFinite(latitude) && Number.isFinite(longitude) ? { name, at: [longitude, latitude] } : null;
  } catch {
    return null; // the words are searched for instead
  }
}

const NEARBY = 5; // how many places a place's own page names, and how many miles away they can be
// The places closest to one, as { one, miles }. Those that we only know roughly are left out, because the distance would be wrong.
// `near` has the answer already if this comes from the place's own file.
export function nearest({ places, byId, near }, place) {
  if (near) return near.of === place.id ? near.places : [];
  const known = (one) => one.location_accuracy !== 'approximate';
  if (!known(place)) return [];
  return places
    .filter((one) => one !== place && known(one) && !standsIn(byId, one, place) && !standsIn(byId, place, one))
    .map((one) => ({ one, miles: distance(place.at, one.at) }))
    .filter(({ miles }) => miles <= NEARBY)
    .sort((a, b) => a.miles - b.miles)
    .slice(0, NEARBY)
    .map(({ one, miles }) => ({ one, miles: Math.round(miles * 10000) / 10000 }));
}

// Whether a place is part of another, or of something that is, as the Old Light is part of Lundy.
function standsIn(byId, one, whole) {
  for (let above = byId.get(one.part_of); above; above = byId.get(above.part_of)) if (above === whole) return true;
  return false;
}

// The places that are part of one and aren't drawn on its map, which lists those that are.
export const partsOf = ({ places }, place) => places.filter((one) => one.part_of === place.id && one.model_in?.place !== place.id);

const RADIUS = 3958.8; // of the Earth, in miles
function distance([west, south], [east, north]) {
  const turn = Math.PI / 180;
  const half = (degrees) => Math.sin((degrees * turn) / 2) ** 2;
  const part = half(north - south) + Math.cos(south * turn) * Math.cos(north * turn) * half(east - west);
  return 2 * RADIUS * Math.asin(Math.sqrt(part));
}
