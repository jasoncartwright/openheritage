import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import worker from './index.js';
import { referred } from '../public/js/credits.js';
import { prompt as givenToAgents } from './contribute.js';
import { versioned } from './files.js';
import { forget, lists } from './list.js';
import { placeFile } from './place-file.js';
import { typesOf, withCreators, withPlace } from './schema-org.js';
import { smallMap } from './small-map.js';

// Node has no HTMLRewriter, so this one only lists what would be changed. `npm run dev` shows the real thing.
globalThis.HTMLRewriter = class {
  changes = [];
  on(selector, { element }) {
    const note = (...words) => this.changes.push([selector, ...words].join(' '));
    const content = {
      setInnerContent: (html) => note(html),
      setAttribute: note,
      append: (html) => (note(html), content),
      prepend: (html) => (note(html), content),
      getAttribute: () => `/one of ${selector}`,
      after: (html) => note(html),
      before: (html) => note('before', html),
    };
    element({ ...content, removeAttribute: (name) => (note('without', name), content) });
    return this;
  }
  transform = () => new Response(this.changes.join('\n'));
};

let bar = async () => new Response('<nav>the bar</nav>');
globalThis.fetch = () => bar();

const page = {
  place: {
    name: 'A Place',
    description: 'Bricks & "mortar"',
    schema_org: {
      name: '</script>',
      '@graph': [{}, { '@id': 'https://openheritage.uk/place/a-place#place', geo: { latitude: 51.5, longitude: -0.12 } }],
    },
  },
  things: { 'the-barn': { name: 'The Barn', description: 'Oak & <thatch>', schema_org: { name: 'barn' } } },
  sources: { name: 'Sources', description: 'Who made it', schema_org: { name: 'data' } },
  walks: { 'the-lake': { name: 'The Lake', description: 'All the way round', schema_org: { name: 'walk' } } },
};
// What the page tells the map.
const settingsIn = (text) => JSON.parse(text.match(/<script type="application\/json" id="settings">(.*?)<\/script>/)[1]);
const all = { model: 'model', landscape: 'landscape', photo: 'photo', versions: { model: '1', landscape: '2', photo: '3' } };
function ask(path, files = {}, options = {}) {
  const env = {
    FILES: options.dev ? '' : 'https://files.openheritage.uk',
    ASSETS: {
      fetch: async (request) => new Response(request.method === 'HEAD' ? null : `site ${new URL(request.url).pathname}`),
    },
    BUILDS: {
      get: async (key, { onlyIf } = {}) => {
        if (!(key in files)) return null;
        const body = JSON.stringify(files[key]);
        return {
          httpEtag: '"tag"',
          body: onlyIf?.get('if-none-match') === '"tag"' ? undefined : body,
          json: async () => files[key],
          writeHttpMetadata: (headers) => headers.set('cache-control', 'public, max-age=60'),
        };
      },
    },
  };
  return worker.fetch(new Request(`https://openheritage.uk${path}`, options), env);
}

const listed = {
  'places.geojson': {
    licence: 'ODbL',
    licence_url: 'https://odbl.example/',
    attribution: 'Us & them',
    features: [
      [
        'a-place',
        "Saint Mary's <Abbey>",
        'England',
        ['a-trust'],
        { json_url: 'https://openheritage.uk/place/a-place.json', period: 'Georgian', tags: ['church', "hadrian's wall"] },
      ],
      [
        'b-place',
        'Bryn Castle',
        'Wales',
        ['a-trust', 'b-trust'],
        { other_names: { cy: ['Castell y Brŷn'] }, identifiers: [
            { scheme: 'nhle', id: '12', type: 'listed building', url: 'https://historicengland.org.uk/12' },
            { scheme: 'osm', id: 'way/34', url: 'https://www.openstreetmap.org/way/34' },
          ],
          period: 'Medieval', tags: ['church'] },
      ],
      [
        'c-place',
        'Abbey Mill',
        'Northern Ireland',
        ['b-trust'],
        { description: 'Near Bryn', council: 'Tyrone', websites: ['https://b.example/visit/mill', 'https://c.example/mill'] },
      ],
    ].map(([id, name, country, organisations, more]) => ({
      id,
      geometry: { coordinates: [-3, 53] },
      properties: { name, country, organisations, operator: organisations, description: 'Old', ...more },
    })),
  },
  'organisations.json': {
    organisations: [
      { id: 'a-trust', name: 'A Trust', places: 2, website: 'https://www.a.example/', description: 'Looks after mills & barns.' },
      {
        id: 'b-trust',
        name: 'B Trust',
        places: 2,
        website: 'https://b.example/',
        identifiers: [
          { scheme: 'GB-CHC', id: '205846', url: 'https://opencharities.uk/ew/205846' },
          { scheme: 'GB-COH', id: '07447221', url: 'https://opencompanies.uk/company/07447221' },
          { scheme: 'wikidata', id: 'Q1', url: 'https://www.wikidata.org/wiki/Q1' },
        ],
      },
    ],
  },
};
test.beforeEach(forget);

