// The tools that an assistant can use. Each has the words and schemas that it is shown, and what it does. They find things with the same code as
// the site's own pages, and none of them changes anything.
import { licence } from '../../public/js/credits.js';
import { tagId } from '../../public/js/tags.js';
import { hasModel, modelAddress } from '../building.js';
import { GUIDE, prompt } from '../contribute.js';
import { REPOSITORY as GIT, SITE, photoOf } from '../layout.js';
import { belongs, groupsOf, hasOwn, inNation, lookedAfterBy, near, otherNames, pathOf, plain, tagged } from '../list.js';
import { DATA, current, placeFacts, read, survey } from '../published.js';
import { find, nearest, partsOf, splitNear } from '../search.js';
import { LAST_READ } from '../sources.js';
import { Problem } from './rpc.js';
import {
  ID,
  MODEL,
  NUMBER,
  PLACE,
  SHORT,
  THING,
  beingMade,
  faultsOf,
  filled,
  firstIssues,
  insideOf,
  list,
  mile,
  model,
  number,
  numbers,
  object,
  orNull,
  pageOf,
  place as placeShape,
  short,
  text,
  thing as thingShape,
  whole,
  yes,
} from './shapes.js';
import { BUILDING_PAGE, MAP_PAGE } from './views.js';

const USUAL = 20, // entries in a list
  MOST = 50,
  NEAR_USUAL = 20, // miles
  NEAR_MOST = 50;
const RULES = `${GIT}/blob/main/docs/places.md`; // which places belong in the list
const TIMES = "Opening times and prices aren't held here. The official website has them.";

// ---------- what tools are asked for
const WHERE = {
  near: text('Only what is near here, the nearest first. Best is a latitude and longitude, such as "54.6,-3.13", and a UK postcode or the id of a place works too. Few towns are known by name, so look up or estimate where a town is', { maxLength: 200 }),
  within_miles: number(`How far from \`near\`, in a straight line. ${NEAR_USUAL} if not given`, { minimum: 0.1, maximum: NEAR_MOST }),
};
const PAGING = {
  limit: whole(`How many to give`, { minimum: 1, maximum: MOST, default: USUAL }),
  cursor: text('The `next_cursor` of the last answer, for the ones after those', { maxLength: 200 }),
};
const FILTERS = {
  query: text('Words from a name, a description, a council area or an official list number. All of them have to match, so use few. Use `tags` for kinds of place', { maxLength: 200 }),
  tags: { ...list(text('', { maxLength: 60 }), 'Kinds of place, such as castle, ruin, abbey or priory, garden, playground or roman site. A place needs all of them. list_filters has every one'), maxItems: 10 },
  nation: text('England, Scotland, Wales, Northern Ireland, Isle of Man, Jersey or Guernsey', { maxLength: 60 }),
  county: text('A county or council area, such as Nottinghamshire', { maxLength: 80 }),
  organisation: text('Who looks after it, such as national-trust, english-heritage or cadw', { maxLength: 100 }),
  has_model: yes('true for places drawn in 3D, and false for those that nobody has drawn'),
  ...WHERE,
};
const ONE = { place: text('The id of a place, such as clumber-park, from another tool or the address of its page', { minLength: 1, maxLength: 300 }) };
const IN_IT = text('The id of something inside the place, such as chapel, from get_place or search_inside', { maxLength: 300 });
const input = (properties, required = []) => ({ type: 'object', properties, required, additionalProperties: false });

// ---------- what they all answer
const TERMS = {
  attribution: text('The credit to show wherever this is used'),
  licence: text('Of the data. Photographs have licences of their own'),
  licence_url: text(),
};
const PAGED = {
  total: whole('How many there are in all'),
  next_cursor: orNull(text('Send this back as `cursor` for the next ones. null if there are no more')),
};
const FOUND = {
  near: orNull(object({ name: text(), latitude: number(), longitude: number() }, [], 'Where distances are from. Check that it is the place that was meant')),
  corrected: orNull(text('What was searched for instead, if a word seemed to be misspelt')),
  advice: text('What to try, if nothing was found'),
};
const output = (properties, optional) => object({ ...properties, ...TERMS }, optional);

// ---------- helpers
const termsOf = ({ licence, licence_url, attribution }) => ({ attribution, licence, licence_url });
const or = (words) => (words.length < 2 ? words.join('') : `${words.slice(0, -1).join(', ')} or ${words.at(-1)}`);

