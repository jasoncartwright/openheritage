// The same lists as pages.js, for programs. The page at /data describes them.
import { IN, PAGE, findGroup, pathOf } from './list.js';
import { FILES, SITE, photoOf, schema, stillOf, videoOf } from './layout.js';
import { named, search } from './search.js';

const addresses = (path) => ({ url: SITE + path, json_url: `${SITE}${path}.json` });

// A place with the same fields as in a place's own file. One without a model has nothing in it that has a page.
const plain = ({ at: [longitude, latitude], modelled, photos, videos, id, url, json_url, ...facts }) => ({
  id,
  ...facts,
  latitude,
  longitude,
  ...addresses(`/place/${id}`),
});
const short = (place) => ({ ...plain(place), has_model: place.modelled });

export const facts = ({ terms }, place) => ({
  $schema: schema('place'),
  ...plain(place),
  ...(place.photos.length && { photos: place.photos.map((p) => ({ ...p, image_url: `${SITE}${photoOf(place.id, p.id)}` })) }),
  ...(place.videos.length && {
    videos: place.videos.map(({ stills, ...v }) => {
      const at = (name) => FILES + videoOf(place.id, name); // not from the site itself, because a browser asks for a video in parts
      return {
        ...v,
        video_url: at(`${v.id}.webm`),
        cover_url: at(`${v.id}.webp`),
        still_urls: Array.from({ length: stills }, (_, i) => at(stillOf(v.id, i + 1))),
      };
    }),
  }),
  things: [],
  walks: [],
  files: {},
  ...terms,
});

const HEIGHTS = {
  'ground.tif': 'Heights of the bare ground',
  'surface.tif': 'Heights of the top of whatever stands on the ground, such as buildings and trees',
  'fine-ground.tif': 'Heights of the bare ground, closer together',
  'fine-surface.tif': 'Heights of the top of whatever stands on the ground, closer together',
};
// A place's own file with where to get our copy of its laser survey, if we have one: `survey` is the index.json beside that. It goes before the
// long list of things, so that somebody who only reads the beginning sees it.
export function withSurvey(facts, survey) {
  if (!survey) return facts;
  const at = `${FILES}/place/${survey.place}/laser/`;
  const { made, crs, box, license, credit } = survey;
  const files = Object.entries(survey.files).map(([name, { product, ...file }]) => [
    name,
    { title: HEIGHTS[name] || `The points that the laser measured in ${file.year}`, url: at + name, ...file, product },
  ]);
  const laser_survey = { json_url: `${at}index.json`, made, license, credit, crs, box, files: Object.fromEntries(files) };
  const { things, ...rest } = facts;
  const entries = Object.entries(rest);
  const before = Object.keys(facts).indexOf('things');
  return Object.fromEntries([...entries.slice(0, before), ['laser_survey', laser_survey], ['things', things], ...entries.slice(before)]);
}

const nationOf = ({ id, name }) => ({ id, name, ...addresses(`/nation/${id}`) });
const countiesOf = ({ counties }, nation) =>
  counties
    .filter((c) => c.nation.id === nation)
    .map((c) => ({ id: c.id, name: c.name, count: c.places, ...addresses(pathOf('county', c)) }));

export function group(all, kind, id) {
  const found = findGroup(all, kind, id);
  if (!found) return null;
  const { places, terms } = all;
  const { key, nation, ...it } = found;
  const inside = places.filter(IN[kind](id));
  return {
    $schema: schema(kind),
    ...it,
    count: inside.length,
    ...addresses(pathOf(kind, found)),
    ...(nation && { nation: nationOf(nation) }),
    ...terms,
    ...(kind === 'nation' && { counties: countiesOf(all, id) }),
    places: inside.map(short),
  };
}

export const everyTag = ({ tags, terms }) => ({
  $schema: schema('tags'),
  count: tags.length,
  ...addresses('/tags'),
  ...terms,
  tags: tags.map(({ id, name, places }) => ({ id, name, count: places, ...addresses(`/tag/${id}`) })),
});

const inside = ({ id, name, kind, former, description, at, place }) => ({
  id,
  name,
  ...(kind && { kind }),
  ...(former && { former }),
  ...(description && { description }),
  ...(at && { latitude: at[1], longitude: at[0] }),
  ...addresses(`/place/${place.id}/${id}`),
  place: { id: place.id, name: place.name, ...addresses(`/place/${place.id}`) },
});
const away = (miles) => miles != null && { miles: Math.round(miles * 10) / 10 };

// For the search boxes on our own pages, which ask at every key. Programs have /search.json, which says much more.
const SUGGESTED = 8;
export const suggestions = (all, url) =>
  named(all, (url.searchParams.get('q') || '').trim().slice(0, 200))
    .slice(0, SUGGESTED)
    .map(({ id, name, council, country, modelled }) => ({ id, name, where: council || country, has_model: modelled }));

export async function results(all, url) {
  const query = (url.searchParams.get('q') || '').trim().slice(0, 200),
    page = Math.max(1, parseInt(url.searchParams.get('page'), 10) || 1);
  const { places, things, groups, corrected, near } = await search(all, query);
  const part = (some) => some.slice((page - 1) * PAGE, page * PAGE);
  const next = Math.max(places.length, things.length) > page * PAGE ? `${SITE}/search.json?${new URLSearchParams({ q: query, page: page + 1 })}` : null;
  return {
    $schema: schema('search'),
    query,
    corrected,
    near: near && { name: near.name, latitude: near.at[1], longitude: near.at[0] },
    count: places.length,
    things_count: things.length,
    count_capped: false,
    page,
    next,
    error: null,
    results: part(places).map(({ one, miles }) => ({ ...short(one), ...away(miles) })),
    things: part(things).map(({ one, miles }) => ({ ...inside(one), ...away(miles) })),
    groups: groups.map(([kind, one]) => ({ kind, id: one.id, name: one.name, count: one.places, ...addresses(pathOf(kind, one)) })),
    ...all.terms,
  };
}