test('the front page has a search and lists the nations, organisations and places with a model', async () => {
  const text = await (await ask('/', listed)).text();
  assert.match(text, /<nav>the bar<\/nav>/);
  assert.match(text, /<form action="\/search"/);
  assert.match(text, /<a href="\/nation\/northern-ireland">Northern Ireland<\/a><span class="muted">1 place</);
  assert.match(text, /<h2>Nations<\/h2>[^]*<a href="\/nations">See all 3<span class="visually-hidden"> nations and islands<\/span><\/a>/);
  assert.match(text, /<h2>Organisations<\/h2>[^]*<a href="\/organisations">See all 2<span class="visually-hidden"> organisations<\/span><\/a>/);
  assert.match(text, /<a href="\/place\/a-place" data-no-prefetch>Saint Mary's &#60;Abbey&#62;<\/a>/);
  assert.doesNotMatch(text, /\/place\/b-place/);
  assert.match(text, /href="\/places"[^]*See all 3 places on the map/);
  assert.match(text, /<footer>[^]*href="\/sources"/);
  assert.equal(text.match(/href="https:\/\/github\.com\/OpenCommonsUK\/openheritage"/g).length, 2); // the box and the footer
  forget();
  assert.equal((await ask('/')).status, 404); // nothing has been published
});

test('the front page has figures under the box with the contributors, without those that are nothing', async () => {
  const figures = async (files) => {
    forget();
    const text = await (await ask('/', files)).text();
    const box = text.match(/href="\/contributors">Contributors<\/a><\/p>\s*<p>.*<\/p>\s*<\/div>\s*<div class="stats-panel numbers">[^]*?<\/dl>/)[0];
    return [...box.matchAll(/<dt>(.*?)<\/dt>\s*<dd>(.*?)<\/dd>/g)].map(([, name, n]) => `${name.replace(/<[^>]+>/g, '')}: ${n}`);
  };
  assert.deepEqual(await figures(listed), ['Places: 3', 'Places in 3D: 1', 'Organisations: 2']);
  const more = {
    ...listed,
    'things.json': { 'a-place': [{ id: 'the-barn', name: 'The Barn', at: [-3, 53] }] },
    'photos.json': { 'b-place': [{ id: 'one' }, { id: 'both' }], 'c-place': [{ id: 'both' }] },
    'videos.json': { 'c-place': [{ id: 'film' }] },
  };
  assert.deepEqual(await figures(more), ['Places: 3', 'Places in 3D: 1', 'Buildings, gardens and walks: 1', 'Organisations: 2', 'Photos &amp; videos: 3']);
  const counted = { ...more, 'photo-count.json': { photos: 1200 } }; // with those for agents, which no page shows
  assert.equal((await figures(counted)).at(-1), 'Photos &amp; videos: 1,201');
});

test('the front page names the eight organisations with the most places, and the rest are on a page of their own', async () => {
  const more = structuredClone(listed);
  Object.assign(more['organisations.json'].organisations[0], { places: 5, type: 'charity' });
  Object.assign(more['organisations.json'].organisations[1], { places: 1, type: 'council' });
  for (let n = 1; n <= 7; n++) more['organisations.json'].organisations.push({ id: `trust-${n}`, name: `Trust ${n}`, places: 2, type: 'charity' });
  const text = async (path) => (await ask(path, more)).text();
  const front = await text('/');
  assert.match(front, /<a href="\/organisation\/a-trust">A Trust<\/a><span class="muted">5</);
  assert.equal(front.match(/<li><a href="\/organisation\//g).length, 8);
  assert.doesNotMatch(front, /\/organisation\/b-trust/);
  const all = await text('/organisations');
  assert.match(all, /<h2>Charities<\/h2>[^]*A Trust[^]*<h2>Councils<\/h2>[^]*B Trust/);
  assert.doesNotMatch(all, /<h2>Churches/);
  assert.doesNotMatch(all, /site-icon/); // neither has one
});

test('the organisations can be sorted by type, name, number of places and age', async () => {
  const files = structuredClone(listed);
  const [a, b] = files['organisations.json'].organisations;
  Object.assign(a, { name: 'A Trust', places: 1, type: 'council', founded: '1974' });
  Object.assign(b, { name: 'B Trust', places: 5, type: 'charity', founded: '1096~' });
  files['organisations.json'].organisations.push({ id: 'c-trust', name: 'C Trust', places: 2, type: 'charity' });
  const text = async (query) => (await ask(`/organisations${query}`, files)).text();
  const order = async (query) => [...(await text(query)).matchAll(/<li>.*?\/organisation\/(\w)-trust"/g)].map(([, id]) => id).join('');
  assert.equal(await order(''), 'bca');
  assert.equal(await order('?sort=constructor'), 'bca');
  assert.equal(await order('?sort=name'), 'abc');
  assert.equal(await order('?sort=places'), 'bca');
  assert.equal(await order('?sort=oldest'), 'bac'); // the one with no year is last both ways
  assert.equal(await order('?sort=newest'), 'abc');
  const type = await text('');
  assert.match(type, /<option value="" selected>Type<\/option>/);
  assert.match(type, /<h2>Charities/);
  const oldest = await text('?sort=oldest');
  assert.match(oldest, /<option value="oldest" selected>Oldest first<\/option>/);
  assert.match(oldest, /B Trust<\/a><span class="muted">about 1096<[^]*C Trust<\/a><span class="muted">Year not certain</);
  assert.doesNotMatch(oldest, /<h2>Charities/);
  assert.match(oldest, /rel="canonical" href="https:\/\/openheritage.uk\/organisations"/);
});

test('the front page has a few of the places with a model, at random, and a link to them all', async () => {
  const many = structuredClone(listed);
  const [one] = many['places.geojson'].features;
  many['places.geojson'].features = Array.from({ length: 30 }, (_, i) => ({ ...one, id: `place-${i}` }));
  const shown = async (path) => {
    const text = await (await ask(path, many)).text();
    return [text, [...text.matchAll(/<b><a href="\/place\/([a-z0-9-]+)/g)].map(([, id]) => id)];
  };
  const picks = new Set();
  for (let i = 0; i < 10; i++) {
    const [text, ids] = await shown('/');
    assert.equal(new Set(ids).size, 4);
    assert.match(text, /<a href="\/places\/3d">See all 30<span class="visually-hidden"> places in 3D<\/span><\/a>/);
    picks.add(ids.join());
  }
  assert.ok(picks.size > 1);
  assert.equal((await shown('/places/3d'))[1].length, 30);
  forget();
  assert.doesNotMatch(await (await ask('/', listed)).text(), /places\/3d">See all/); // the only one is already there
});

test('a search finds names in any language, however they are typed, and puts the best first', async () => {
  const ids = async (q) => (await (await ask(`/search.json?q=${encodeURIComponent(q)}`, listed)).json()).results.map((p) => p.id);
  assert.deepEqual(await ids('st marys abbey'), ['a-place']);
  assert.deepEqual(await ids('CASTELL bryn'), ['b-place']);
  assert.deepEqual(await ids('bryn'), ['b-place', 'c-place']); // the second only says so in its description
  assert.deepEqual(await ids('abbey'), ['c-place', 'a-place']);
  assert.deepEqual(await ids('b-trust tyrone'), ['c-place']);
  assert.deepEqual(await ids('nhle 12'), ['b-place']);
  assert.deepEqual(await ids('rook'), []);
  assert.deepEqual(await ids(' & '), []);
  assert.match(await (await ask('/search?q=%22%3Cbx%3E', listed)).text(), /value="&#34;&#60;bx&#62;"[^]*Nothing matches/);
  const tagged = structuredClone(listed);
  tagged['places.geojson'].features.find(({ id }) => id === 'b-place').properties.tags = ['ha-ha'];
  tagged['places.geojson'].features.find(({ id }) => id === 'a-place').properties.tags = ['hall'];
  forget();
  for (const q of ['ha-ha', 'ha ha', 'haha']) {
    const { results } = await (await ask(`/search.json?q=${encodeURIComponent(q)}`, tagged)).json();
    assert.deepEqual(results.map(({ id }) => id), ['b-place']); // not everywhere a word begins with ha
  }
});

const searched = {
  ...listed,
  'things.json': {
    'a-place': [
      { id: 'the-barn', name: 'The Barn', kind: 'barn', at: [-3, 53.1], architect: 'Ann Wright', description: 'Oak & <thatch>' },
      { id: 'former-hall', name: 'Old Hall', former: 'Demolished in 1938', description: 'Big.', at: [-3, 53] },
      { id: 'walk/the-lake', name: 'The Lake', kind: 'walk' },
    ],
    'b-place': [{ id: 'gate', name: 'Barn Gate', at: [-3, 53] }], // this one isn't on the map yet
  },
};
const look = async (q, files = searched) => (await ask(`/search.json?q=${encodeURIComponent(q)}`, files)).json();
const ids = (some) => some.map(({ id }) => id);

test('a search finds what is inside places, by its own words and with those of its place', async () => {
  assert.deepEqual(ids((await look('barns')).things), ['the-barn']);
  assert.deepEqual(ids((await look('wright')).things), ['the-barn']);
  assert.deepEqual(ids((await look('barn st marys')).things), ['the-barn']);
  assert.deepEqual(ids((await look('demolished')).things), ['former-hall']);
  assert.deepEqual((await look('st marys abbey')).things, []); // everything in a place isn't what was asked for
  const { things, things_count } = await look('lake');
  assert.equal(things_count, 1);
  assert.equal(things[0].url, 'https://openheritage.uk/place/a-place/walk/the-lake');
  assert.equal(things[0].place.name, "Saint Mary's <Abbey>");
  const text = await (await ask('/search?q=hall', searched)).text();
  assert.match(text, /<a href="\/place\/a-place\/former-hall" data-no-prefetch>Old Hall<\/a><\/b><p>Demolished in 1938. Big.<\/p><p class="muted whole">On the <a [^]*?<\/a> map<\/p>/);
  assert.match(text, /1 thing inside places found/);
  assert.doesNotMatch(text, /class="narrow"/); // there is only one kind
  forget();
  assert.deepEqual((await look('barn', listed)).things, []); // it works before there is a list of them
});

test('a search can show only places, or only what is inside them', async () => {
  const files = structuredClone(searched);
  files['things.json']['a-place'][0].name = 'Abbey Barn';
  const text = async (more) => (await ask(`/search?q=abbey${more}`, files)).text();
  assert.match(await text(''), /2 places and 1 thing inside places found[^]*\/place\/c-place"[^]*Abbey Barn/);
  const things = await text('&in=things');
  assert.match(things, /<a href="\/search\?q=abbey&#38;in=things" aria-current="page">/);
  assert.doesNotMatch(things, /\/place\/c-place/);
  assert.doesNotMatch(await text('&in=places'), /Abbey Barn/);
  assert.match(await text('&in=toString'), /Abbey Barn/);
});

test('a search forgives plurals, spaces and spelling, but only changes a word that nothing has', async () => {
  assert.deepEqual(ids((await look('mills')).results), ['c-place']);
  assert.deepEqual(ids((await look('abbeymill')).results), ['c-place']);
  const wrong = await look('abbey mlil');
  assert.deepEqual([wrong.corrected, ids(wrong.results)], ['abbey mill', ['c-place']]);
  assert.match(await (await ask('/search?q=castel', searched)).text(), /\/place\/b-place/);
  assert.match(await (await ask('/search?q=tyrnoe', searched)).text(), /Nothing matches “tyrnoe”, so this is for “<b>tyrone<\/b>”/);
  const none = await look('zxqvwk');
  assert.deepEqual([none.corrected, none.count, none.things_count], [null, 0, 0]);
});

test('a search offers the nations, organisations and tags with that name', async () => {
  assert.deepEqual((await look('churches')).groups, [
    { kind: 'tag', id: 'church', name: 'church', count: 2, url: 'https://openheritage.uk/tag/church', json_url: 'https://openheritage.uk/tag/church.json' },
  ]);
  assert.match(await (await ask('/search?q=wales', searched)).text(), /Lists: <a href="\/nation\/wales">Wales<\/a> <span class="muted">1</);
});

test('3d in a search leaves out places with no model', async () => {
  assert.deepEqual(ids((await look('3d abbey')).results), ['a-place']);
  assert.deepEqual(ids((await look('3D')).results), ['a-place']);
});

test('a search near somewhere gives the nearest first, and how far away each is', async () => {
  const files = structuredClone(searched);
  const [a, b, c] = files['places.geojson'].features;
  b.geometry.coordinates = [-3, 53.2];
  c.geometry.coordinates = [-3, 55]; // too far away
  const near = await look('near st marys abbey', files);
  assert.equal(near.near.name, a.properties.name);
  assert.deepEqual(near.results.map(({ id, miles }) => [id, miles]), [['b-place', 13.8]]); // and not the place itself
  assert.deepEqual(ids((await look('castle near tyrone', files)).results), []);
  assert.equal((await look('barn near bryn castle', files)).things[0].miles, 6.9);
  const plain = await look('mill near nowhere', files); // nobody knows where that is, so they are only words
  assert.deepEqual([plain.near, plain.count], [null, 0]);
  assert.match(await (await ask('/search?q=mill+near+nowhere', files)).text(), /we don't know where “nowhere” is/);
});

test('a postcode finds what is near it, and is only a word if it cannot be looked up', async (t) => {
  const before = bar;
  t.after(() => (bar = before));
  const asked = [];
  globalThis.fetch = (address) => (asked.push(address), bar());
  t.after(() => (globalThis.fetch = () => bar()));
  bar = async () => Response.json({ postcode: 'EX10 8LN', latitude: 53, longitude: -3.1 });
  const found = await look('ex108ln');
  assert.deepEqual(asked, ['https://openpostcodes.uk/EX108LN.json']);
  assert.deepEqual([found.near, found.count], [{ name: 'EX10 8LN', latitude: 53, longitude: -3.1 }, 3]);
  bar = async () => new Response(null, { status: 404 });
  assert.deepEqual([(await look('ex10 8ln')).near, (await look('ex10 8ln')).count], [null, 0]);
  bar = async () => { throw new Error('no connection'); };
  assert.equal((await ask('/search?q=ex10+8ln', searched)).status, 200);
});

test('lists show a small picture of each place that has one, and leave no room for them where none does', async () => {
  const photo = { title: 'A mill', creator: 'Sam & Jo', license: 'CC-BY-SA-2.0', url: 'https://p.example/', width: 960, height: 640 };
  const files = { ...listed, 'photos.json': { 'c-place': [{ id: 'commons-1', ...photo }, { id: 'commons-2', ...photo }] } };
  forget();
  const text = await (await ask('/search?q=abbey', files)).text();
  assert.match(text, /<ul class="places with-thumbnails">/);
  assert.match(await (await ask('/organisation/b-trust', files)).text(), /<li><span class="thumbnail"><\/span>\s*<div><b><a href="\/place\/b-place"/); // has no picture
  assert.doesNotMatch(await (await ask('/nation/wales', files)).text(), /thumbnail/);
  assert.match(text, /href="\/place\/c-place" title="Photo: Sam &#38; Jo, CC BY-SA 2.0"[^>]*><img src="https:\/\/files[^"]+\/commons-1-small.webp"/);
  assert.doesNotMatch(text, /commons-2/); // only the first
  assert.match(text, /href="\/place\/a-place" data-no-prefetch tabindex="-1" aria-hidden="true"><img src="\/img\/places\/small\/a-place.webp"/);
  forget();
  const without = await (await ask('/nation/wales', listed)).text();
  assert.match(without, /<ul class="places">/);
  assert.doesNotMatch(without, /thumbnail/);
  forget();
});

test('each person of a joint credit is a creator, and the credit stays as it was', async () => {
  const photo = { title: 'A mill', license: 'CC-BY-SA-2.0', url: 'https://p.example/', width: 960, height: 640 };
  const creators = ['Jo and Steve Turner', 'Kabelleger / David Gubler', 'Landscapes and Aviation'];
  const files = { ...listed, 'photos.json': { 'c-place': creators.map((creator, i) => ({ id: `commons-${i}`, ...photo, creator })) } };
  forget();
  const text = await (await ask('/place/c-place', files)).text();
  const both = '"creator":[{"@type":"Person","name":"Jo Turner"},{"@type":"Person","name":"Steve Turner"}]';
  assert.ok(text.includes(`"creditText":"Jo and Steve Turner",${both},"copyrightNotice":"© Jo and Steve Turner"`));
  for (const one of creators.slice(1)) assert.ok(text.includes(`"creator":{"@type":"Person","name":"${one}"}`));

  // What the pipeline wrote has one creator for each photo
  const by = (name) => ({ '@graph': [{ image: [{ creditText: name, creator: { '@type': 'Person', name } }] }] });
  assert.ok(JSON.stringify(withCreators(by('Jo and Steve Turner'))).includes(both));
  assert.deepEqual(withCreators(by('Sam')), by('Sam'));
  const things = { 'the-barn': { name: 'The Barn', description: 'Oak', schema_org: by('Jo and Steve Turner') } };
  forget();
  const barn = await ask('/place/a-place/the-barn', { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': { ...page, things } });
  assert.ok((await barn.text()).includes(both));
});

test('a place with no model shows its photos, each with its credit', async () => {
  const photo = { title: 'A "mill"', creator: 'Sam & Jo', license: 'CC-BY-SA-2.0', url: 'https://p.example/', width: 960, height: 640 };
  const files = {
    ...listed,
    'photos.json': { 'c-place': [{ id: 'commons-1', ...photo, year: 2020 }, { id: 'commons-2', ...photo }] },
    'place/c-place/photo/commons-1.webp': 'a picture',
  };
  const text = await (await ask('/place/c-place', files)).text();
  const here = 'https://files.openheritage.uk/place/c-place/photo/commons-1';
  assert.match(text, /<div class="gallery of-2">/);
  assert.ok(text.includes(`srcset="${here}-small.webp 480w, ${here}.webp 960w"`));
  assert.match(text, /alt="A &#34;mill&#34;"/);
  assert.match(text, /<a href="https:\/\/p.example\/">Sam &#38; Jo<\/a><span><a href="[^"]+by-sa\/2.0\/">CC BY-SA 2.0</);
  assert.match(text, /"creditText":"Sam & Jo","creator":{"@type":"Person","name":"Sam & Jo"},"copyrightNotice":"© Sam & Jo"/);
  const unknown = { 'photos.json': { 'c-place': [{ id: 'commons-1', ...photo, creator: 'Unknown', license: 'LicenseRef-public-domain' }] } };
  forget();
  const old = await (await ask('/place/c-place', { ...listed, ...unknown })).text();
  assert.match(old, /"copyrightNotice":"Public domain"/);
  assert.doesNotMatch(old, /"creditText"|"creator":/);
  forget();
  const { photos } = await (await ask('/place/c-place.json', files)).json();
  assert.equal(photos[0].image_url, 'https://openheritage.uk/place/c-place/photo/commons-1.webp');
  assert.equal(await (await ask('/place/c-place/photo/commons-1.webp', files)).json(), 'a picture');
  assert.equal((await ask('/place/c-place/photo/commons-9.webp', files)).status, 404);
  assert.ok(!('photos' in (await (await ask('/search.json?q=mill', files)).json()).results[0])); // only on its own page
  forget();
  assert.doesNotMatch(await (await ask('/place/c-place', listed)).text(), /gallery/);
});

test('a place with more photos than its page has room for has a page for them all', async () => {
  const photo = (n) => ({ id: `commons-${n}`, title: `Mill ${n}`, creator: 'Sam', license: 'CC-BY-SA-2.0', url: `https://p.example/${n}`, width: 960, height: 640 });
  const some = (n) => ({ ...listed, 'photos.json': { 'c-place': Array.from({ length: n }, (_, i) => photo(i + 1)) } });
  const seen = (html) => html.match(/<div class="gallery.*?<\/div>/s)[0].match(/<figure>/g).length;
  forget();
  const text = await (await ask('/place/c-place', some(7))).text();
  assert.match(text, /<div class="gallery of-5">/);
  assert.equal(seen(text), 5);
  assert.match(text, /<a class="all-photos" href="\/place\/c-place\/photos">Show all 7 photos<\/a>\s*<figcaption><a href="https:\/\/p.example\/5">/);
  assert.equal(text.match(/<template id="more-photos">(.*?)<\/template>/s)[1].match(/<figure>/g).length, 2); // for the large photos
  const every = await (await ask('/place/c-place/photos', some(7))).text();
  assert.match(every, /<div class="gallery of-many">/);
  assert.equal(seen(every), 7);
  assert.doesNotMatch(every, /all-photos|<template/);
  assert.match(every, /<link rel="canonical" href="https:\/\/openheritage.uk\/place\/c-place\/photos"/);
  assert.match(every, /<a href="\/nations">Nations<\/a><\/li>\s*<li><a href="\/nation\//);
  assert.match(every, /"@type":"ImageGallery"/);
  assert.match(await (await ask('/sitemap-pages.xml', some(7))).text(), /place\/c-place\/photos</);
  assert.equal((await ask('/place/c-place/photos.json', some(7))).headers.get('location'), '/place/c-place.json');
  forget();
  assert.doesNotMatch(await (await ask('/place/c-place', some(5))).text(), /all-photos|<template/);
  assert.doesNotMatch(await (await ask('/sitemap-pages.xml', some(5))).text(), /\/photos</);
  assert.equal((await ask('/place/c-place/photos', some(5))).headers.get('location'), '/place/c-place');
  assert.equal((await ask('/place/x-place/photos', some(5))).status, 404);
  const modelled = await ask('/place/a-place/photos', { ...listed, 'place/a-place/latest.json': all });
  assert.equal(modelled.headers.get('location'), '/place/a-place/sources');
  forget();
});

test('a place with no model shows its videos, which load nothing but a picture until they are played', async () => {
  const video = { id: 'commons-1', title: 'A mill', creator: 'Sam & Jo', year: 2020, license: 'CC-BY-3.0', url: 'https://p.example/', width: 1920, height: 1080, seconds: 65, stills: 2 };
  const files = { ...listed, 'videos.json': { 'c-place': [video] } };
  forget();
  const text = await (await ask('/place/c-place', files)).text();
  const here = 'https://files.openheritage.uk/place/c-place/video/commons-1';
  assert.ok(text.includes(`muted playsinline preload="none" poster="${here}.webp"`));
  assert.ok(text.includes(`<source src="${here}.webm" type="video/webm" />`));
  assert.match(text, /A mill, 2020. By <a href="https:\/\/p.example\/">Sam &#38; Jo<\/a>, <a href="[^"]+by\/3.0\/">CC BY 3.0<\/a>.<\/figcaption>/);
  assert.match(await (await ask('/sources', files)).text(), /Sound is removed from videos/);
  const { videos } = await (await ask('/place/c-place.json', files)).json();
  assert.equal(videos[0].video_url, `${here}.webm`);
  assert.deepEqual(videos[0].still_urls, [`${here}-01.webp`, `${here}-02.webp`]);
  assert.ok(!('stills' in videos[0]));
  assert.ok(!('videos' in (await (await ask('/search.json?q=mill', files)).json()).results[0]));
  forget();
  assert.ok(text.includes('<figure class="video">'));
  const upright = { ...listed, 'videos.json': { 'c-place': [{ ...video, width: 1080, height: 1920 }] } };
  assert.ok((await (await ask('/place/c-place', upright)).text()).includes('<figure class="video tall">'));
  forget();
  assert.doesNotMatch(await (await ask('/place/c-place', listed)).text(), /<video/);
});

test("a place on the map shows its videos in the panel, and so does one in another's model", async () => {
  const video = { title: 'A mill', creator: 'Sam', license: 'CC-BY-4.0', url: 'https://p.example/', width: 1920, height: 1080, seconds: 65, stills: 2 };
  const files = { ...structuredClone(listed), 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  files['videos.json'] = { 'a-place': [{ id: 'its-own', ...video }], 'c-place': [{ id: 'of-the-mill', ...video }] };
  files['places.geojson'].features[2].properties.model_in = { place: 'a-place', name: 'Abbey', thing: 'the-barn' };
  const shown = async (path) => (await (await ask(path, files)).text()).match(/(?<=\/video\/)[a-z-]+(?=\.webm" type)/g);
  forget();
  assert.deepEqual(await shown('/place/a-place'), ['its-own']);
  assert.deepEqual(await shown('/place/c-place'), ['of-the-mill']);
  assert.equal(await shown('/place/a-place/walk/the-lake'), null); // what is inside a place has none
  forget();
});

test('each nation and organisation lists its places, and can be narrowed down by the other', async () => {
  const text = async (path) => (await ask(path, listed)).text();
  const wales = await text('/nation/wales');
  assert.match(wales, /<h1>Wales<\/h1>/);
  assert.match(wales, /\/place\/b-place/);
  assert.doesNotMatch(wales, /\/place\/a-place/);
  assert.match(await text('/organisation/a-trust'), /<a href="https:\/\/www.a.example\/\?ref=openheritage.uk">a.example<\/a>/);
  assert.match(await text('/organisation/a-trust'), /<h1>A Trust<\/h1>\s*<p>Looks after mills &#38; barns\.<\/p>/);
  assert.match(await text('/organisation/a-trust'), /name="description" content="Looks after mills &#38; barns\. 2 places looked after by A Trust/);
  // Each link has an icon: these two have no logo, so their websites have a globe.
  assert.match(await text('/organisation/a-trust'), /<li><img class="site-icon" src="\/img\/sites\/website.svg" alt="" [^>]*><a href="https:\/\/www.a.example\/\?ref=openheritage.uk"/);
  assert.match(await text('/organisation/b-trust'), /sites\/opencharities.svg"[^>]*><a [^>]*>OpenCharities<[^]*sites\/opencompanies.svg"[^>]*><a [^>]*>OpenCompanies</);
  assert.equal((await (await ask('/organisation/a-trust.json', listed)).json()).description, 'Looks after mills & barns.');
  assert.doesNotMatch(await text('/organisation/b-trust'), /undefined/); // it has no description
  const both = await text('/organisation/a-trust?nation=wales');
  assert.match(both, /<a class="small-map" href="\/places\?organisation=a-trust&#38;nation=wales">\s*<img src="\/places.svg\?organisation=a-trust&#38;nation=wales"[^]*1 place in Wales</);
  assert.doesNotMatch(both, /\/place\/a-place/);
  const json = await (await ask('/organisation/b-trust.json', listed)).json();
  assert.deepEqual(
    [json.count, json.places.map((p) => [p.id, p.has_model])],
    [
      2,
      [
        ['c-place', false],
        ['b-place', false],
      ].sort((a, b) => (a[0] < b[0] ? 1 : -1)),
    ],
  );
  for (const path of ['/nation/france', '/organisation/nobody', '/nation/france.json', '/nation', '/elsewhere'])
    assert.equal((await ask(path, listed)).status, 404);
  assert.equal((await ask('/nation/wales/?page=2', listed)).headers.get('location'), '/nation/wales?page=2');
});

test('each county has a page and a file, and every list of places links to it', async () => {
  const files = structuredClone(listed);
  const [abbey, castle, mill] = files['places.geojson'].features;
  abbey.properties.council = 'Tyrone'; // the same name in another nation is another county
  castle.properties.country = 'Northern Ireland';
  castle.properties.council = 'Newry, Mourne & Down';
  const text = async (path) => (await ask(path, files)).text();
  const newry = '/nation/northern-ireland/newry-mourne-down';
  const tyrone = await text('/nation/northern-ireland/tyrone');
  assert.match(tyrone, /<a href="\/nations">Nations<\/a>[^]*<a href="\/nation\/northern-ireland">Northern Ireland<\/a>[^]*<h1>Tyrone<\/h1>/);
  assert.match(tyrone, /<a class="small-map" href="\/places\?nation=northern-ireland&#38;county=tyrone">[^]*<span>See it on the map<[^]*<p>1 place<\/p>/);
  assert.match(tyrone, /\/place\/c-place/);
  assert.doesNotMatch(tyrone, /\/place\/[ab]-place|undefined/);
  const castles = await text(`${newry}?organisation=b-trust`);
  assert.match(castles, /1 place looked after by B Trust/);
  assert.match(castles, new RegExp(`<a href="${newry}" ?>All`));
  assert.doesNotMatch(castles, /value="county"/); // they are all in the same one
  const nation = await text('/nation/northern-ireland');
  assert.match(nation, /<aside class="beside">\s*<a class="small-map" href="\/places\?nation=northern-ireland">[^]*<summary>2 counties and council areas<\/summary>[^]*<\/aside>/);
  assert.ok(nation.includes(`<li><a href="${newry}">Newry, Mourne &#38; Down</a> <span class="muted">1</span></li>`));
  assert.match(nation, /<span><a href="\/nation\/northern-ireland\/tyrone">Tyrone<\/a><\/span><span><a href="\/organisation\/b-trust">b-trust</); // not the nation again
  assert.match(await text('/search?q=mill'), /<span><a href="\/nation\/northern-ireland\/tyrone">Tyrone<\/a>, <a href="\/nation\/northern-ireland">Northern Ireland<\/a><\/span><span><a href="\/organisation\/b-trust">/);
  assert.match(await text('/search?q=tyrone'), /Lists: <a href="\/nation\/[^"]+\/tyrone">Tyrone</);
  assert.match(await text('/place/c-place'), /<dt>Where<\/dt><dd><a href="\/nation\/northern-ireland\/tyrone">Tyrone<\/a>, <a/);
  assert.match(await text('/nation/northern-ireland/tyrne'), /Were you looking for[^]*\/nation\/[^"]+\/tyrone"/);
  assert.equal((await ask('/nation/wales/tyrone', files)).status, 404);
  const json = async (path) => (await ask(path, files)).json();
  const { id, nation: of, count, places } = await json(`${newry}.json`);
  assert.deepEqual([id, of.id, count, places[0].id], ['newry-mourne-down', 'northern-ireland', 1, 'b-place']);
  const { counties } = await json('/nation/northern-ireland.json');
  assert.deepEqual(counties.map((c) => [c.id, c.count]), [['newry-mourne-down', 1], ['tyrone', 1]]);
  assert.equal(counties[1].json_url, 'https://openheritage.uk/nation/northern-ireland/tyrone.json');
  const [, about] = (await told(newry, files))['@graph'];
  assert.equal(about.containedInPlace['@id'], 'https://openheritage.uk/nation/northern-ireland#nation');
});

test('the islands that are not in the UK are on the page of nations, and not on the front page', async () => {
  const [one, ...rest] = listed['places.geojson'].features;
  const files = { ...listed, 'places.geojson': { ...listed['places.geojson'], features: [{ ...one, properties: { ...one.properties, country: 'Isle of Man' } }, ...rest] } };
  const text = async (path) => (await ask(path, files)).text();
  assert.doesNotMatch(await text('/'), /<ul class="nations">[^]*\/nation\/isle-of-man[^]*<h2>Organisations/);
  const nations = await text('/nations');
  assert.match(nations, /<h1>Nations and islands<\/h1>[^]*<h2>United Kingdom<\/h2>[^]*\/nation\/wales[^]*<h2>Isle of Man and Channel Islands<\/h2>[^]*<a href="\/nation\/isle-of-man">Isle of Man<\/a><span class="muted">1 place</);
  assert.match(await text('/nation/isle-of-man'), /<a href="\/nations">Nations<\/a>[^]*<h1>Isle of Man<\/h1>/);
  forget();
  assert.doesNotMatch(await (await ask('/nations', listed)).text(), /Channel Islands<\/h2>/);
});

test('the places of a nation or an organisation can be sorted, and the choice is in the address', async () => {
  const text = async (path) => (await ask(path, listed)).text();
  const order = async (path) => [...(await text(path)).matchAll(/<b><a href="\/place\/([a-c])/g)].map(([, id]) => id).join('');
  assert.match(await text('/organisation/b-trust'), /ew\/205846"[^>]*>OpenCharities<[^]*company\/07447221"[^>]*>OpenCompanies</);
  assert.equal(await order('/organisation/b-trust'), 'cb');
  assert.equal(await order('/organisation/b-trust?sort=county'), 'cb'); // Tyrone, then Wales, which stands in for its area
  assert.equal(await order('/organisation/a-trust'), 'ba');
  assert.equal(await order('/organisation/a-trust?sort=county'), 'ab');
  assert.equal(await order('/organisation/a-trust?sort=3d'), 'ab');
  assert.equal(await order('/organisation/a-trust?sort=constructor'), 'ba');
  const sorted = await text('/organisation/a-trust?sort=county');
  assert.match(sorted, /<option value="county" selected>County<\/option>/);
  assert.match(sorted, /<a href="\/organisation\/a-trust\?nation=wales&#38;sort=county">Wales/);
  assert.match(sorted, /rel="canonical" href="https:\/\/openheritage.uk\/organisation\/a-trust"/);
  assert.doesNotMatch(await text('/organisation/b-trust'), /3D models first/); // it has none
  assert.equal(await order('/organisation/a-trust?sort=oldest'), 'ba'); // Medieval, then Georgian
  assert.equal(await order('/organisation/a-trust?sort=newest'), 'ab');
  assert.equal(await order('/organisation/b-trust?sort=oldest'), 'bc'); // the one with no period is last both ways
  assert.equal(await order('/organisation/b-trust?sort=newest'), 'bc');
  assert.match(await text('/organisation/b-trust?sort=newest'), /<span>Medieval<\/span>[^]*<span>Undated<\/span>/);
  assert.match(await text('/organisation/a-trust?nation=wales'), /1 place in Wales/);
});

test('places can be sorted by how big they are, and those with no known size are last both ways', async () => {
  const files = structuredClone(listed);
  const [a, b, c] = files['places.geojson'].features.map(({ properties }) => properties);
  a.area = { building: 1129, model: 9_000_000 };
  b.area = { building: 262, site: 99_151 };
  for (const p of [a, b, c]) p.organisations = ['b-trust'];
  const text = async (sort) => (await ask(`/organisation/b-trust?sort=${sort}`, files)).text();
  const order = (page) => [...page.matchAll(/<b><a href="\/place\/([a-c])/g)].map(([, id]) => id).join('');
  const biggest = await text('area');
  assert.equal(order(biggest), 'bac');
  assert.match(biggest, /<option value="area" selected>Biggest area<\/option><option value="smallest">Smallest area</);
  assert.match(biggest, /<span>Site 9\.9 hectares<\/span>[^]*<span>Main building 1,129 m²<\/span>[^]*<span>Area not known<\/span>/);
  assert.equal(order(await text('smallest')), 'abc');
  c.area = { model: 9_000_000 }; // which is the size of the map, and not of the place
  forget();
  assert.equal(order(await text('area')), 'bac');
  forget();
  assert.doesNotMatch(await (await ask('/organisation/b-trust', listed)).text(), /Biggest area/); // none has a size
});

test('every tag is in the cloud, and has a page of the places with it', async () => {
  const text = async (path) => (await ask(path, listed)).text();
  const cloud = await text('/tags');
  assert.match(cloud, /--size:1\.00"><a href="\/tag\/church" title="2 places">church<\/a>/);
  assert.match(cloud, /--size:0\.00"><a href="\/tag\/hadrians-wall" title="1 place">Hadrian's Wall<\/a>/);
  const church = await text('/tag/church');
  assert.match(church, /<a href="\/tags">Tags<\/a>[^]*<h1>Church<\/h1>[^]*\/place\/b-place[^]*\/place\/a-place/);
  assert.doesNotMatch(church, /\/place\/c-place|on the map/); // the map can't show one tag
  const wales = await text('/tag/church?nation=wales&sort=oldest');
  assert.match(wales, /1 place in Wales</);
  assert.doesNotMatch(wales, /\/place\/a-place/);
  assert.match(await text('/place/b-place'), /<dt>Tags<\/dt><dd><a href="\/tag\/church">church<\/a><\/dd>/);
  assert.match(await text('/'), /<h2>Tags<\/h2>[^]*<a href="\/tags">See all 2<span class="visually-hidden"> tags<\/span><\/a>[^]*<a href="\/tag\/church">Church<\/a> <span class="muted">2<\/span>/);
  const json = async (path) => (await ask(path, listed)).json();
  const { tags } = await json('/tags.json');
  assert.deepEqual(
    tags.map((t) => [t.id, t.name, t.count]),
    [
      ['church', 'church', 2],
      ['hadrians-wall', "hadrian's wall", 1],
    ],
  );
  assert.deepEqual([(await json('/tag/church.json')).count, tags[0].json_url], [2, 'https://openheritage.uk/tag/church.json']);
  for (const path of ['/tag', '/tag/castle', '/tag/castle.json', '/tag/constructor'])
    assert.equal((await ask(path, listed)).status, 404, path);
  assert.match(await text('/tags/church'), /Were you looking for[^]*<a href="\/tag\/church">Church<\/a>/);
});

test('the tags of a place with a model are on its map, from the list', async () => {
  const files = { ...listed, 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const text = await (await ask('/place/a-place', files)).text();
  assert.match(text, /^#tags <h2>More places like this<\/h2><p><a href="\/tag\/church">church<\/a>, <a href="\/tag\/hadrians-wall">Hadrian's Wall<\/a><\/p>$/m);
});

test('long lists are in pages', async () => {
  const [, , last] = listed['places.geojson'].features;
  const features = Array.from({ length: 101 }, (_, i) => ({
    ...last,
    id: `place-${i}`,
    properties: { ...last.properties, name: `Mill ${i}` },
  }));
  const files = { ...listed, 'places.geojson': { ...listed['places.geojson'], features } };
  const first = await (await ask('/search?q=mill', files)).text();
  assert.match(first, /rel="next" href="\/search\?q=mill&#38;page=2"/);
  assert.doesNotMatch(first, /rel="prev"|\/place\/place-100"/);
  assert.match(await (await ask('/search?q=mill&page=2', files)).text(), /rel="prev" href="\/search\?q=mill"[^]*/);
  assert.equal(
    (await (await ask('/search.json?q=mill', files)).json()).next,
    'https://openheritage.uk/search.json?q=mill&page=2',
  );
});

// What a page tells search engines.
const told = async (path, files = listed) =>
  JSON.parse((await (await ask(path, files)).text()).match(/<script type="application\/ld\+json">([^]*?)<\/script>/)[1]);

test('search engines are told all that the list says about a place', async () => {
  const [page, castle] = (await told('/place/b-place'))['@graph'];
  assert.deepEqual(page.mainEntity, { '@id': castle['@id'] });
  assert.deepEqual(page.breadcrumb.itemListElement.map((step) => step.name), ['OpenHeritage', 'Nations', 'Wales', 'Bryn Castle']);
  assert.deepEqual(castle['@type'], ['LandmarksOrHistoricalBuildings', 'Church']);
  assert.deepEqual(castle.alternateName, [{ '@language': 'cy', '@value': 'Castell y Brŷn' }]);
  assert.deepEqual(castle.sameAs, ['https://historicengland.org.uk/12', 'https://www.openstreetmap.org/way/34']);
  assert.deepEqual([castle.identifier[0].propertyID, castle.identifier[0].value], ['NHLE', '12']);
  assert.deepEqual(castle.additionalProperty.map(({ name, value }) => [name, value]), [
    ['Looked after by', 'A Trust'],
    ['Looked after by', 'B Trust'],
    ['Period', 'Medieval'],
  ]);
  assert.equal(castle.additionalProperty[0].url, 'https://openheritage.uk/organisation/a-trust');
  assert.ok(!('image' in castle)); // it has no photo
  const [, mill] = (await told('/place/c-place'))['@graph'];
  assert.deepEqual(mill.address, { '@type': 'PostalAddress', addressRegion: 'Tyrone', addressCountry: 'GB' });
});

test('a place is only said to be what it is', () => {
  const types = (tags, more) => typesOf({ tags, ...more }).join();
  const heritage = 'LandmarksOrHistoricalBuildings';
  assert.equal(types(['castle', 'chapel', 'bridge', 'parkland']), heritage); // those are in its grounds
  assert.equal(types(['castle', 'museum']), `${heritage},Museum`);
  assert.equal(types(['cathedral']), `${heritage},Church`);
  assert.equal(types(['church', 'ruin']), heritage);
  assert.equal(types(['church', 'church with a new job']), heritage);
  assert.equal(types(['coast', 'beach']), 'Place');
  assert.equal(types(['coast'], { period: 'Victorian' }), heritage); // a pier
  assert.equal(types(['coast'], { identifiers: [{ scheme: 'hes', id: 'SM1' }] }), heritage);
  assert.equal(types(undefined), heritage);
});

test('islands outside the UK have their own country', async () => {
  const files = structuredClone(listed);
  files['places.geojson'].features[1].properties.country = 'Sark';
  assert.equal((await told('/place/b-place', files))['@graph'][1].address.addressCountry, 'GG');
});

test('search engines are told what is in a list, and who an organisation is', async () => {
  const [page, trust] = (await told('/organisation/b-trust'))['@graph'];
  assert.deepEqual(page.breadcrumb.itemListElement.map((step) => step.name), ['OpenHeritage', 'Organisations', 'B Trust']);
  assert.deepEqual(page.about, { '@id': trust['@id'] });
  assert.equal(trust.url, 'https://b.example/');
  assert.deepEqual(trust.identifier.map((one) => one.value), ['205846', '07447221']);
  assert.equal(page.mainEntity.numberOfItems, 2);
  assert.deepEqual(page.mainEntity.itemListElement[0], {
    '@type': 'ListItem',
    position: 1,
    name: 'Abbey Mill',
    url: 'https://openheritage.uk/place/c-place',
  });
  for (const [path, first, total] of [
    ['/organisations', 'A Trust', 2],
    ['/nations', 'Northern Ireland', 3],
    ['/tags', 'Church', 2],
    ['/places/3d', "Saint Mary's <Abbey>", 1],
    ['/tag/church', 'Bryn Castle', 2],
  ]) {
    const { mainEntity: list } = await told(path);
    assert.deepEqual([list.itemListElement[0].name, list.numberOfItems, list.itemListElement.length], [first, total, total], path);
  }
  assert.equal((await told('/nation/wales'))['@graph'][1]['@type'], 'AdministrativeArea');
  const [last] = listed['places.geojson'].features;
  const features = Array.from({ length: 101 }, (_, i) => ({ ...last, id: `place-${i}`, properties: { ...last.properties, name: `Mill ${i}` } }));
  forget();
  const { mainEntity: second } = (await told('/nation/england?page=2', { ...listed, 'places.geojson': { ...listed['places.geojson'], features } }))['@graph'][0];
  assert.deepEqual([second.numberOfItems, second.itemListElement.map((one) => one.position)], [101, [101]]);
});

test('a place with a model has the facts in the list added to what is said about its model', async () => {
  const all = await lists({ BUILDS: { get: async (key) => (listed[key] ? { httpEtag: key, json: async () => structuredClone(listed[key]) } : null) } });
  const place = all.byId.get('b-place');
  const id = 'https://openheritage.uk/place/b-place#place';
  const said = {
    '@graph': [
      { '@type': 'WebPage' },
      {
        '@type': 'Place',
        '@id': id,
        image: ['a photo'],
        sameAs: ['https://www.openstreetmap.org/way/34', 'https://x.example/'],
        containsPlace: [{ name: 'Barn', url: 'https://openheritage.uk/place/b-place/barn' }, { name: 'Bridge', url: 'https://openheritage.uk/place/b-place/bridge' }],
      },
      { '@type': '3DModel' },
    ],
  };
  const { '@graph': [page, castle, model] } = withPlace(said, { ...all, elsewhere: new Map([['b-place/bridge', {}]]) }, place, 'a picture');
  assert.deepEqual(page, { '@type': 'WebPage' });
  assert.deepEqual(castle['@type'], ['LandmarksOrHistoricalBuildings', 'Church']);
  assert.deepEqual(castle.image, ['a photo']);
  assert.deepEqual(castle.sameAs, ['https://historicengland.org.uk/12', 'https://www.openstreetmap.org/way/34', 'https://x.example/']);
  assert.deepEqual(castle.containsPlace.map((one) => one.name), ['Barn']); // the bridge is a place in the list
  assert.equal(model.image, 'a picture');
});

test('a place without a model has a small map, with a pin only if we know just where it is', async () => {
  const text = async (path, files = listed) => (await ask(path, files)).text();
  const known = await text('/place/b-place');
  assert.match(known, /<div data-oc-map data-lat="53" data-lng="-3" data-zoom="12" role="region" aria-label="[^"]+Bryn Castle">/);
  assert.match(known, /<script type="module" src="\/v\/[0-9a-f]+\/js\/place-map.js">/);
  const { features } = listed['places.geojson'];
  const rough = features.map((f) => ({ ...f, properties: { ...f.properties, location_accuracy: 'approximate' } }));
  forget();
  assert.match(
    await text('/place/b-place', { ...listed, 'places.geojson': { ...listed['places.geojson'], features: rough } }),
    /data-zoom="11" data-no-pin [^]*only know roughly/,
  );
  forget();
});

test('a place without a model has a page that says so', async () => {
  const text = await (await ask('/place/b-place', listed)).text();
  assert.match(text, /<h1>Bryn Castle<\/h1>[^]*lang="cy">Castell y Brŷn<[^]*doesn't have a 3D model yet/);
  assert.match(text, /<meta name="geo.position" content="53; -3" \/><meta name="ICBM" content="53, -3" \/>/);
  assert.match(text, /<dt>Listing<\/dt><dd><a href="https:\/\/historicengland.org.uk\/12">NHLE 12<\/a> \(listed building\)<\/dd>/);
  assert.match(text, /<a href="https:\/\/www.openstreetmap.org\/way\/34">OpenStreetMap<\/a>/);
  assert.match(await (await ask('/places.csv', listed)).text(), /,NHLE 12,,w34,/);
  const json = await (await ask('/place/b-place.json', listed)).json();
  assert.equal(json.url, 'https://openheritage.uk/place/b-place');
  assert.deepEqual([json.latitude, json.things, json.files], [53, [], {}]);
  assert.ok(!('at' in json || 'words' in json || 'modelled' in json));
  assert.equal((await ask('/place/b-place/barn', listed)).status, 404);
  const renamed = { ...listed, 'renamed.json': { 'old-place': 'b-place' } };
  assert.equal((await ask('/place/old-place', renamed)).headers.get('location'), '/place/b-place');
});

test('a place links to its pages on official websites, with the icon of the organisation whose site it is', async () => {
  const known = JSON.parse(JSON.stringify(listed).replaceAll('b-trust', 'national-trust')); // one that has an icon
  const text = await (await ask('/place/c-place', known)).text();
  assert.match(
    text,
    /<dt>Official website<\/dt><dd><img class="site-icon" src="\/img\/logos\/national-trust.svg"[^>]*><a href="https:\/\/b.example\/visit\/mill\?ref=openheritage.uk">b.example<\/a><br \/><a href="https:\/\/c.example\/mill\?ref=openheritage.uk">c.example<\/a><\/dd>/,
  );
  assert.match(text, /"sameAs":\["https:\/\/b.example\/visit\/mill"/);
  assert.equal(referred('https://a.example/mill?id=2#top'), 'https://a.example/mill?id=2&ref=openheritage.uk#top');
  assert.equal(referred('https://www.theforthbridges.org/forth-bridge/'), 'https://www.theforthbridges.org/forth-bridge/');
  assert.doesNotMatch(await (await ask('/place/b-place', listed)).text(), /Official website/);
});

test('the map of every place has its menus filled in, and there is a small picture of it', async () => {
  const text = await (await ask('/places?nation=wales', listed)).text();
  assert.match(text, /<option value="wales" selected>Wales<\/option>/);
  assert.match(text, /3 places/);
  assert.match(text, /data-place="a-place"/);
  const old = await ask('/place?nation=wales', listed);
  assert.deepEqual([old.status, old.headers.get('location')], [301, '/places?nation=wales&']);
  const split = await ask('/tag/river-or-lake', listed);
  assert.deepEqual([split.status, new URL(split.headers.get('location'), 'https://openheritage.uk').pathname], [301, '/tags']);
  const picture = await ask('/places.svg', listed);
  assert.equal(picture.headers.get('content-type'), 'image/svg+xml');
  const whole = await picture.text();
  assert.match(whole, /^<svg[^]*<\/svg>\n$/);
  const drawn = async (query) => (await ask(`/places.svg?${query}`, listed)).text();
  assert.match(await drawn('organisation=b-trust'), /viewBox="0 \d+ 362 430"/); // only the part of the UK that it is in
  assert.doesNotMatch(await drawn('organisation=b-trust'), /#d9480f" stroke-width="10" d="M/); // neither of its places has a model
  assert.equal(await drawn('organisation=nobody'), whole);
});

test('the map of every place offers kinds and periods, and gets its pictures with their credits', async () => {
  const text = await (await ask('/places?tag=church&period=medieval', listed)).text();
  assert.match(text, /<select name="tag"[^>]*>.*<option value="church" selected>Church<\/option>/);
  assert.match(text, /<select name="period"[^>]*>.*<option value="medieval" selected>Medieval<\/option>/);
  forget();
  const photo = { id: 'commons-1', creator: 'A "B" C', license: 'CC-BY-4.0' };
  const pictures = await (await ask('/places/pictures.json', { ...listed, 'photos.json': { 'b-place': [photo] } })).json();
  assert.deepEqual(pictures['b-place'], [
    'https://files.openheritage.uk/place/b-place/photo/commons-1-small.webp',
    'Photo: A "B" C, CC BY 4.0',
  ]);
  assert.deepEqual(pictures['a-place'], ['/img/places/small/a-place.webp']); // of its model
  assert.ok(!('c-place' in pictures));
  forget();
});

test('search boxes suggest places by their names, in any language, and nothing else', async () => {
  const names = async (q) => (await (await ask(`/suggestions.json?q=${encodeURIComponent(q)}`, listed)).json()).map(({ id }) => id);
  assert.deepEqual(await names('mill'), ['c-place']);
  assert.deepEqual(await names('bry'), ['b-place']);
  assert.deepEqual(await names('wales'), []); // where a place is isn't its name
  assert.deepEqual(await names(''), []);
  const [one] = await (await ask('/suggestions.json?q=mill', listed)).json();
  assert.deepEqual(Object.keys(one), ['id', 'name', 'where', 'has_model']);
  for (const path of ['/', '/contribute']) assert.match(await (await ask(path, listed)).text(), /js\/suggest\.js/, path);
});

test('the dots of places with a model never overlap on the small picture', () => {
  const spots = [
    [-0.076, 51.508],
    [-0.295, 51.484],
    [-0.337, 51.403],
    [-0.689, 51.558],
    [-0.689, 51.559],
  ];
  const places = spots.map((at) => ({ at, modelled: true }));
  const dots = smallMap(places).match(/#d9480f" stroke-width="10" d="([^"]*)"/)[1];
  assert.equal(dots.match(/M/g).length, 3); // Kew is too near Hampton Court or the Tower, and the last two are one spot
});

test('the sources of the list have a page, which every page links to', async () => {
  const text = await (await ask('/sources', listed)).text();
  assert.match(text, /National Heritage List for England<\/a>/);
  assert.match(text, /© Historic England 2026\. .* obtained in December 2026\./);
  assert.doesNotMatch(text, /a-place/); // each place's map links to its own
  assert.doesNotMatch(text, /undefined|\[object|{year}|{month}/);
  const json = await (await ask('/sources.json', listed)).json();
  assert.ok(json.sources.length > 5 && json.attribution);
});

const changes = {
  place: { id: 'a-place', name: 'A <Place>' },
  entries: [
    {
      id: 'rebuild-2026-12-29',
      kind: 'rebuild',
      date: '2026-12-29',
      title: 'Rebuilt',
      because: [{ title: 'Moss & lichen', url: 'https://x.example/2' }],
    },
    {
      id: 'pull-1',
      kind: 'change',
      date: '2026-12-28',
      title: 'Drew the <script>',
      by: 'someone',
      built_using: { agent: 'Claude <Code>', models: [{ model: 'Claude Sonnet', version: '5.6' }, { model: 'Claude Opus' }], tokens: 1584032, also: [{ agent: 'Codex', models: [{ model: 'GPT', version: '6' }] }] },
      url: 'https://x.example/1',
      pictures: [1, 2, 3].map((n) => ({
        title: `Picture ${n}`,
        url: `https://files.example/${n}.webp`,
        width: 1200,
        height: 675,
      })),
    },
  ],
};

test('a place has a page of every change to its model', async () => {
  const files = { 'place/a-place/latest.json': { ...all, history: 'history' }, 'place/a-place/history/history.json': changes };
  const text = await (await ask('/place/a-place/history', files)).text();
  assert.match(text, /<title>How this model has changed, A &#60;Place&#62; - OpenHeritage</);
  assert.match(text, /href="\/place\/a-place\/history\.json" title="JSON"/);
  assert.match(
    text,
    /<h2>Drew the &#60;script&#62;<\/h2>[^]*28 December 2026<\/time> · By <a href="https:\/\/github\.com\/someone">/,
  );
  assert.match(text, / · Built using Claude Sonnet 5\.6 and Claude Opus in Claude &#60;Code&#62; and GPT 6 in Codex, with 1\.6 million tokens · /);
  assert.match(text, /<a href="https:\/\/x\.example\/2">Moss &#38; lichen<\/a>/);
  assert.match(text, /2 more pictures/);
  assert.equal(text.match(/<img /g).length, 3);
  const json = await ask('/place/a-place/history.json', files);
  assert.match(json.headers.get('link'), /schema\/history\.json/);
  assert.deepEqual(await json.json(), changes);
});

test('a place that was published before there were histories still has its map, and no history', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  assert.equal((await ask('/place/a-place', files)).status, 200);
  for (const path of ['/place/a-place/history', '/place/a-place/history.json', '/place/b-place/history'])
    assert.equal((await ask(path, { ...listed, ...files })).status, 404, path);
});

const person = (rank, name, places, changes, more = {}) => ({
  rank,
  name,
  url: `https://github.com/${name}`,
  places_added: places.map((id) => ({ id, name: `The <${id}>`, url: `https://openheritage.uk/place/${id}` })),
  changes,
  ...more,
});
const people = {
  contributors: [
    person(1, 'someone', ['a', 'b', 'c', 'd', 'e', 'f'], 1200, {
      picture: 'https://files.example/someone.webp',
      models: [{ model: 'Claude Opus', version: '5.6', changes: 3 }],
      by_hand: 1,
      changes_with_models: 3,
      tokens: 29730000,
      changes_with_tokens: 1,
    }),
    person(2, 'other', [], 1),
  ],
  agents: [
    {
      agent: 'Claude Code',
      people: 1,
      changes: 5,
      changes_with_several_models: 1,
      changes_with_models: 3,
      tokens: 29730000,
      changes_with_tokens: 1,
      models: [
        { model: 'Claude Opus', version: '5.6', changes: 3, places_added: [{ id: 'a', name: 'The <a>' }] },
        { model: 'My <Model>', changes: 1, places_added: [] },
      ],
    },
    { by_hand: true, people: 1, changes: 1 },
  ],
};

test('the contributors are listed with their places and changes', async () => {
  const files = { ...listed, 'contributors.json': people };
  const text = await (await ask('/contributors', files)).text();
  assert.match(text, /href="\/contributors\.json" title="JSON"/);
  assert.match(
    text,
    /<img src="https:\/\/files\.example\/someone\.webp"[^]*<a href="https:\/\/github\.com\/someone">someone<\/a>/,
  );
  assert.match(
    text,
    /<a href="\/place\/d" data-no-prefetch>The &#60;d&#62;<\/a> and 2 more<\/p>[^]*<img class="mark" src="\/img\/agents\/claude\.svg"[^>]*><span>Claude Opus 5\.6<\/span><\/span><p class="muted">in 3 changes<\/p><\/td>\n<td class="num">6<\/td>\n<td class="num">1,200</,
  );
  assert.match(text, />other<\/a><\/b><\/div><\/div><\/td>\n<td class="wide"><span class="muted">Not known<\/span><\/td>\n<td class="num">0<\/td>\n<td class="num">1</);
  assert.match(text, /<td class="num wide">29\.7 million<p class="muted">in 1 change<\/p>/);
  assert.match(text, /<a href="\/contributors\/agents">/);
  const { agents: _, ...before } = people;
  const without = { ...listed, 'contributors.json': before }; // as it was published until the agents were added
  assert.doesNotMatch(await (await ask('/contributors', without)).text(), /contributors\/agents/);
  assert.equal((await ask('/contributors/agents', without)).status, 404);
  assert.match((await ask('/contributors.json', files)).headers.get('link'), /schema\/contributors\.json/);
  assert.equal((await ask('/contributors', listed)).status, 404); // until it has been published
});

test('a place on the map says who made its model, if that is known', async () => {
  const files = { ...listed, 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const madeBy = { contributors: [person(1, 'other', ['b-place'], 1), person(2, 'some<one', ['a-place'], 1, { picture: 'https://files.example/someone.webp' })] };
  const text = await (await ask('/place/a-place', { ...files, 'contributors.json': madeBy })).text();
  assert.match(text, /#maker data-of a-place\n#maker without hidden\n#maker <img src="https:\/\/files\.example\/someone\.webp"[^>]*>3D model by <a href="https:\/\/github\.com\/some&#60;one">some&#60;one<\/a>/);
  for (const more of [{}, { 'contributors.json': people }])
    assert.doesNotMatch(await (await ask('/place/a-place', { ...files, ...more })).text(), /3D model by/);
  // Nor on the page of a building, which is about that
  assert.doesNotMatch(await (await ask('/place/a-place/the-barn', { ...files, 'contributors.json': madeBy })).text(), /3D model by/);
});

test('the agents are listed with their models, and changes made by hand', async () => {
  const text = await (await ask('/contributors/agents', { ...listed, 'contributors.json': people })).text();
  assert.match(text, /claude-code\.svg[^]*<h2>Claude Code<\/h2><p class="muted">5 changes · 1 person · 29\.7 million tokens in 1 change<\/p>/);
  assert.match(text, /<b>Claude Opus 5\.6<\/b><p class="muted"><a href="\/place\/a" data-no-prefetch>The &#60;a&#62;<\/a><\/p>/);
  assert.match(text, /agents\/other\.svg"[^>]*><div><b>My &#60;Model&#62;<\/b><\/div>/);
  assert.match(text, /by-hand\.svg[^]*<h2>By hand<\/h2><p class="muted">1 change · 1 person<\/p>/);
  assert.match(text, /<dd>3 of 1,201<\/dd>/);
  assert.match(text, /2 changes don't say which model\. 1 change had more than one model, and counts for each\./);
});

test('the sitemaps list every page once, at the address it says is its own', async () => {
  const files = {
    ...listed,
    'place/a-place/latest.json': { ...all, history: 'history' },
    'place/a-place/history/history.json': changes,
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': { sources: [], photos: {} },
    'contributors.json': people,
  };
  const locs = async (path, from = files) => {
    const answer = await ask(path, from);
    assert.equal(answer.headers.get('content-type'), 'application/xml; charset=utf-8');
    return [...(await answer.text()).matchAll(/<loc>https:\/\/openheritage\.uk(.*?)<\/loc>/g)].map(([, at]) => at);
  };
  const index = await locs('/sitemap.xml');
  assert.deepEqual(index, ['/sitemap-pages.xml', '/sitemap-place-a-place.xml']);
  const pages = (await Promise.all(index.map((path) => locs(path)))).flat();
  assert.deepEqual(pages.toSorted(), [
    '/',
    '/contribute',
    '/contributors',
    '/contributors/agents',
    '/data',
    '/nation/england',
    '/nation/northern-ireland',
    '/nation/northern-ireland/tyrone',
    '/nation/wales',
    '/nations',
    '/organisation/a-trust',
    '/organisation/b-trust',
    '/organisations',
    '/place/a-place',
    '/place/a-place/history',
    '/place/a-place/sources',
    '/place/a-place/the-barn',
    '/place/a-place/walk/the-lake',
    '/place/b-place',
    '/place/c-place',
    '/places',
    '/places/3d',
    '/sources',
    '/tag/church',
    '/tag/hadrians-wall',
    '/tags',
  ]);
  for (const path of pages) {
    const answer = await ask(path, files);
    assert.equal(answer.status, 200, path);
    assert.ok((await answer.text()).includes(`<link rel="canonical" href="https://openheritage.uk${path}"`), path);
  }
  assert.deepEqual(await locs('/sitemap-place-a-place.xml', listed), ['/place/a-place']); // its files haven't been sent yet
  for (const path of ['/sitemap-place-b-place.xml', '/sitemap-place-x.xml', '/sitemap-x.xml'])
    assert.equal((await ask(path, files)).status, 404, path);
});

test('a place shows the map once everything is published', async () => {
  const answer = await ask('/place/a-place', { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page });
  const text = await answer.text();
  assert.match(text, /^title A Place - OpenHeritage$/m);
  assert.match(text, /^#name A Place$/m);
  assert.match(text, /<script type="application\/ld\+json">{"name":"\\u003c\/script>","@graph":.+}<\/script>/);
  assert.match(text, /<meta name="geo.position" content="51.5; -0.12" \/><meta name="ICBM" content="51.5, -0.12" \/>/);
  assert.equal(settingsIn(text).files, 'https://files.openheritage.uk');
  assert.match(text, /^script\[src\$="\/main.js"\] before <script type="application\/json" id="settings">/m);
  assert.match(text, /og:description" content="Bricks &#38; &#34;mortar&#34;"/);
  assert.match(text, /rel="canonical" href="https:\/\/openheritage.uk\/place\/a-place"/);
  assert.ok(text.includes('<link rel="alternate" type="application/json" href="/place/a-place.json" title="JSON">'));
  assert.equal((await ask('/place/a-place', { 'place/a-place/latest.json': { model: 'model' } })).status, 404);
  assert.equal((await ask('/place/no-place')).status, 404);
});

test('a place that has a new id is found by its old one', async () => {
  const files = { ...listed, 'renamed.json': { 'old-place': 'a-place', 'old-barn': 'a-barn' }, 'place/a-place/latest.json': all };
  for (const rest of ['', '.json', '/the-barn', '/walk/the-lake.json']) {
    const answer = await ask(`/place/old-place${rest}?ref=a`, files);
    assert.equal(answer.status, 301);
    assert.equal(answer.headers.get('location'), `/place/a-place${rest}?ref=a`);
  }
  assert.equal((await ask('/place/old-barn', files)).status, 404); // the new one isn't in the list
  assert.equal((await ask('/place/constructor', files)).status, 404);
});

test('a place still shows the map when the shared bar cannot be fetched', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  assert.match(await (await ask('/place/a-place', files)).text(), /the bar/);
  for (bar of [async () => new Response('no', { status: 500 }), () => Promise.reject(new Error('no'))]) {
    const answer = await ask('/place/a-place', files);
    assert.equal(answer.status, 200);
    assert.match(await answer.text(), /^#name A Place$/m);
  }
});

test('each thing in a place has a page of its own', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const text = await (await ask('/place/a-place/the-barn', files)).text();
  assert.match(text, /^title The Barn, A Place - OpenHeritage$/m);
  assert.match(text, /rel="canonical" href="https:\/\/openheritage.uk\/place\/a-place\/the-barn"/);
  assert.ok(text.includes('<link rel="alternate" type="application/json" href="/place/a-place/the-barn.json" title="JSON">'));
  assert.match(
    text,
    /^#detail <a class="back" href="\/place\/a-place">Back to A Place<\/a>.*<h1>The Barn<\/h1><p>Oak &#38; &#60;thatch&#62;<\/p>/m,
  );
  assert.match(text, /ld\+json">{"name":"barn"}/);
  assert.doesNotMatch(text, /geo.position|ICBM/); // that is where the whole place is
  for (const path of ['/place/a-place/no-barn', '/place/a-place/constructor']) assert.equal((await ask(path, files)).status, 404);
  assert.equal((await ask('/place/a-place/the-barn/', files)).headers.get('location'), '/place/a-place/the-barn');
});

test('the page of a place names the places closest to it', async () => {
  const files = structuredClone(listed);
  const [one] = files['places.geojson'].features;
  const at = (id, north, more) => ({
    ...structuredClone(one),
    id,
    geometry: { type: 'Point', coordinates: [-1, 53 + north / 69.1] }, // miles north of the first
    properties: { name: id.toUpperCase(), description: 'Old', country: 'England', operator: ['A Trust'], organisations: ['a-trust'], ...more },
  });
  const rough = { location_accuracy: 'approximate' };
  files['places.geojson'].features = [
    at('here', 0),
    at('two', 2, { json_url: 'https://openheritage.uk/place/two.json' }),
    at('beside', 0.02),
    at('four', 4.2),
    at('six', 6),
    at('rough', 1, rough),
    ...[1.1, 1.2, 4.5].map((miles, i) => at(`more-${i}`, miles)),
    at('alone', 100),
  ];
  Object.assign(files, { 'place/two/latest.json': all, 'place/two/model/pages.json': page, 'place/two/model/page.json': { guide: [], walks: [] } });
  const near = async (id) => {
    const text = await (await ask(`/place/${id}`, files)).text();
    return (text.split('<h2>Nearby</h2>')[1]?.split('</ul>')[0] || '').match(/(?<=>)[A-Z0-9-]{3,}(?=<)|(?<=>)[^<>]*miles?(?=[< ])/g);
  };
  assert.deepEqual(await near('here'), ['BESIDE', 'Under 0.1 miles', 'MORE-0', '1.1 miles', 'MORE-1', '1.2 miles', 'TWO', '2.0 miles', 'FOUR', '4.2 miles']);
  assert.deepEqual((await near('two')).filter((_, i) => i % 2 === 0), ['MORE-1', 'MORE-0', 'BESIDE', 'HERE', 'FOUR']); // on the map
  assert.deepEqual([await near('rough'), await near('alone')], [null, null]);

  // what is part of a place isn't near it, and neither is what it is part of. Two parts can be near each other
  const places = Object.fromEntries(files['places.geojson'].features.map((f) => [f.id, f.properties]));
  Object.assign(places.beside, { part_of: 'here' });
  Object.assign(places['more-0'], { part_of: 'beside' });
  forget();
  const names = async (id) => (await near(id)).filter((_, i) => i % 2 === 0);
  assert.deepEqual(await names('here'), ['MORE-1', 'TWO', 'FOUR', 'MORE-2']);
  assert.deepEqual(await names('more-0'), ['MORE-1', 'TWO', 'FOUR', 'MORE-2', 'SIX']);
  const also = async (id) => (await (await ask(`/place/${id}`, files)).text()).split('<h2>Also here</h2>')[1]?.split('</ul>')[0];
  assert.match(await also('here'), /BESIDE/);
  assert.doesNotMatch(await also('here'), /miles|MORE-0/);
  assert.equal(await also('two'), undefined);
  places.beside.part_of = 'two'; // one with a map
  forget();
  assert.match(await also('two'), /BESIDE<\/b><small>A Trust</);

  // a page of something inside a place has none
  assert.doesNotMatch(await (await ask('/place/two/the-barn', files)).text(), /Nearby/);
});

test('a place that is drawn in the model of another opens there, at its own address', async () => {
  const files = structuredClone(listed);
  const [, , mill] = files['places.geojson'].features;
  Object.assign(mill.properties, {
    url: 'https://openheritage.uk/place/c-place',
    json_url: 'https://openheritage.uk/place/c-place.json',
    model_in: { place: 'a-place', name: 'A Place', thing: 'the-barn', json_url: 'https://openheritage.uk/place/a-place/the-barn.json' },
  });
  const guide = [{ id: 'the-barn', name: 'The Barn', group: 'Buildings' }];
  Object.assign(files, {
    'place/a-place/latest.json': all,
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': { guide, walks: [] },
    'place/a-place/model/thing/the-barn.json': { id: 'the-barn' },
    'things.json': { 'a-place': [{ id: 'the-barn', name: 'The Barn', kind: 'barn' }] },
  });
  const text = await (await ask('/place/c-place', files)).text();
  assert.match(text, /^title Abbey Mill - OpenHeritage$/m);
  assert.match(text, /rel="canonical" href="https:\/\/openheritage.uk\/place\/c-place"/);
  assert.match(text, /href="\/place\/c-place.json" title="JSON"/);
  assert.match(text, /^#detail .*Back to A Place.*<h1>Abbey Mill<\/h1>.*On the <a href="\/place\/a-place">A Place<\/a> map<\/p>.*b-trust/m);
  assert.doesNotMatch(text, /openheritage.uk\/place\/a-place\/the-barn"/);

  // the map is told whose model it is in, on the pages of that model only, and nothing in a name can end that early
  mill.properties.name = 'Abbey </script> Mill';
  forget();
  for (const path of ['/place/c-place', '/place/a-place']) {
    const { inside } = settingsIn(await (await ask(path, files)).text());
    assert.deepEqual(inside, { 'c-place': { place: 'a-place', thing: 'the-barn', name: 'Abbey </script> Mill' } }, path);
  }
  assert.equal(settingsIn(await (await ask('/places', files)).text()).inside, undefined);
  mill.properties.name = 'Abbey Mill';
  forget();

  // there is one page about it, and links go straight to it
  const long = await ask('/place/a-place/the-barn?season=winter', files);
  assert.deepEqual([long.status, new URL(long.headers.get('location'), 'https://openheritage.uk').href], [301, 'https://openheritage.uk/place/c-place?season=winter']);
  assert.equal((await ask('/place/a-place/the-barn.json', files)).status, 200); // its shape and photos
  const around = await (await ask('/place/a-place', files)).text();
  assert.match(around, /href="\/place\/c-place"/);
  assert.doesNotMatch(around, /href="\/place\/a-place\/the-barn"/);
  const sitemap = await (await ask('/sitemap-pages.xml', files)).text();
  assert.match(sitemap, /place\/c-place</);
  assert.doesNotMatch(await (await ask('/sitemap-place-a-place.xml', files)).text(), /the-barn/);

  // it counts as being in 3D, and a search finds it once
  const { results, things } = await look('barn', files);
  assert.deepEqual([ids(results), ids(things ?? [])], [['c-place'], []]);
  assert.deepEqual([results[0].has_model, results[0].model_in.place], [true, 'a-place']);
  assert.match(await (await ask('/places.csv', files)).text(), /^c-place,.*,yes,a-place,/m);

  // every list says whose map it is on, and links to that
  for (const path of ['/', '/search?q=mill', '/nation/northern-ireland'])
    assert.match(
      await (await ask(path, files)).text(),
      /Abbey Mill.*<p class="muted whole">On the <a href="\/place\/a-place" data-no-prefetch>Saint Mary's &#60;Abbey&#62;<\/a> map<\/p>/,
      path,
    );
  assert.match(await (await ask('/places', files)).text(), /On the <a href="\/place\/a-place" data-whole="a-place">/);
  assert.match(await (await ask('/places', files)).text(), /<img src="\/img\/places\/small\/a-place.webp"/);

  // a place that is only part of another says that instead
  forget();
  const part = structuredClone(listed);
  part['places.geojson'].features[2].properties.part_of = 'b-place';
  assert.match(await (await ask('/search?q=mill', part)).text(), /Part of <a href="\/place\/b-place">Bryn Castle<\/a></);

  // until the model it is in has been published, it has a page like any other place
  forget();
  delete files['place/a-place/latest.json'];
  const alone = await ask('/place/c-place', files);
  assert.equal(alone.status, 200);
  assert.match(await alone.text(), /Abbey Mill/);
});

test('a place lists what is in it before the map starts', async () => {
  const guide = [
    { id: 'old-hall', name: 'Old Hall', group: 'Former', former: { end: 'demolished', ended: '1938' } },
    { id: 'statue', name: 'Statue', group: 'Former', former: { end: 'moved', ended: '22 October 2025' } },
    { id: 'the-barn', name: 'Barn <1>', group: 'Buildings', date: '1772', listing: ['NHLE 1'] },
  ];
  const files = {
    'place/a-place/latest.json': { ...all, history: 'history' },
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': { guide, walks: [{ id: 'the-lake', osm: 'r1' }] },
    'place/a-place/landscape/listed.json': [{ listing: 'NHLE 1', grade: 'II*' }],
    'place/a-place/landscape/walks.json': [
      { id: 'r1', name: 'The Lake', km: 3.2 },
      { id: 'r2', name: 'Loop', km: 1, laps: 2 },
    ],
  };
  const list = async (path = '') => (await (await ask(`/place/a-place${path}`, files)).text()).match(/^#lists .*$/m)?.[0];
  const text = await list(),
    model = (await (await ask('/place/a-place', files)).text()).match(/^#model <h2.*$/m)[0];
  assert.match(text, /Buildings and gates.*href="\/place\/a-place\/the-barn".*Barn &#60;1&#62;<\/b><small>1772, Grade II\*</);
  assert.match(text, /the-barn.*Former buildings.*old-hall.*<small>Demolished in 1938</); // what has gone is last
  assert.match(text, /<small>Moved on 22 October 2025</);
  assert.match(text, /href="\/place\/a-place\/walk\/the-lake".*3\.2 km<.*href="\/place\/a-place\/r2".*1 km, 2 laps</);
  for (const path of ['.json', '/sources', '/history']) assert.ok(model.includes(`href="/place/a-place${path}"`), path);
  assert.doesNotMatch(text + model, /undefined|\[object/);
  assert.doesNotMatch(text, /class="tiles"|class="back"| hidden/); // it has too little in it for contents
  assert.equal(await list('/the-barn'), undefined); // it is hidden there
  delete files['place/a-place/landscape/walks.json'];
  assert.doesNotMatch(await list(), /Walks/);
});

test('a place with a lot in it starts with its contents, and its address says which list is open', async () => {
  const thing = (group, n) => ({ id: `${group}-${n}`, name: `${group} ${n}`, group });
  const files = {
    'place/a-place/latest.json': all,
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': {
      guide: [1, 2, 3, 4].flatMap((n) => [thing('Gardens', n), thing('Buildings', n)]),
      photos: { 1: { width: 9 }, 2: { width: 9, species: 'Robin' }, 3: {} },
    },
    'place/a-place/landscape/walks.json': [{ id: 'r1', name: 'The Lake', km: 3.2 }],
  };
  const list = async (query) => (await (await ask(`/place/a-place${query}`, files)).text()).match(/^#lists .*$/m)[0];
  const seen = (text) => [...text.matchAll(/<section><h1>(.*?)</g)].map((m) => m[1]);
  const tiles = (text) => [...text.matchAll(/href="\/place\/a-place\?list=(.*?)".*?<b>(.*?)<\/b> <small>(\d+)</g)].map((m) => m.slice(1).join(' '));
  const first = await list('');
  assert.deepEqual(seen(first), []);
  assert.deepEqual(tiles(first), ['gardens Gardens 4', 'buildings Buildings 4', 'walks Walks 1', 'photos Photos 1', 'wildlife Wildlife 1']);
  assert.match(first, /<section hidden><h2>Walks<.*The Lake/); // still in the page, for search engines
  assert.deepEqual(seen(await list('?list=buildings')), ['Buildings and gates']);
  const walks = await list('?list=walks');
  assert.deepEqual([seen(walks), tiles(walks)], [['Walks'], []]);
  assert.match(walks, /<a class="back" href="\/place\/a-place">Back to /);
  assert.equal(await list('?list=about'), first); // it was a tab until January 2027
  assert.equal(await list('?list=nothing'), first);
});

test('walks have addresses of their own under walk/', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const text = await (await ask('/place/a-place/walk/the-lake', files)).text();
  assert.match(text, /^title The Lake, A Place - OpenHeritage$/m);
  assert.match(text, /rel="canonical" href="https:\/\/openheritage.uk\/place\/a-place\/walk\/the-lake"/);
  assert.ok(
    text.includes('<link rel="alternate" type="application/json" href="/place/a-place/walk/the-lake.json" title="JSON">'),
  );
  for (const path of ['walk', 'the-lake', 'walk/the-barn', 'walk/the-lake/more', 'walk/toString'])
    assert.equal((await ask(`/place/a-place/${path}`, files)).status, 404);
});

test('the sources have a page of their own', async () => {
  const sources = [
    { used_for: 'Shapes <3', path: 'https://a.example/?b&c', title: 'A map', publisher: 'Them', license: 'ODbL-1.0' },
  ];
  const photos = {
    7: { title: 'A barn', by: 'Unknown', url: 'https://b.example/', license: 'CC-BY-SA-2.0', width: 9 },
    8: { title: 'Only linked to', by: 'Somebody', url: 'https://c.example/', license: 'CC0-1.0' },
  };
  const files = {
    'place/a-place/latest.json': all,
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': { sources, photos },
  };
  bar = async () => new Response('<nav>the bar</nav>');
  const text = await (await ask('/place/a-place/sources', files)).text();
  assert.match(text, /<title>Sources, A Place - OpenHeritage<\/title>/);
  assert.match(text, /rel="canonical" href="https:\/\/openheritage.uk\/place\/a-place\/sources"/);
  assert.ok(text.includes('<link rel="alternate" type="application/json" href="/place/a-place/sources.json" title="JSON">'));
  assert.match(text, /logos of those organisations.* are not part of the ODbL data/);
  assert.match(text, /The code of this site is open too, under the <a href="[^"]*\/LICENSE">MIT Licence<\/a>/);
  assert.match(text, /<nav>the bar<\/nav>/);
  assert.match(text, /<a href="\/place\/a-place">A Place<\/a>/);
  assert.match(text, /href="[^"]*\/openheritage\/tree\/main\/data\/models\/places\/a-place".*The files of this model, on GitHub/);
  assert.match(text, /<b>Shapes &#60;3<\/b><span><a href="https:\/\/a.example\/\?b&#38;c">A map<\/a>/);
  assert.match(text, /A barn<\/a><\/td><td>Unknown<\/td><td><a href="https:\/\/creativecommons.org\/licenses\/by-sa\/2.0\/">/);
  assert.match(text, /<div id="photos" data-from="https:\/\/files.openheritage.uk\/place\/a-place\/photo\/thumbs.json\?v=3">/);
  assert.match(text, /<td><span data-photo="7"><\/span><\/td>/);
  assert.match(text, /MapLibre[^<]*<\/a><\/td><td>The map<\/td><td>BSD 3-Clause<\/td>/);
  assert.doesNotMatch(text, /Only linked to|undefined|\[object/);
});

test('an OpenStreetMap id shows the map, but counts as part of the place', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const answer = await ask('/place/a-place/w123', files);
  assert.equal(answer.status, 200);
  assert.match(await answer.text(), /rel="canonical" href="https:\/\/openheritage.uk\/place\/a-place"/);
});

test('a place that was published before there were pages still shows', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/page.json': page.place };
  assert.match(await (await ask('/place/a-place', { ...files })).text(), /^title A Place - OpenHeritage$/m);
  assert.equal((await ask('/place/a-place/the-barn', files)).status, 404);
});

test('names in other languages are under the name, and say which language they are in', async () => {
  const names = { ga: ['Áit', 'An <Áit>'], cy: ['Lle'] };
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const text = async () => (await ask('/place/a-place', files)).text();
  assert.doesNotMatch(await text(), /#names/);
  files['place/a-place/model/pages.json'] = { ...page, place: { ...page.place, other_names: names } };
  const lines = '<span lang="ga">Áit</span><span lang="ga">An &#60;Áit&#62;</span><span lang="cy">Lle</span>';
  assert.ok((await text()).includes(`#names ${lines}`));
});

test('photographs have addresses that stay the same', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/photo/commons-7.webp': 'a photo' };
  assert.equal(await (await ask('/place/a-place/photo/commons-7.webp', files)).json(), 'a photo');
  assert.equal((await ask('/place/a-place/photo/8.webp', files)).status, 404);
});

test('a slash at the end is dropped, because the page finds its files from its address', async () => {
  const answer = await ask('/place/a-place/', { 'place/a-place/latest.json': all });
  assert.equal(answer.status, 301);
  assert.equal(answer.headers.get('location'), '/place/a-place');
});

test('without a files address, built files come from here with their own headers', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/map-model.json': 'triangles' };
  const dev = { dev: true };
  const answer = await ask('/place/a-place/model/map-model.json', files, dev);
  assert.equal(await answer.json(), 'triangles');
  assert.equal(answer.headers.get('cache-control'), 'public, max-age=60');
  const again = { ...dev, headers: { 'if-none-match': '"tag"' } };
  assert.equal((await ask('/place/a-place/model/map-model.json', files, again)).status, 304);
  assert.equal((await ask('/place/a-place/model/gone.json', files, dev)).status, 404);
  assert.equal((await ask('/place/a-place/model/map-model.json', files)).status, 404);
});

test('the page says where the map can find its files', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const found = async () => settingsIn(await (await ask('/place/a-place', files)).text()).latest;
  const [model, landscape, photo] = ['model', 'landscape', 'photo'].map((kind) => `/place/a-place/${kind}`);
  assert.deepEqual(await found(), { model, landscape, photo, versions: all.versions });
  files['place/a-place/latest.json'] = { model: 'model' };
  assert.equal((await ask('/place/a-place', files)).status, 404);
});

test('data files have addresses that stay the same', async () => {
  const files = {
    'places.geojson': 'every place',
    'organisations.json': 'every organisation',
    'place/a-place/latest.json': all,
    'place/a-place/model/place.json': 'the place',
    'place/a-place/model/buildings.geojson': 'buildings',
    'place/a-place/landscape/plants.geojson': 'plants',
    'place/a-place/model/credits.json': 'credits',
    'place/a-place/model/thing/the-barn.json': 'the barn',
    'place/a-place/landscape/walk/the-lake.json': 'the walk',
  };
  for (const [path, body] of [
    ['/places.geojson', 'every place'],
    ['/organisations.json', 'every organisation'],
    ['/place/a-place.json', 'the place'],
    ['/place/a-place/buildings.geojson', 'buildings'],
    ['/place/a-place/plants.geojson', 'plants'],
    ['/place/a-place/credits.json', 'credits'],
    ['/place/a-place/sources.json', 'credits'],
    ['/place/a-place/the-barn.json', 'the barn'],
    ['/place/a-place/walk/the-lake.json', 'the walk'],
  ]) {
    const answer = await ask(path, files);
    assert.equal(await answer.json(), body);
    assert.equal(answer.headers.get('cache-control'), 'public, max-age=3600');
    assert.equal(answer.headers.get('access-control-allow-origin'), '*');
  }
});

test('data that is not there says so in JSON', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  for (const path of [
    '/place/no-place.json',
    '/place/a-place/pages.json',
    '/place/a-place/toString.json',
    '/place/a-place/walk/no.json',
    '/other.json',
  ]) {
    const answer = await ask(path, files);
    assert.equal(answer.status, 404);
    assert.deepEqual(await answer.json(), { error: 'Not found' });
  }
  assert.match((await ask('/other', files)).headers.get('content-type'), /html/);
});

test('a page that is not there offers what its address seems to be about', async () => {
  const offered = async (path, files = listed) => {
    const answer = await ask(path, files);
    assert.deepEqual([answer.status, answer.headers.get('cache-control')], [404, 'no-store'], path);
    const text = await answer.text();
    assert.match(text, /data-status="404"/);
    assert.match(text, /content="noindex"/);
    assert.match(text, /action="\/search"/);
    const [, after = ''] = text.split('Were you looking for');
    return [...after.split('</main>')[0].matchAll(/<b><a href="([^"]+)"/g)].map(([, href]) => href);
  };
  assert.equal((await offered('/place/bryn-castel'))[0], '/place/b-place'); // misspelt
  assert.equal((await offered('/castell-y-bryn'))[0], '/place/b-place'); // its other name
  assert.equal((await offered('/places/mill/map'))[0], '/place/c-place'); // part of its name
  assert.equal((await offered('/place/b-place/barn'))[0], '/place/b-place');
  assert.equal((await offered('/nations/wales'))[0], '/nation/wales');
  assert.equal((await offered('/organisations/b-trust'))[0], '/organisation/b-trust');
  assert.deepEqual(await offered('/%E0%A4%A'), []); // not a real address
  assert.deepEqual(await offered('/wp-admin'), []);
  assert.match(await (await ask('/wp-admin', listed)).text(), /Places in 3D[^]*href="\/place\/a-place"/);
  assert.deepEqual(await offered('/anything', {}), []); // nothing has been published
  assert.doesNotMatch(await (await ask('/%3Cscript%3Ealert(1)', listed)).text(), /alert/);
});

test('a file that is not there gets a short answer', async () => {
  for (const path of ['/wp-login.php', '/place/a-place/photo/8.webp', '/v/012345/js/main.js'])
    assert.equal(await (await ask(path, listed)).text(), 'Not found\n');
});

test('only what is under places/ can be read', async () => {
  assert.equal((await ask('/published.json', { 'published.json': {} })).status, 404);
  assert.equal((await ask('/places/../published.json', { 'published.json': {} })).status, 404);
});

test('nothing can be sent', async () => {
  assert.equal((await ask('/place/a-place/latest.json', {}, { method: 'PUT', body: 'x' })).status, 405);
});

const site = (path) => new URL(`../public${path}`, import.meta.url);

test('every answer has the safety headers, and so do the files that are served without the Worker', async () => {
  const files = { ...listed, 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const rules = readFileSync(site('/_headers'), 'utf8');
  for (const path of [
    '/',
    '/places.geojson',
    '/search.json',
    '/place/a-place',
    '/nowhere',
    '/nowhere.json',
    versioned('/js/main.js'),
  ]) {
    const { headers } = await ask(path, files);
    for (const name of [
      'content-security-policy',
      'x-frame-options',
      'x-content-type-options',
      'permissions-policy',
      'cross-origin-opener-policy',
    ])
      assert.ok(rules.toLowerCase().includes(`  ${name}: ${headers.get(name)?.toLowerCase()}\n`), `${path} ${name}`);
  }
  for (const path of ['/places.geojson', '/search.json', '/place/a-place.json', '/nowhere.json'])
    assert.equal((await ask(path, files)).headers.get('access-control-allow-origin'), '*');
});

test('scripts and styles are kept for a year, but only at the address of this version', async () => {
  const now = await ask(versioned('/js/main.js'));
  assert.equal(await now.text(), 'site /js/main.js');
  assert.match(now.headers.get('cache-control'), /immutable/);
  for (const path of ['/v/012345/js/main.js', versioned('/index.html'), versioned('/js/../index.html')]) {
    const old = await ask(path);
    assert.deepEqual([old.status, old.headers.get('cache-control')], [404, 'no-store']);
  }
  for (const path of ['/', '/places', '/organisation/a-trust', '/place/b-place', '/sources', '/tags', '/tag/church', '/nowhere']) {
    const text = await (await ask(path, listed)).text();
    assert.doesNotMatch(text, /(src|href)="\/(js|css|lib)\//, path);
    for (const [, file] of text.matchAll(/"\/v\/[0-9a-f]+(\/[^"]+)"/g)) assert.ok(existsSync(site(file)), file);
  }
});

test('scripts and styles of another version come from the bucket', async () => {
  const kept = { 'site/012345/js/main.js': 'old', 'site/012345/secret.json': 'no' };
  const old = await ask('/v/012345/js/main.js', kept);
  assert.equal(await old.json(), 'old');
  assert.ok(old.headers.get('x-frame-options'));
  for (const path of ['/v/012345/js/map.js', '/v/012345/secret.json', '/v/012345/js/../secret.json'])
    assert.equal((await ask(path, kept)).status, 404, path);
});

test('a shared link has a picture', async () => {
  const files = {
    ...listed,
    'place/a-place/latest.json': { ...all, history: 'history' },
    'place/a-place/model/pages.json': page,
    'place/a-place/history/history.json': changes,
    'share.json': {
      'a-place': { version: '1' },
      'a-place/the-barn': { version: '2', credit: 'Photo: Sam & Jo, CC0' },
      'c-place': { version: '3', credit: 'Photo: Jo, CC0' },
    },
  };
  const general = 'openheritage.uk/img/share/openheritage.jpg';
  const [place, barn, mill] = ['a-place/share.jpg?v=1', 'a-place/share/the-barn.jpg?v=2', 'c-place/share.jpg?v=3'].map(
    (path) => `files.openheritage.uk/place/${path}`,
  );
  for (const [path, picture, alt] of [
    ['/', general, '3D model of Clumber Park'],
    ['/place/b-place', general, '3D model of Clumber Park'],
    ['/place/c-place', mill, 'Abbey Mill. Photo: Jo, CC0'],
    ['/place/a-place', place, '3D model of A Place'],
    ['/place/a-place/the-barn', barn, 'The Barn, A Place. Photo: Sam &#38; Jo, CC0'],
    ['/place/a-place/walk/the-lake', place, '3D model of A Place'],
    ['/place/a-place/w123', place, '3D model of A Place'],
    ['/place/a-place/history', place, '3D model of '],
    ['/organisation/a-trust', place, '3D model of Saint Mary'],
    ['/nation/northern-ireland', mill, 'Abbey Mill'],
    ['/nation/wales', general, '3D model of Clumber Park'],
  ]) {
    const text = await (await ask(path, files)).text();
    assert.ok(text.includes(`og:image" content="https://${picture}"`), path);
    assert.ok(text.includes(`og:image:alt" content="${alt}`), path);
    assert.match(text, /summary_large_image/);
  }
  assert.ok(existsSync(site('/img/share/openheritage.jpg')));
});

test('the pages of a place are the same from its own small file as from the lists', async () => {
  const changed = structuredClone(listed);
  const photo = { title: 'A castle', creator: 'Jo', license: 'CC0-1.0', url: 'https://p.example/', width: 960, height: 640 };
  const [abbey, castle, mill] = changed['places.geojson'].features;
  mill.properties.model_in = { place: 'a-place', name: 'Abbey', thing: 'the-barn' };
  castle.properties.part_of = 'a-place';
  abbey.geometry.coordinates = [-3, 53.02];
  const published = {
    ...changed,
    'share.json': { 'a-place': { version: '1' }, 'a-place/the-barn': { version: '2', credit: 'Photo: Jo, CC0' }, 'c-place': { version: '3' } },
    'photos.json': { 'b-place': [{ id: 'commons-1', ...photo }, { id: 'commons-2', ...photo }] },
  };
  const others = {
    'place/a-place/latest.json': { ...all, history: 'history' },
    'place/a-place/model/pages.json': page,
    'place/a-place/model/page.json': { guide: [{ id: 'the-barn', name: 'The Barn', group: 'Barns' }], sources: [], photos: {} },
    'place/a-place/history/history.json': changes,
    'renamed.json': { 'old-place': 'a-place' },
  };
  const whole = await lists({ BUILDS: { get: async (key) => key in published ? { json: async () => structuredClone(published[key]) } : null } });
  const small = Object.fromEntries(whole.places.map((p) => [`place/${p.id}/page.json`, JSON.parse(JSON.stringify(placeFile(whole, p)))]));
  const paths = ['a-place', 'b-place', 'c-place', 'b-place.json', 'a-place/the-barn', 'a-place/walk/the-lake', 'a-place/sources', 'a-place/history'];
  for (const path of paths) {
    forget();
    const before = await ask(`/place/${path}`, { ...published, ...others });
    forget();
    const after = await ask(`/place/${path}`, { ...small, ...others }); // with no lists at all
    assert.equal(after.status, path === 'a-place/the-barn' ? 301 : 200, path);
    assert.equal(after.status, before.status, path);
    assert.equal(await after.text(), await before.text(), path);
  }
  forget();
  // Files of another format, or none, leave it to the lists
  const old = { ...small['place/b-place/page.json'], format: 0, place: null };
  const text = await (await ask('/place/b-place', { ...published, ...others, 'place/b-place/page.json': old })).text();
  assert.match(text, /<h1>Bryn Castle<\/h1>/);
  const moved = await ask('/place/old-place', { ...published, ...others, ...small });
  assert.equal(moved.headers.get('location'), '/place/a-place');
});

test('security.txt says where to report something, for the next year', async () => {
  const answer = await ask('/.well-known/security.txt');
  assert.match(answer.headers.get('content-type'), /^text\/plain/);
  const text = await answer.text();
  assert.match(text, /^Contact: https:\/\/github\.com\/OpenCommonsUK\/openheritage\/security\/advisories\/new$/m);
  const days = (new Date(text.match(/^Expires: (.+)$/m)[1]) - Date.now()) / 86_400_000;
  assert.ok(days > 300 && days < 366);
});

test('the options in the address of a map make no difference to its page', async () => {
  const files = { 'place/a-place/latest.json': all, 'place/a-place/model/pages.json': page };
  const [plain, winter] = await Promise.all(
    ['/place/a-place/the-barn', '/place/a-place/the-barn?season=winter&year=1908'].map(async (path) =>
      (await ask(path, files)).text(),
    ),
  );
  assert.match(plain, /<link rel="canonical" href="https:\/\/openheritage\.uk\/place\/a-place\/the-barn" \/>/);
  assert.equal(winter, plain);
});

test('what is being made is only on GitHub, which the page about contributing links to', async () => {
  const text = async (path) => (await ask(path, listed)).text();
  assert.match(await text('/place/b-place'), /doesn't have a 3D model yet\. <a href="\/contribute\?place=b-place">Make one</);
  assert.match(await text('/contribute'), /issues\?q=is%3Aissue\+state%3Aopen\+label%3Amaking"/);
  assert.match(await text('/contribute?place=b-place'), /template=making\.yml&#38;title=Making\+Bryn\+Castle&#38;place=https/);
  assert.equal((await ask('/making.json', listed)).status, 404);
});

test('the page about contributing gives an agent the guide, and the page of the place that was chosen', async () => {
  const text = async (path) => (await ask(path, listed)).text();
  const prompt = async (path) => (await text(path)).match(/<code>(.*?)<\/code>/s)[1];
  const guide = 'Follow the guide at https://github.com/OpenCommonsUK/openheritage/blob/main/AGENTS.md';
  const make = `Help me to make a 3D model of Bryn Castle (https://openheritage.uk/place/b-place) for OpenHeritage. ${guide}`;
  assert.equal(await prompt('/contribute'), `Help me to make my first contribution to OpenHeritage. ${guide}`);
  assert.equal(await prompt('/contribute?place=b-place'), make);
  assert.equal(await prompt('/contribute?place=bryn+castle'), make); // by its name
  const improve = await prompt('/contribute?place=a-place');
  assert.match(improve, /^Help me to improve the 3D model of .+ \(https:\/\/openheritage\.uk\/place\/a-place\) in OpenHeritage\. /);
  assert.ok(improve.endsWith(guide));
  const bridge = { id: 'tower-bridge', name: 'Tower Bridge', modelled: true, model_in: { place: 'tower-of-london', thing: 'tower-bridge' } };
  assert.ok(givenToAgents(bridge).includes('/place/tower-bridge, drawn as tower-bridge in tower-of-london) in OpenHeritage.'));
  assert.match(await text('/contribute'), /js\/suggest\.js/);
  assert.match(await text('/contribute?place=nowhere-at-all'), /No places match/);
  assert.doesNotMatch(await text('/contribute?place=%3Cscript%3Ealert(1)'), /<script>alert/);
  assert.match(await text('/'), /href="\/contribute">How to contribute/);
  assert.ok((await text('/place/b-place')).includes('href="/contribute?place=b-place"'));
});
