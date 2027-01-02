// /openapi.json: every address that has data, for programs that read OpenAPI (https://spec.openapis.org/oas/v3.1.1).
// What each answer holds isn't written here. It is in the published schemas, which are copied in so that one file has everything.
// tests/test_openapi.py asks for every address, and fails if one is missing or answers something else.
import contributors from '../../schemas/published-contributors.schema.json' with { type: 'json' };
import county from '../../schemas/published-county.schema.json' with { type: 'json' };
import credits from '../../schemas/published-credits.schema.json' with { type: 'json' };
import feature from '../../schemas/published-feature.schema.json' with { type: 'json' };
import features from '../../schemas/published-features.schema.json' with { type: 'json' };
import history from '../../schemas/published-history.schema.json' with { type: 'json' };
import nation from '../../schemas/published-nation.schema.json' with { type: 'json' };
import organisation from '../../schemas/published-organisation.schema.json' with { type: 'json' };
import organisations from '../../schemas/published-organisations.schema.json' with { type: 'json' };
import place from '../../schemas/published-place.schema.json' with { type: 'json' };
import places from '../../schemas/published-places.schema.json' with { type: 'json' };
import plants from '../../schemas/published-plants.schema.json' with { type: 'json' };
import search from '../../schemas/published-search.schema.json' with { type: 'json' };
import sources from '../../schemas/published-sources.schema.json' with { type: 'json' };
import tag from '../../schemas/published-tag.schema.json' with { type: 'json' };
import tags from '../../schemas/published-tags.schema.json' with { type: 'json' };
// Pieces that those are made of
import common from '../../schemas/published-common.schema.json' with { type: 'json' };
import inGit from '../../schemas/common.schema.json' with { type: 'json' };
import historyInGit from '../../schemas/history.schema.json' with { type: 'json' };
import formerInGit from '../../schemas/former-building.schema.json' with { type: 'json' };
import placesInGit from '../../schemas/places.schema.json' with { type: 'json' };
import sourcesInGit from '../../schemas/sources.schema.json' with { type: 'json' };
import geoFeature from '../../schemas/vendor/Feature.json' with { type: 'json' };
import geoCollection from '../../schemas/vendor/FeatureCollection.json' with { type: 'json' };
import { PAGE } from './list.js';
import { SITE, schema } from './layout.js';

const ANSWERS = [
  contributors,
  county,
  credits,
  feature,
  features,
  history,
  nation,
  organisation,
  organisations,
  place,
  places,
  plants,
  search,
  sources,
  tag,
  tags,
];
const PIECES = [common, inGit, historyInGit, formerInGit, placesInGit, sourcesInGit, geoFeature, geoCollection];
const FILES = new Map([...ANSWERS, ...PIECES].map((file) => [file.$id, file]));

const JSON_TYPE = 'application/json',
  GEOJSON = 'application/geo+json',
  GLB = 'model/gltf-binary',
  CSV = 'text/csv';

// What goes in the curly brackets of an address. `example` is one that works.
const text = { type: 'string' };
const inPath = (name, description, example) => ({ name, in: 'path', required: true, description, schema: text, example });
const PLACE = inPath('place', 'The `id` of a place, from the list or a search.', 'clumber-park');
const PARAMETERS = {
  place: PLACE,
  thing: inPath('thing', "The `id` of a building, garden, lake or viewpoint, from the `things` or `viewpoints` in the place's own file.", 'chapel'),
  walk: inPath('walk', "The `id` of a walk, from the `walks` in the place's own file.", 'parkrun'),
  nation: inPath('nation', 'The name of a nation in small letters, with hyphens for spaces.', 'northern-ireland'),
  county: inPath('county', 'The `id` of a county or council area, from the `counties` of its nation.', 'mid-ulster'),
  organisation: inPath('organisation', 'The `id` of an organisation, from `/organisations.json`.', 'cadw'),
  tag: inPath('tag', 'The `id` of a tag, from `/tags.json`.', 'castle'),
};
const SEARCH = [
  {
    name: 'q',
    in: 'query',
    description: 'What to look for: words from a name, an area, an organisation or a description, an architect, or an official list number. A postcode, or words such as castles near York, gives the nearest first. 3d leaves out places with no 3D model.',
    schema: text,
    example: 'castle',
  },
  {
    name: 'page',
    in: 'query',
    description: `Which ${PAGE} places, and ${PAGE} things inside places, to give. \`next\` has the address of the next ones.`,
    schema: { type: 'integer', minimum: 1, default: 1 },
  },
];

