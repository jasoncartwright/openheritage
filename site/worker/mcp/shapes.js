// What the tools say about a place or a thing, which is less than its own file does, because an assistant has to read all of it. Here are the
// schemas that say what each field is, too.
import { REPOSITORY as GIT, SITE } from '../layout.js';
import { LISTS, drawn, hasOwn, listed } from '../list.js';

// ---------- schemas
export const text = (description, more) => ({ type: 'string', ...(description && { description }), ...more });
export const number = (description, more) => ({ type: 'number', ...(description && { description }), ...more });
export const whole = (description, more) => ({ type: 'integer', ...(description && { description }), ...more });
export const yes = (description, more) => ({ type: 'boolean', ...(description && { description }), ...more });
export const list = (items, description) => ({ type: 'array', ...(description && { description }), items });
export const orNull = ({ description, ...schema }) => ({ anyOf: [schema, { type: 'null' }], ...(description && { description }) });
// All of the fields are always there, unless they are in `optional`.
export const object = (properties, optional = [], description) => ({
  type: 'object',
  ...(description && { description }),
  properties,
  required: Object.keys(properties).filter((key) => !optional.includes(key)),
});

// ---------- addresses
export const pageOf = (id) => `${SITE}/place/${id}`;
const issues = (query) => `${GIT}/issues?${new URLSearchParams({ q: `is:issue is:open ${query}` })}`;
// GitHub has the only lists of what is wrong and of what is being made, so these are searches of it and not copies.
export const faultsOf = (name) => issues(`label:"improve model"${name ? ` "${name}" in:title` : ''}`);
export const beingMade = (name) => issues(`label:making${name ? ` "${name}" in:title` : ''}`);
export const firstIssues = issues('label:"good first issue"');

// ---------- places
export const mile = (miles) => (miles === undefined ? {} : { miles: Math.round(miles * 10) / 10 });
export const nothing = (value) => value === undefined || value === null || (Array.isArray(value) && !value.length);
// Without the fields that have nothing in them.
export const filled = (fields) => Object.fromEntries(Object.entries(fields).filter(([, value]) => !nothing(value)));

export const ID = text('The id of the place, which the other tools take');
const MILES = number('How far away it is in a straight line, if `near` was given');
export const PLACE = object(
  {
    id: ID,
    name: text(),
    description: text(),
    county: text('The county, or the area of the council'),
    country: text('The nation or island'),
    period: text('When most of it is from, broadly'),
    tags: list(text()),
    looked_after_by: list(text()),
    latitude: number(),
    longitude: number(),
    has_model: yes('If it is drawn in 3D'),
    miles: MILES,
    url: text('Its page, with photographs, and its 3D map if it has one'),
  },
  ['description', 'county', 'period', 'tags', 'looked_after_by', 'miles'],
);
export const place = (one, miles) =>
  filled({
    id: one.id,
    name: one.name,
    description: one.description,
    county: one.council,
    country: one.country,
    period: one.period,
    tags: one.tags,
    looked_after_by: one.operator,
    latitude: one.at[1],
    longitude: one.at[0],
    has_model: one.modelled,
    ...mile(miles),
    url: pageOf(one.id),
  });
// The same place where only its name matters.
export const SHORT = object({ id: ID, name: text(), miles: MILES, url: text() }, ['miles']);
export const short = (one, miles) => ({ id: one.id, name: one.name, ...mile(miles), url: pageOf(one.id) });

// The numbers that official lists know it by.
export const NUMBER = object({ list: text(), number: text(), type: text('Such as listed building or scheduled monument'), url: text() }, ['type', 'url']);
export const numbers = (one) => listed(one).map(({ scheme, id, type, url }) => filled({ list: LISTS[scheme], number: id, type, url }));

// What there is in 3D, or that nobody has drawn it yet. That goes for most places, so it is only ever said once.
export const MODEL = object(
  {
    status: text('"drawn", "drawn in the model of another place" or "nobody has drawn it yet"'),
    in_place: text('The id of the place whose model it is in, for get_downloads and search_inside'),
    thing: text('What it is called in that model, for get_thing and show_in_3d'),
    known_faults_url: text('What is known to be wrong with the model, on GitHub'),
    being_made_url: text('A search of GitHub that shows if somebody has begun to draw it'),
  },
  ['in_place', 'thing', 'known_faults_url', 'being_made_url'],
  'Its 3D model',
);
export function model(all, one) {
  if (hasOwn(one)) return { status: 'drawn', in_place: one.id, known_faults_url: faultsOf(one.name) };
  if (!one.modelled) return { status: 'nobody has drawn it yet', being_made_url: beingMade(one.name) };
  const { place: id, thing } = one.model_in;
  return { status: 'drawn in the model of another place', in_place: id, thing, known_faults_url: faultsOf(all.byId.get(id)?.name || id) };
}

// ---------- things inside places
export const THING = object(
  {
    id: text('The id of the thing, which goes with the id of its place in the other tools'),
    name: text(),
    kind: text('Such as church, bridge, walk or viewpoint, if we know'),
    former: text('It is no longer there, and this is what happened to it. Never send anybody to see it'),
    date: text('When it is from, in words'),
    architect: text(),
    description: text(),
    place: object({ id: ID, name: text() }),
    miles: MILES,
    url: text('Its page, which opens the 3D map at it'),
  },
  ['kind', 'former', 'date', 'architect', 'description', 'miles'],
);
export const thing = ({ id, name, kind, former, date, architect, artist_name, description, place, page }, miles) =>
  filled({
    id,
    name,
    kind,
    former,
    date,
    architect: architect || artist_name,
    description,
    place: { id: place.id, name: place.name },
    ...mile(miles),
    url: page || `${pageOf(place.id)}/${id}`,
  });

// Everything that is drawn at a place: its things, and the places in the list that are drawn in its model.
export const insideOf = (all, id) => [
  ...all.things.filter((one) => one.place.id === id),
  ...[...all.elsewhere.values()]
    .filter((one) => one.model_in.place === id)
    .map((one) => ({ ...drawn.get(one), id: one.model_in.thing, name: one.name, at: one.at, place: all.byId.get(id) || { id, name: id }, page: pageOf(one.id) })),
];