// The place that somebody means by an id, an address or its exact name.
async function thePlace({ all, env }, asked) {
  const id = asked.replace(/^https?:\/\/[^/]+/, '').replace(/^\/?place\//, '').replace(/[/?#].*$|\.json$/g, '').toLowerCase();
  if (all.byId.has(id)) return all.byId.get(id);
  const now = (await read(env, 'renamed.json'))?.[id];
  if (all.byId.has(now)) return all.byId.get(now);
  const called = all.places.filter((one) => [one.name, ...otherNames(one).map(([, name]) => name)].some((name) => plain(name) === plain(asked)));
  if (called.length === 1) return called[0];
  const close = called.length ? called.slice(0, 5) : near({ ...all, nations: [], counties: [], organisations: [], tags: [] }, asked, 5);
  const said = called.length ? `There are ${called.length} places called ${asked}.` : `No place has the id or name "${asked}".`;
  throw new Problem(`${said} ${close.length ? `Did you mean ${or(close.map((one) => `${one.id} (${one.name}, ${one.council || one.country})`))}?` : 'Find it with search_places.'}`);
}

// One thing that is drawn: what the list says of it, and its own file. Something like Tower Bridge is a place in the list as well, so it
// can be asked for by that alone.
async function theThing(ctx, { place: asked, thing }) {
  const whose = await thePlace(ctx, asked);
  const home = whose.model_in && (!thing || thing === whose.model_in.thing || thing === whose.id) ? ctx.all.byId.get(whose.model_in.place) : whose;
  const wanted = home === whose ? thing : whose.model_in.thing;
  const inside = home ? insideOf(ctx.all, home.id) : [];
  if (!inside.length) throw new Problem(`Nothing inside ${whose.name} has been drawn yet, so get_place has all that we know about it.`);
  const tidy = (wanted || '').replace(/^.*\/place\/[^/]+\//, '').replace(/\.json$/, '');
  const found = inside.find(({ id }) => id === tidy) || inside.find(({ id, name }) => plain(name) === plain(tidy) || id === `walk/${tidy}` || id === `former-${tidy}`);
  if (!found) {
    const some = inside.slice(0, 40).map(({ id }) => id).join(', ');
    throw new Problem(`${tidy ? `There is no "${tidy}" in ${home.name}.` : 'Say which `thing` is meant.'} It has ${some}${inside.length > 40 ? ', and more that search_inside finds' : ''}.`);
  }
  const latest = await current(ctx.env, home.id);
  const walk = found.id.startsWith('walk/');
  const file = latest && (await read(ctx.env, walk ? `${latest.landscape}/${found.id}.json` : `${latest.model}/thing/${found.id}.json`));
  if (!file) throw new Problem(`The file about ${found.name} can't be read now. Try again in a minute.`);
  return { home, found, file, latest };
}

// The filters as a test of a place. What isn't one of ours is a mistake to put right, and not a search that finds nothing.
function wanted(all, { tags = [], nation, county, organisation, has_model }) {
  const tests = [];
  const group = (kind, asked, words) => {
    const id = tagId(asked);
    const one = groupsOf(all, kind).find((g) => g.id === id || g.key === asked.toLowerCase() || plain(g.name) === plain(asked));
    if (one) return one;
    const close = near({ places: [], nations: [], counties: [], organisations: [], tags: [], ...{ [`${kind === 'county' ? 'countie' : kind}s`]: groupsOf(all, kind) } }, asked, 4);
    const kinds = { nation: 'nations', county: 'counties', organisation: 'organisations', tag: 'tags' };
    throw new Problem(`There is no ${words} "${asked}". ${close.length ? `Did you mean ${or(close.map((g) => g.name))}? ` : ''}list_filters with kind ${kinds[kind]} has them all.`);
  };
  for (const tag of tags) tests.push(tagged(group('tag', tag, 'tag').id));
  if (nation) tests.push(inNation(group('nation', nation, 'nation').id));
  if (county) {
    const { name } = group('county', county, 'county or council area');
    tests.push((one) => one.council === name);
  }
  if (organisation) tests.push(lookedAfterBy(group('organisation', organisation, 'organisation').id));
  if (has_model !== undefined) tests.push((one) => one.modelled === has_model);
  return (one) => tests.every((test) => test(one));
}

// A part of a list. A cursor says how far the last one got, and what it was a list of.
function part(all, { limit, cursor, ...asked }) {
  let sum = 0;
  for (const letter of JSON.stringify(Object.entries(asked).sort())) sum = (sum * 31 + letter.charCodeAt(0)) >>> 0;
  const mark = sum.toString(36);
  const [from, its] = cursor ? cursor.split('-') : ['0', mark];
  if (!/^\d+$/.test(from) || its !== mark) throw new Problem('That cursor is from another search. Send the same arguments as before with it, or leave it out.');
  const end = +from + limit;
  return { some: all.slice(+from, end), total: all.length, next_cursor: all.length > end ? `${end}-${mark}` : null };
}

const place3 = ({ name, at: [longitude, latitude] }) => ({ name, latitude, longitude });

async function found(ctx, kind, args, keep) {
  const { query, near: where } = args.near || !args.query ? args : splitNear(args.query);
  const answer = await find(ctx.all, { kind, query, keep, near: where, within: args.within_miles || NEAR_USUAL });
  if (answer.unknown) throw new Problem(`We don't know where "${answer.unknown}" is, because few towns are in our list. Send its latitude and longitude as \`near\`, such as "54.6,-3.13", or a postcode.`);
  return { ...answer, near: answer.near && place3(answer.near) };
}

// What to try when a search finds no place.
function advice({ tags }, { query, tags: asked, near: where }) {
  const words = plain(query || '').split(' ').filter((word) => word.length > 3);
  const fits = tags.filter(({ name }) => words.some((word) => plain(name).split(' ').some((one) => one.slice(0, 4) === word.slice(0, 4))));
  const tried = [
    fits.length && `Use tags instead of words, such as ${or(fits.slice(0, 5).map((tag) => tag.name))}.`,
    asked?.length > 1 && 'Ask for fewer tags, because a place needs all of them.',
    where && 'Look further away with within_miles.',
  ].filter(Boolean);
  return `${tried.join(' ') || 'Try fewer words, or part of a name.'} Not every place is listed. One that belongs by the rules at ${RULES} can be suggested with prepare_report.`;
}

async function searchPlaces(ctx, args) {
  const answer = await found(ctx, 'places', args, wanted(ctx.all, args));
  const { some, ...paging } = part(answer.found, args);
  return {
    places: some.map(({ one, miles }) => placeShape(one, miles)),
    ...paging,
    near: answer.near,
    corrected: answer.corrected,
    ...(!answer.found.length && { advice: advice(ctx.all, args) }),
    ...termsOf(ctx.all.terms),
  };
}
const PLACES = output({ places: list(PLACE), ...PAGED, ...FOUND }, ['advice']);

// ---------- photographs
const PHOTO = object(
  {
    id: text(),
    title: text(),
    creator: text('Who took it, to be credited'),
    licence: text('Its own licence'),
    licence_url: text(),
    year: whole('When it was taken'),
    url: text('The page that it is from'),
    image_url: text('The picture itself'),
  },
  ['year', 'image_url', 'licence_url'],
);
const withLicence = (id) => {
  const [it] = licence(id, (url, name) => ({ licence: name, licence_url: url }));
  return typeof it === 'string' ? { licence: it } : it;
};
const photoShape = ({ id, title, creator, license, year, url, image_url }) => filled({ id, title, creator, ...withLicence(license), year, url, image_url });
// A model that somebody else scanned keeps the licence that they gave it.
const scanned = ({ model_url, sources = [] }) =>
  model_url?.endsWith('/scans.glb') && { model_credit: sources.filter(({ license }) => /^CC-/.test(license)).map(({ credit }) => credit).join('; ') };
const MODEL_CREDIT = text('Who scanned it, and the licence of the model, which is not the same as that of the data');
const base64 = (buffer) => {
  let letters = '';
  const bytes = new Uint8Array(buffer);
  for (let i = 0; i < bytes.length; i += 8192) letters += String.fromCharCode(...bytes.subarray(i, i + 8192));
  return btoa(letters);
};

// ---------- the tools, in the order that they are listed
export const TOOLS = [
  {
    name: 'search_places',
    title: 'Search heritage places',
    description:
      'Finds castles, historic houses, gardens, churches, prehistoric sites, lighthouses and stretches of coast across the UK, the Isle of Man and the Channel Islands. Filters can be mixed in any way, and a place has to fit all of them. For kinds of place, `tags` are better than words: a ruined abbey has the tags "ruin" and "abbey or priory". For places near somewhere, send `near` as a latitude and longitude. Results are in order of distance if there is a `near`, and otherwise the best match first.',
    input: input({ ...FILTERS, ...PAGING }),
    output: PLACES,
    run: searchPlaces,
  },
  {
    name: 'get_place',
    title: 'Get one place',
    description:
      'Everything that we know about one place: what it is, who looks after it, its official website and list numbers, what is drawn inside it, and the places close by. It has no opening times or prices, so give the official website for those.',
    input: input(ONE, ['place']),
    output: output(
      {
        place: PLACE,
        other_names: list(object({ name: text(), language: text('A language code, such as cy for Welsh') })),
        official_websites: list(text()),
        wikipedia_url: text(),
        official_lists: list(NUMBER),
        position_is_approximate: yes(),
        part_of: SHORT,
        area_square_metres: object({ site: number('Inside the official boundary'), building: number('The main building'), model: number('All that the 3D model covers') }, ['site', 'building', 'model']),
        model: MODEL,
        inside: list(object({ id: THING.properties.id, name: text(), kind: THING.properties.kind, former: THING.properties.former }, ['kind', 'former']), 'What is drawn there. get_thing has more about each'),
        parts: list(SHORT, 'Places in the list that are part of it and not drawn in its model'),
        nearby: list(SHORT, 'The places closest to it, within 5 miles, without those that are part of it'),
        photographs: whole('How many get_photos has'),
        not_held: text(),
      },
      ['other_names', 'official_websites', 'wikipedia_url', 'official_lists', 'position_is_approximate', 'part_of', 'area_square_metres', 'inside', 'parts', 'nearby'],
    ),
    async run(ctx, { place: asked }) {
      const { all, env } = ctx;
      const one = await thePlace(ctx, asked);
      const latest = hasOwn(one) && (await current(env, one.id));
      const credits = latest && (await read(env, `${latest.model}/credits.json`));
      const whole = all.byId.get(one.part_of);
      const [language, title] = one.wikipedia?.match(/^([a-z-]+):(.+)$/)?.slice(1) || [];
      return {
        place: placeShape(one),
        ...filled({
          other_names: otherNames(one).map(([language, name]) => ({ name, language })),
          official_websites: one.websites,
          wikipedia_url: title && `https://${language}.wikipedia.org/wiki/${encodeURIComponent(title.replaceAll(' ', '_'))}`,
          official_lists: numbers(one),
          position_is_approximate: one.location_accuracy === 'approximate' || null,
          part_of: whole && short(whole),
          area_square_metres: one.area,
          inside: hasOwn(one) ? insideOf(all, one.id).map(({ id, name, kind, former }) => filled({ id, name, kind, former })) : null,
          parts: partsOf(all, one).map((part) => short(part)),
          nearby: nearest({ places: all.places, byId: all.byId }, one).map(({ one, miles }) => short(one, miles)),
        }),
        model: model(all, one),
        photographs: (credits || one).photos.length,
        not_held: TIMES,
        ...termsOf(credits || all.terms),
      };
    },
  },
  {
    name: 'search_inside',
    title: 'Search inside places',
    description:
      'Finds buildings, gardens, monuments, walks and viewpoints inside places that are drawn in 3D, in one place or in all of them. Use it for an architect, a kind of building, or what has been demolished (`former`: true). Places with no 3D model have nothing inside to find yet.',
    input: input({
      query: text('Words from a name, a description or an architect. All of them have to match', { maxLength: 200 }),
      place: text('Only inside the place with this id', { maxLength: 300 }),
      kind: text('Such as church, bridge, house, memorial, walk or viewpoint. list_filters has every one', { maxLength: 60 }),
      former: yes('true for only what is no longer there, and false to leave that out'),
      ...WHERE,
      ...PAGING,
    }),
    output: output({ things: list(THING), ...PAGED, ...FOUND }, ['advice']),
    async run(ctx, args) {
      const { all } = ctx;
      const whose = args.place && (await thePlace(ctx, args.place));
      const home = whose && (whose.model_in?.place || whose.id);
      if (whose && !whose.modelled) throw new Problem(`Nothing inside ${whose.name} has been drawn yet, so get_place has all that we know about it.`);
      const kind = args.kind && plain(args.kind);
      const keep = (one) => (!kind || [kind, kind.replace(/s$/, '')].includes(plain(one.kind || ''))) && (args.former === undefined || !!one.former === args.former);
      // With a place, those in the list that are drawn in its model count as inside it
      const things = home ? insideOf(all, home) : all.things;
      const answer = await found({ ...ctx, all: { ...all, things } }, 'things', args, keep);
      const { some, ...paging } = part(answer.found, args);
      const drawn = all.places.filter(hasOwn).length;
      return {
        things: some.map(({ one, miles }) => thingShape(one, miles)),
        ...paging,
        near: answer.near,
        corrected: answer.corrected,
        ...(!answer.found.length && { advice: `Try fewer words, or another kind. This only looks inside the ${drawn} places with a 3D model of their own, and search_places has every place.` }),
        ...termsOf(all.terms),
      };
    },
  },
  {
    name: 'get_thing',
    title: 'Get one building, garden or walk',
    description:
      'All that we know about one building, garden, walk or viewpoint that is drawn in 3D: its dates, architect, story, and how we know each thing. `evidence` says if something was measured, recorded, worked out from photographs, typical of its kind or a guess. Never state what is in `guessed` as a fact. If there is a `former`, it is gone, and `today` says what a visitor finds there.',
    input: input({ ...ONE, thing: IN_IT }, ['place']),
    output: output(
      {
        thing: THING,
        today: text('What is there now, if it is gone'),
        guessed: list(text(), 'What not to rely on'),
        evidence: { type: 'object', description: 'How each thing about it is known: measured, recorded, photographs, typical or guess, with the sources' },
        facts: { type: 'object', description: 'Everything else, by its name in the data. Lengths and heights are in metres, and a walk\'s distance is in kilometres. What we don\'t explain is an OpenStreetMap tag' },
        sources: list(object({ name: text(), title: text(), url: text(), credit: text(), licence: text() }, ['url', 'credit', 'licence'])),
        photographs: whole('How many get_photos has'),
        has_model: yes('If show_in_3d can show it'),
        json_url: text('Its whole file, with its outline'),
      },
      ['today', 'guessed', 'evidence'],
    ),
    async run(ctx, args) {
      const { found: one, file } = await theThing(ctx, args);
      const { name: _, description, today, guessed, evidence, sources: __, photos: ___, model: ____, ...facts } = file.properties;
      return {
        thing: { ...thingShape(one), ...(description && { description }) },
        ...filled({ today, guessed, evidence }),
        facts,
        sources: (file.sources || []).map(({ name, title, path, credit, license }) => filled({ name, title, url: path, credit, licence: license && withLicence(license).licence })),
        photographs: (file.photos || []).length,
        has_model: hasModel(file),
        json_url: file.json_url,
        ...termsOf(file),
      };
    },
  },
  {
    name: 'get_photos',
    title: 'Get photographs',
    description:
      'Photographs of a place, or of one thing inside it, and videos if there are any. Each has its photographer, licence and link, which have to be given wherever it is shown. A few small ones come as pictures that you can look at yourself.',
    input: input({ ...ONE, thing: IN_IT, pictures: whole('How many to send as pictures to look at', { minimum: 0, maximum: 4, default: 2 }), limit: { ...PAGING.limit, default: 10 }, cursor: PAGING.cursor }, ['place']),
    output: object(
      {
        of: text(),
        photos: list(PHOTO),
        videos: list(object({ title: text(), creator: text(), licence: text(), licence_url: text(), url: text('The page that it is from'), video_url: text(), seconds: number() }, ['licence_url', 'video_url', 'seconds'])),
        pictures_sent: list(text(), 'The ids of the ones that came as pictures, in order'),
        ...PAGED,
        licence: text(),
      },
      ['videos'],
    ),
    async run(ctx, { pictures, ...args }) {
      const { env } = ctx;
      const inside = args.thing && (await theThing(ctx, args));
      const one = inside ? inside.home : await thePlace(ctx, args.place);
      const latest = inside?.latest || (hasOwn(one) && (await current(env, one.id)));
      const facts = !latest && (await placeFacts(env, one.id));
      const photos = inside ? inside.file.photos || [] : latest ? (await read(env, `${latest.model}/credits.json`))?.photos || [] : facts?.photos || [];
      const kept = new Set(one.photos.map(({ id }) => id)); // the ones that have an address of their own
      const { some, ...paging } = part(photos, args);
      const small = pictures && some.length && latest ? (await read(env, `${latest.photo}/thumbs.json`)) || {} : {};
      const sent = [];
      for (const { id } of some) {
        if (sent.length === pictures) break;
        const [, type, data] = small[id]?.match(/^data:(image\/\w+);base64,(.+)$/) || [];
        const object = !data && kept.has(id) && (await env.BUILDS.get(photoOf(one.id, id).slice(1)));
        if (data) sent.push({ id, type, data });
        else if (object?.arrayBuffer) sent.push({ id, type: 'image/webp', data: base64(await object.arrayBuffer()) });
      }
      const videos = inside ? [] : (facts || (await placeFacts(env, one.id)))?.videos || [];
      return {
        of: inside ? `${inside.found.name}, ${one.name}` : one.name,
        photos: some.map((photo) => photoShape({ image_url: kept.has(photo.id) ? `${SITE}${photoOf(one.id, photo.id)}` : undefined, ...photo })),
        ...(videos.length && { videos: videos.map(({ title, creator, license, url, video_url, seconds }) => filled({ title, creator, ...withLicence(license), url, video_url, seconds })) }),
        pictures_sent: sent.map(({ id }) => id),
        ...paging,
        licence: 'Each photograph and video has its own licence. Credit its creator, and link to its url.',
        [PICTURES]: sent.map(({ type, data }) => ({ type: 'image', data, mimeType: type })),
      };
    },
  },
  {
    name: 'list_filters',
    title: 'List tags, organisations and areas',
    description: 'What search_places and search_inside can be filtered by, and how many places or things have each.',
    input: input({ kind: text('Which to list', { enum: ['tags', 'organisations', 'nations', 'counties', 'kinds_of_thing'] }), query: text('Only those with this in their name', { maxLength: 100 }) }, ['kind']),
    output: output({ kind: text(), filters: list(object({ name: text(), id: text(), count: whole('Places, or things for kinds_of_thing'), url: text() }, ['url'])), total: whole() }),
    async run({ all }, { kind, query }) {
      const kinds = new Map();
      for (const { kind } of all.things) if (kind) kinds.set(kind, (kinds.get(kind) || 0) + 1);
      const one = { tags: 'tag', organisations: 'organisation', nations: 'nation', counties: 'county' }[kind];
      const every = one
        ? groupsOf(all, one).map((g) => ({ name: g.name, id: g.key || g.id, count: g.places, url: SITE + pathOf(one, g) }))
        : [...kinds].map(([name, count]) => ({ name, id: name, count })).sort((a, b) => b.count - a.count);
      const filters = every.filter(({ name }) => plain(name).includes(plain(query || '')));
      return { kind, filters, total: filters.length, ...termsOf(all.terms) };
    },
  },
  {
    name: 'get_downloads',
    title: 'Get download links',
    description:
      "Links to a place's files, with their sizes, formats and the credit to give: 3D models (glTF), outlines and plants (GeoJSON) and our copy of the open laser survey. With a `thing`, its own small 3D model. The files can be very big, so give people the links and don't read them yourself.",
    input: input({ ...ONE, thing: IN_IT }, ['place']),
    output: output(
      {
        of: text(),
        model: MODEL,
        thing_model: object({ url: text('A .glb file with only this in it'), node: text('What it is called in the whole model'), whole_model_url: text(), model_credit: MODEL_CREDIT }, ['model_credit'], 'The 3D model of the thing'),
        files: list(object({ name: text(), title: text(), url: text(), format: text(), megabytes: number('To download, where it is known'), credit: text('If it is not the same as the rest'), licence: text('If it is not the same as the rest') }, ['megabytes', 'credit', 'licence'])),
        advice: text(),
      },
      ['thing_model', 'advice'],
    ),
    async run(ctx, args) {
      const { all, env } = ctx;
      const inside = args.thing && (await theThing(ctx, args));
      const one = inside ? inside.home : await thePlace(ctx, args.place);
      const latest = inside?.latest || (hasOwn(one) && (await current(env, one.id)));
      const about = await placeFacts(env, one.id, latest || undefined);
      const FORMATS = { glb: 'glTF 2.0 binary', geojson: 'GeoJSON', json: 'JSON', tif: 'GeoTIFF', laz: 'LAZ point cloud' };
      const format = (name) => FORMATS[name.split('.').pop()] || 'Other';
      const size = (bytes) => bytes && { megabytes: Math.max(0.1, Math.round(bytes / 1e5) / 10) };
      const named = Object.entries(about?.files || {});
      const heads = await Promise.all(named.map(([name]) => latest && DATA[name] && env.BUILDS.head?.(`${latest[DATA[name]]}/${name}`)));
      const laser = about?.laser_survey;
      const scans = { licence: 'Each scan has its own licence', credit: 'In the `copyright` of each node in the file' };
      return {
        of: inside ? `${inside.found.name}, ${one.name}` : one.name,
        model: model(all, one),
        ...(inside && hasModel(inside.file) && { thing_model: { url: modelAddress(one.id, inside.found.id), node: inside.file.properties.model, whole_model_url: inside.file.model_url, ...scanned(inside.file) } }),
        files: [
          { name: `${one.id}.json`, title: 'The facts about the place', url: `${pageOf(one.id)}.json`, format: 'JSON' },
          ...named.map(([name, { title, url }], i) => ({ name, title, url, format: format(name), ...size(heads[i]?.size), ...(name === 'scans.glb' && scans) })),
          ...Object.entries(laser?.files || {}).map(([name, { title, url, bytes }]) => ({ name, title, url, format: format(name), ...size(bytes), credit: laser.credit, licence: withLicence(laser.license).licence })),
        ],
        ...(one.model_in && { advice: `It is drawn in the model of ${one.model_in.place}. Ask for the files of that place, or send ${one.model_in.thing} as \`thing\` for its own.` }),
        ...termsOf(about || all.terms),
      };
    },
  },
  {
    name: 'get_history',
    title: 'Get the history of a model',
    description: "What has changed in a place's 3D model, and when, the latest first. It isn't the history of the place itself, which get_place and get_thing have.",
    input: input({ ...ONE, ...PAGING }, ['place']),
    output: output({ of: text(), changes: list(object({ date: text(), title: text(), by: text('Their name on GitHub'), url: text() }, ['by', 'url'])), ...PAGED }),
    async run(ctx, args) {
      const { all, env } = ctx;
      const asked = await thePlace(ctx, args.place);
      const one = asked.model_in ? all.byId.get(asked.model_in.place) || asked : asked;
      const latest = hasOwn(one) && (await current(env, one.id));
      const history = latest?.history && (await read(env, `${latest.history}/history.json`));
      if (!history) throw new Problem(`${asked.name} has no 3D model yet, so nothing in one has changed.`);
      const { some, ...paging } = part(history.entries, args);
      return { of: one.name, changes: some.map(({ date, title, by, url }) => filled({ date, title, by, url })), ...paging, ...termsOf(history) };
    },
  },
  {
    name: 'show_map',
    title: 'Show places on a map',
    description:
      'Shows places on a map in the chat, where the program can, and lists them in words too. Use it when somebody wants to see where places are. Send the ids of `places` that you have already found, or the same filters as search_places.',
    input: input({ places: { ...list(text('', { maxLength: 300 }), 'The ids of the places to show. The filters are ignored if this is given'), maxItems: MOST }, ...FILTERS, limit: { ...PAGING.limit, default: MOST } }),
    output: PLACES,
    view: MAP_PAGE,
    async run(ctx, { places, ...args }) {
      if (!places?.length) return searchPlaces(ctx, args);
      const some = [...new Set(await Promise.all(places.map((id) => thePlace(ctx, id))))];
      return { places: some.map((one) => placeShape(one)), total: some.length, next_cursor: null, near: null, corrected: null, ...termsOf(ctx.all.terms) };
    },
  },
  {
    name: 'show_in_3d',
    title: 'Show a building in 3D',
    description:
      'Shows one building or monument in 3D in the chat, where the program can, to turn round and look at. It works for what is drawn in 3D, such as chapel in clumber-park, or tower-bridge by itself, and for some buildings that are gone. Everywhere else it gives a link to the 3D map.',
    input: input({ ...ONE, thing: IN_IT }, ['place']),
    output: output(
      {
        thing: THING,
        model_url: text('Its 3D model, as a .glb file'),
        model_credit: MODEL_CREDIT,
        how: text('How it was drawn, in Markdown'),
        today: text('What is there now, if it is gone'),
        guessed: list(text(), 'What not to rely on'),
      },
      ['model_credit', 'how', 'today', 'guessed'],
    ),
    view: BUILDING_PAGE,
    async run(ctx, args) {
      const whose = await thePlace(ctx, args.place);
      if (!whose.modelled) throw new Problem(`Nobody has drawn ${whose.name} in 3D yet. search_places with has_model: true has those that are drawn.`);
      const { found: one, home, file } = await theThing(ctx, args);
      if (!hasModel(file)) throw new Problem(`${one.name} has no 3D model of its own, but ${file.url} opens the 3D map of ${home.name} at it.`);
      const { how, today, guessed } = file.properties;
      return { thing: thingShape(one), model_url: modelAddress(home.id, one.id), ...scanned(file), ...filled({ how, today, guessed }), ...termsOf(file) };
    },
  },
  {
    name: 'find_work',
    title: 'Find something to help with',
    description:
      'For people who want to help OpenHeritage: places that nobody has drawn in 3D but that have photographs to draw from, the nearest or the best photographed first, and links to what is known to be wrong with the models. Only use it if somebody asks how they could help, or what needs doing.',
    input: input({ tags: FILTERS.tags, nation: FILTERS.nation, county: FILTERS.county, organisation: FILTERS.organisation, ...WHERE, limit: { ...PAGING.limit, default: 10 }, cursor: PAGING.cursor }),
    output: output(
      {
        undrawn: list(object({ id: ID, name: text(), description: text(), miles: PLACE.properties.miles, photographs: whole(), laser_survey: yes('If we have a copy of an open laser survey of it, which makes drawing far more exact'), being_made_url: MODEL.properties.being_made_url, url: text() }, ['description', 'miles']), 'Places that are not drawn in 3D'),
        ...PAGED,
        near: FOUND.near,
        drawn_nearby: list(object({ id: ID, name: text(), miles: PLACE.properties.miles, known_faults_url: text() }, ['miles']), 'Models near there that may have faults to mend'),
        links: object({ faults: text('Every list of known faults'), good_first_issues: text(), being_made: text('What somebody is making now') }),
        next: text(),
      },
      ['drawn_nearby'],
    ),
    async run(ctx, args) {
      const { all, env } = ctx;
      const keep = wanted(all, args);
      const [empty, done] = [await found(ctx, 'places', args, (one) => !one.modelled && one.photos.length && keep(one)), args.near && (await found(ctx, 'places', args, (one) => one.modelled && keep(one)))];
      if (!args.near) empty.found.sort((a, b) => b.one.photos.length - a.one.photos.length);
      const { some, ...paging } = part(empty.found, args);
      const surveys = await Promise.all(some.map(({ one }) => survey(env, one.id)));
      return {
        undrawn: some.map(({ one, miles }, i) => filled({ id: one.id, name: one.name, description: one.description, ...mile(miles), photographs: one.photos.length, laser_survey: !!surveys[i], being_made_url: beingMade(one.name), url: pageOf(one.id) })),
        ...paging,
        near: empty.near,
        ...(done && { drawn_nearby: done.found.slice(0, 5).map(({ one, miles }) => ({ id: one.id, name: one.name, ...mile(miles), known_faults_url: faultsOf(belongs.has(one) && one.model_in ? belongs.get(one).place.name : one.name) })) }),
        links: { faults: faultsOf(), good_first_issues: firstIssues, being_made: beingMade() },
        next: 'Choose one with the person, look at being_made_url in case somebody has begun, and then use how_to_contribute.',
        ...termsOf(all.terms),
      };
    },
  },
  {
    name: 'how_to_contribute',
    title: 'How to contribute',
    description:
      'What to do to draw a place in 3D or mend a model: a prompt for an AI agent that can run programs, such as Claude Code or Codex, and what the person needs. Only use it if somebody wants to help.',
    input: input({ place: { ...ONE.place, description: 'The id of the place that they want to work on, if they have chosen one' } }),
    output: object({ prompt: text('Give this to the agent as it is. If you are an agent that can run programs yourself, follow it'), guide_url: text('The guide that the agent follows'), page_url: text('The same for people'), needs: list(text()), before_you_begin: list(text()), without_an_agent: list(text()), being_made_url: text() }),
    async run(ctx, { place: asked }) {
      const one = asked && (await thePlace(ctx, asked));
      return {
        prompt: prompt(one),
        guide_url: GUIDE,
        page_url: `${SITE}/contribute${one ? `?place=${one.id}` : ''}`,
        needs: ['An AI agent that can run programs, such as Claude Code or Codex. A chat alone can\'t do this', 'A GitHub account', 'Some time. A very small place takes an agent an hour and a half or more, mostly waiting'],
        before_you_begin: [
          one?.modelled ? `Look at what is known to be wrong: ${model(ctx.all, one).known_faults_url}` : 'Look at being_made_url, so that two people don\'t draw the same place',
          'For a new place, say that you are making it, with prepare_report and the kind "making"',
        ],
        without_an_agent: ['Tell us about a mistake, with prepare_report', 'Put photographs on Wikimedia Commons. The plain backs of buildings are what we lack most', 'Correct OpenStreetMap, where our outlines and paths come from'],
        being_made_url: beingMade(one?.name),
      };
    },
  },
  {
    name: 'prepare_report',
    title: 'Prepare a report',
    description:
      'Makes a link to a form on GitHub that is already filled in: a mistake to fix, a place to add, or "I\'m making this place". It sends nothing. Give the person the link, and they read it, change it and send it themselves with their GitHub account, where anybody can see it. So leave out anything private.',
    input: input(
      {
        kind: text('"fix" for a mistake, "add" to suggest a place, or "making" to say that the person is drawing one', { enum: ['fix', 'add', 'making'] }),
        place: text('The id of the place, or its name if it isn\'t in the list', { minLength: 1, maxLength: 300 }),
        thing: text('For a fix, the id of the building or other thing that is wrong', { maxLength: 300 }),
        what: text('For a fix, what is wrong and what it should be. For "add", what makes the place worth adding. For "making", what will be drawn', { maxLength: 1500 }),
        evidence: text('How the person knows, or links to open photographs and surveys. Nothing from Google Maps or Street View, which can\'t be used', { maxLength: 1000 }),
      },
      ['kind', 'place', 'what'],
    ),
    output: object({ url: text('The filled-in form'), form: text(), sent: yes('Always false. The person sends it'), next: text() }),
    async run(ctx, { kind, place: asked, thing, what, evidence = '' }) {
      let one = null;
      try {
        one = await thePlace(ctx, asked);
      } catch (problem) {
        if (kind !== 'add') throw problem;
      }
      if (kind === 'making' && one?.modelled) throw new Problem(`${one.name} is drawn already. Use how_to_contribute to improve it, or the kind "fix" to report a mistake.`);
      const inside = kind === 'fix' && thing && (await theThing(ctx, { place: asked, thing }));
      const page = inside ? inside.file.url : one && pageOf(one.id);
      const fields = {
        fix: () => ({ template: 'fix.yml', title: `${inside ? `${inside.found.name}, ` : ''}${one.name}: `, place: one.name, building: inside?.found.name, link: page, wrong: what, evidence }),
        add: () => ({ template: 'place.yml', title: `${one?.name || asked}`, place: one?.name || asked, why: what, link: page, sources: evidence }),
        making: () => ({ template: 'making.yml', title: `Making ${one.name}`, place: page, plan: [what, evidence].filter(Boolean).join('\n\n') }),
      }[kind]();
      const url = `${GIT}/issues/new?${new URLSearchParams(Object.entries(fields).filter(([, value]) => value))}`;
      if (url.length > 7500) throw new Problem('That is too long for a link. Make `what` and `evidence` shorter.');
      return {
        url,
        form: { fix: 'Suggest a fix', add: 'Ask for a place', making: "I'm making a place" }[kind],
        sent: false,
        next: `Nothing has been sent. Give the person this link to read, change and send.${kind === 'add' && !one ? ` Places have to fit the rules at ${RULES}, and private homes don't.` : ''}`,
      };
    },
  },
  {
    name: 'get_dataset_status',
    title: 'What is here, and how current it is',
    description: 'How many places and 3D models there are, when they were last published, and what is not held.',
    input: input({}),
    output: output({
      places: whole(),
      places_in_3d: whole('With a 3D model, of their own or in that of another place'),
      things_in_places: whole('Buildings, gardens, walks and viewpoints'),
      published: orNull(text('When the list was last published')),
      sources_last_read: text(),
      not_held: list(text()),
      how_sure: text(),
    }),
    run: async ({ all }) => status(all),
  },
  // These two are for programs that only look for tools with exactly these names and answers, as ChatGPT's deep research does
  {
    name: 'search',
    title: 'Search OpenHeritage',
    description: 'Finds places and things inside them by words, and gives ids for fetch. "castles near York" and postcodes work too. search_places and search_inside can do more.',
    input: input({ query: text('What to look for', { minLength: 1, maxLength: 200 }) }, ['query']),
    output: object({ results: list(object({ id: text(), title: text(), url: text() })) }),
    async run(ctx, { query }) {
      const [places, things] = await Promise.all(['places', 'things'].map((kind) => found(ctx, kind, { query })));
      const results = [
        ...places.found.map(({ rank, one, miles }) => ({ rank, miles, id: one.id, title: `${one.name}, ${one.council || one.country}`, url: pageOf(one.id) })),
        ...things.found.map(({ rank, one, miles }) => ({ rank, miles, id: `${one.place.id}/${one.id}`, title: `${one.name}, ${one.place.name}`, url: `${pageOf(one.place.id)}/${one.id}` })),
      ].sort((a, b) => (places.near ? a.miles - b.miles : a.rank - b.rank));
      return { results: results.slice(0, USUAL).map(({ id, title, url }) => ({ id, title, url })) };
    },
  },
  {
    name: 'fetch',
    title: 'Fetch one result',
    description: 'All that we know about one result of search, by its id.',
    input: input({ id: text('An id from search, such as clumber-park or clumber-park/chapel', { minLength: 1, maxLength: 300 }) }, ['id']),
    output: object({ id: text(), title: text(), text: text('What we know about it, as JSON'), url: text(), metadata: { type: 'object' } }),
    async run(ctx, { id }) {
      const path = id.replace(/^https?:\/\/[^/]+\/place\//, '');
      const [place, ...rest] = path.split('/');
      const thing = rest.join('/');
      const tool = TOOLS.find(({ name }) => name === (thing ? 'get_thing' : 'get_place'));
      const answer = await tool.run(ctx, { place, ...(thing && { thing }) });
      const it = answer.thing || answer.place;
      const { attribution, licence, licence_url } = answer;
      return { id: path, title: it.name, text: JSON.stringify(answer), url: it.url, metadata: { attribution, licence, licence_url } };
    },
  },
];
export const PICTURES = Symbol('pictures'); // what a tool sends to be looked at, beside its answer

export const status = (all) => ({
  places: all.places.length,
  places_in_3d: all.places.filter((one) => one.modelled).length,
  things_in_places: all.things.length,
  published: all.published ? new Date(all.published).toISOString() : null,
  sources_last_read: LAST_READ,
  not_held: NOT_HELD,
  how_sure: 'Facts about places come from the organisations, official lists, Wikidata and OpenStreetMap. Every building that is drawn says how each thing about it is known.',
  ...termsOf(all.terms),
});
export const NOT_HELD = [
  'Opening times and prices. Each place has the official website',
  'What buildings are like inside, apart from a few words in descriptions',
  'Routes and travel times. Distances are in a straight line',
  'Private homes, and most places that only a council looks after',
  '3D models of most places, because nobody has drawn them yet',
];