const LISTS = 'Lists',
  ONE_PLACE = 'One place',
  ABOUT = 'About the data';
const MODELLED = 'Only for a place with a 3D model, for which `has_model` is true in a search. One with `model_in` has them at the place that it names.';

// Group, address, name for programs, what it is, the schema of the answer or none, its type, and anything else to say.
const ADDRESSES = [
  [LISTS, '/places.geojson', 'listPlaces', 'Every place, for maps', 'places', GEOJSON],
  [LISTS, '/places.csv', 'listPlacesAsCsv', 'Every place, as a spreadsheet', null, CSV],
  [LISTS, '/search.json', 'searchPlaces', 'What a search finds: places, what is inside them, and lists', 'search', JSON_TYPE],
  [LISTS, '/organisations.json', 'listOrganisations', 'Every organisation that looks after places', 'organisations', JSON_TYPE],
  [LISTS, '/plants.json', 'listPlants', 'Every kind of plant that places are drawn with', 'plants', JSON_TYPE],
  [LISTS, '/organisation/{organisation}.json', 'getOrganisation', 'One organisation and its places', 'organisation', JSON_TYPE],
  [LISTS, '/nation/{nation}.json', 'getNation', 'The places in one nation, and its counties', 'nation', JSON_TYPE],
  [LISTS, '/nation/{nation}/{county}.json', 'getCounty', 'The places in one county or council area', 'county', JSON_TYPE],
  [LISTS, '/tags.json', 'listTags', 'Every tag, and how many places have it', 'tags', JSON_TYPE],
  [LISTS, '/tag/{tag}.json', 'getTag', 'The places with one tag', 'tag', JSON_TYPE],
  [
    ONE_PLACE,
    '/place/{place}.json',
    'getPlace',
    'A place, and links to everything in it',
    'place',
    JSON_TYPE,
    'Every place has this. `files` has the address of each of its other files, and is empty if it has no 3D model of its own yet. If it is drawn in the model of another place, `model_in` says which.',
  ],
  [ONE_PLACE, '/place/{place}/{thing}.json', 'getThing', 'One building, garden, lake or viewpoint', 'feature', JSON_TYPE, MODELLED],
  [
    ONE_PLACE,
    '/place/{place}/{thing}.glb',
    'getThingModel',
    '3D model of one building by itself',
    null,
    GLB,
    'Only for a thing with `model` in its properties. It stands at its place in the whole model, so move it to the middle to look at it.',
  ],
  [ONE_PLACE, '/place/{place}/walk/{walk}.json', 'getWalk', 'One walk', 'feature', JSON_TYPE, MODELLED],
  // The words for these are the titles in pipeline/downloads.py
  ...[
    ['buildings.geojson', 'getBuildings', 'Buildings that stand today', 'features', GEOJSON],
    [
      'former-buildings.geojson',
      'getFormerBuildings',
      'Buildings that are no longer there, with what happened to them',
      'features',
      GEOJSON,
    ],
    ['guide.geojson', 'getGuide', 'Gardens, avenues, lakes and views', 'features', GEOJSON],
    ['plants.geojson', 'getPlants', 'Every tree and plant, and how sure we are of each', 'features', GEOJSON],
    ['credits.json', 'getCredits', 'Sources, photographs and their licences', 'credits', JSON_TYPE],
    ['history.json', 'getHistory', 'Every change to the model, when it was made and by whom', 'history', JSON_TYPE],
    ['buildings.glb', 'getBuildingsModel', '3D model of the buildings that stand today', null, GLB],
    ['former-buildings.glb', 'getFormerBuildingsModel', '3D model of the buildings that are no longer there', null, GLB],
    ['scans.glb', 'getScans', '3D scans of buildings by other people, each under its own licence', null, GLB],
  ].map(([name, ...rest]) => [ONE_PLACE, `/place/{place}/${name}`, ...rest, MODELLED]),
  [ABOUT, '/sources.json', 'listSources', 'Where the lists came from', 'sources', JSON_TYPE],
  [ABOUT, '/contributors.json', 'listContributors', 'Who has added places or changed the site, and the AI agents and models that they used', 'contributors', JSON_TYPE],
];

const capital = (word) => word[0].toUpperCase() + word.slice(1);
const joined = (words) =>
  words
    .split(/[^A-Za-z0-9]+/)
    .filter(Boolean)
    .map(capital)
    .join('');

