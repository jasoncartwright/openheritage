// The small file that has all that a place's own pages say from the lists, so that nobody waits for the whole of those. place-files.mjs
// makes one for each place whenever the lists are published, with `placeFile`, and the Worker turns it back with `asLists`. The result has
// the same shape as what `lists` gives, but with only this place and those that its pages name. The same code then makes the page from
// either, and tests/test_place_files.py sees that they come out the same.
import { belongings, byName, drawnElsewhere, lists } from './list.js';
import { nearest, partsOf } from './search.js';

// Add one to this when a page needs something that the files don't have yet. The Worker leaves files with another number alone and uses the
// lists, until all of them have been made again.
export const FORMAT = 2;
const addressOf = (slug) => `place/${slug}/page.json`;

export function placeFile(all, place) {
  const near = nearest(all, place);
  const bigger = ({ model_in, part_of }) => [all.byId.get(model_in?.place), all.byId.get(part_of)];
  const inside = [...all.elsewhere.values()].filter((one) => one.model_in.place === place.id);
  const others = new Set([bigger(place), inside, partsOf(all, place), near.flatMap(({ one }) => [one, ...bigger(one)])].flat());
  const pictures = Object.entries(all.shared).filter(([page]) => page.split('/')[0] === place.id);
  return {
    format: FORMAT,
    ...all.terms,
    place,
    organisations: all.organisations
      .filter(({ id }) => place.organisations.includes(id))
      .map(({ id, name, website }) => ({ id, name, website })),
    nearby: near.map(({ one, miles }) => ({ id: one.id, miles })),
    others: [...others].filter((one) => one && one !== place).map(brief), // the bigger place, those in its model or part of it, and those nearby
    share: Object.fromEntries(pictures),
  };
}

// Another place, without what is only on its own page.
const brief = ({ websites, wikipedia, area, videos, url, json_url, photos, ...rest }) => ({ ...rest, photos: photos.slice(0, 1) });

// The first file is of the place that the page is about. A place that is drawn in another's model needs that one's file too.
function asLists(files) {
  const [{ licence, licence_url, attribution, place, nearby }] = files;
  const found = new Map(files.flatMap(({ others }) => others).map((one) => [one.id, { ...one, videos: [] }]));
  for (const file of files) found.set(file.place.id, file.place); // all that is known, in place of the brief one
  const places = [...found.values()].sort((a, b) => byName(a.name, b.name));
  const byId = new Map(places.map((one) => [one.id, one]));
  belongings(places, byId);
  return {
    places,
    byId,
    elsewhere: drawnElsewhere(places),
    organisations: files.flatMap(({ organisations }) => organisations),
    shared: Object.assign({}, ...files.map(({ share }) => share)),
    near: { of: place.id, places: nearby.map(({ id, miles }) => ({ one: byId.get(id), miles })) },
    terms: { licence, licence_url, attribution },
  };
}

// What the pages of a place need from the lists: from the files of the places given, or from all of the lists if one of those isn't there.
export async function listsOf(env, ...slugs) {
  const objects = await Promise.all(slugs.map((slug) => env.BUILDS.get(addressOf(slug))));
  const files = await Promise.all(objects.map((object) => object?.json()));
  return files.every((file) => file?.format === FORMAT) ? asLists(files) : lists(env);
}