// A schema is named after its file, and a piece of one after its file and itself, such as CommonLicence.
function nameOf(address) {
  const [file, pointer] = address.split('#');
  const base = joined(file.split('/').pop().replace('.json', ''));
  if (file.startsWith('https://geojson.org/')) return `GeoJson${base}`;
  return base + joined(pointer?.split('/').pop() || '');
}

// Every schema that the answers need, each under one name, with links between them that stay inside this file.
function components() {
  const found = {},
    from = {};
  const add = (address) => {
    const name = nameOf(address);
    if (from[name] && from[name] !== address) throw new Error(`${address} and ${from[name]} are both called ${name}`);
    if (!from[name]) {
      from[name] = address;
      const [file, pointer] = address.split('#');
      const { $schema: _, $id: __, $defs: ___, title: ____, ...rest } = at(FILES.get(file), pointer);
      found[name] = {}; // first, so that a schema can link to itself
      Object.assign(found[name], copied(rest, file));
    }
    return `#/components/schemas/${name}`;
  };
  const at = (file, pointer = '') =>
    pointer
      .split('/')
      .slice(1)
      .reduce((value, step) => value[step], file);
  const copied = (value, file) => {
    if (Array.isArray(value)) return value.map((one) => copied(one, file));
    if (!value || typeof value !== 'object') return value;
    return Object.fromEntries(
      Object.entries(value).map(([key, inside]) => [
        key,
        key === '$ref' && typeof inside === 'string' ? add(new URL(inside, file).href) : copied(inside, file),
      ]),
    );
  };
  for (const { $id } of ANSWERS) add($id);
  return found;
}

const refer = (kind, name) => ({ $ref: `#/components/${kind}/${name}` });

function operation([group, path, operationId, summary, follows, type, description]) {
  const names = [...path.matchAll(/{(\w+)}/g)].map(([, name]) => name);
  const parameters = path === '/search.json' ? SEARCH : names.map((name) => refer('parameters', name));
  // A model is bytes, which OpenAPI 3.1 says by leaving out the schema
  const content = follows ? { schema: refer('schemas', nameOf(schema(follows))) } : type === GLB ? {} : { schema: text };
  const responses = { 200: { description: summary, content: { [type]: content } } };
  if (names.includes('place')) responses[301] = refer('responses', 'Renamed');
  if (names.length) responses[404] = refer('responses', type === GLB ? 'NoFile' : 'NotFound');
  return {
    operationId,
    summary,
    ...(description && { description }),
    tags: [group],
    ...(parameters.length && { parameters }),
    responses,
  };
}

const made = () => ({
  openapi: '3.1.1',
  info: {
    title: 'OpenHeritage',
    version: '1.0.0',
    summary: 'Heritage places across the UK, and 3D models of them',
    description:
      `Castles, historic houses, gardens, churches and coast: where each one is, how old it is and who looks after it. ` +
      `Some also have a 3D model, with files about their buildings, gardens, trees and walks.\n\n` +
      `There is no key and nothing to sign up for, and every answer can be read from any website. Most pages have their ` +
      `data at the same address with \`.json\` added. The site is in beta, so addresses and data formats ` +
      `might change slightly. Credit it with the words in \`attribution\`.`,
    license: { name: 'Open Database License 1.0', url: 'https://opendatacommons.org/licenses/odbl/1-0/' },
  },
  externalDocs: { description: 'Guide to the data', url: `${SITE}/data` },
  servers: [{ url: SITE }],
  security: [],
  tags: [LISTS, ONE_PLACE, ABOUT].map((name) => ({ name })),
  paths: Object.fromEntries(ADDRESSES.map((one) => [one[1], { get: operation(one) }])),
  components: {
    parameters: PARAMETERS,
    responses: {
      Renamed: {
        description: "The place's id has changed, and this is the same file at its new address",
        headers: { location: { description: 'The new address', schema: text } },
      },
      NotFound: {
        description: 'There is nothing with that id, or the place has no such file',
        content: {
          [JSON_TYPE]: { schema: { type: 'object', properties: { error: { const: 'Not found' } }, required: ['error'] } },
        },
      },
      NoFile: {
        description: 'There is no place with that id, or it has no 3D model yet',
        content: { 'text/plain': { schema: text } },
      },
    },
    schemas: components(),
  },
});

let kept; // it only changes with the Worker
export const openapi = () => (kept ??= made());
