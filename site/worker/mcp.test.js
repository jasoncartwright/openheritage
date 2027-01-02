// The MCP server at /mcp: what it says in each version of the protocol, and that every tool answers what its schema says.
import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './index.js';
import { building, only } from './building.js';
import { forget } from './list.js';
import { NEW, OLD } from './mcp/rpc.js';
import { tidied, wrong } from './mcp/schema.js';
import { TOOLS } from './mcp/tools.js';
import { VIEWS } from './mcp/views.js';
import { INSTRUCTIONS, PROMPTS, guide } from './mcp/words.js';

// A .glb with two buildings that share a material
function glb() {
  const numbers = Uint8Array.from({ length: 48 }, (_, i) => i);
  const json = {
    asset: { version: '2.0', extras: { crs: 'EPSG:27700' } },
    scenes: [{ nodes: [0, 1] }],
    nodes: [
      { name: 'barn', mesh: 0, translation: [1, 0, 2] },
      { name: 'chapel', mesh: 1, translation: [3, 0, 4] },
    ],
    meshes: [0, 1].map((i) => ({ primitives: [{ attributes: { POSITION: i }, material: 1 - i }] })),
    materials: [{ name: 'stone' }, { name: 'wood' }],
    accessors: [0, 1].map((i) => ({ bufferView: i, count: 2, type: 'VEC3', componentType: 5126 })),
    bufferViews: [0, 1].map((i) => ({ buffer: 0, byteOffset: i * 24, byteLength: 24 })),
    buffers: [{ byteLength: 48 }],
  };
  let words = JSON.stringify(json);
  words = words.padEnd(Math.ceil(words.length / 4) * 4);
  const made = new Uint8Array(28 + words.length + 48);
  const view = new DataView(made.buffer);
  [0x46546c67, 2, made.length, words.length, 0x4e4f534a].forEach((n, i) => view.setUint32(i * 4, n, true));
  made.set(new TextEncoder().encode(words), 20);
  view.setUint32(20 + words.length, 48, true);
  view.setUint32(24 + words.length, 0x004e4942, true);
  made.set(numbers, 28 + words.length);
  return made;
}
const opened = (bytes) => {
  const size = new DataView(bytes.buffer, bytes.byteOffset).getUint32(12, true);
  return { json: JSON.parse(new TextDecoder().decode(bytes.subarray(20, 20 + size))), numbers: [...bytes.subarray(28 + size)] };
};

const SITE = 'https://openheritage.uk';
const TERMS = { licence: 'ODbL', licence_url: 'https://odbl.example/', attribution: 'Us' };
const listed = (id, name, at, more) => ({
  id,
  geometry: { coordinates: at },
  properties: { name, country: 'England', council: 'North Yorkshire', organisations: ['a-trust'], operator: ['A Trust'], description: `About ${name}`, ...more },
});
const thing = (id, name, more = {}, file = 'buildings.glb') => ({
  type: 'Feature',
  id,
  properties: { name, description: `The ${name}`, model: id.replace('former-', ''), evidence: { heights: { basis: 'guess' } }, guessed: ['The roof'], ...more },
  url: `${SITE}/place/a-place/${id}`,
  json_url: `${SITE}/place/a-place/${id}.json`,
  model_url: `${SITE}/place/a-place/${file}`,
  sources: [{ name: 'lidar', title: 'A survey', path: 'https://survey.example/', license: 'OGL-UK-3.0', credit: 'Crown' }],
  photos: [{ id: 'commons-1', title: 'West front', creator: 'Sam', license: 'CC-BY-SA-4.0', url: 'https://commons.example/1' }],
  ...TERMS,
});
const FILES = {
  'places.geojson': {
    ...TERMS,
    features: [
      listed('a-place', 'Old Abbey', [-0.6, 54.48], { json_url: `${SITE}/place/a-place.json`, tags: ['ruin', 'abbey or priory'], websites: ['https://trust.example/abbey'] }),
      listed('b-place', 'New Castle', [-0.7, 54.5], { tags: ['castle'] }),
      listed('c-place', 'Far Castle', [-5, 50.1], { tags: ['castle'], council: 'Cornwall' }),
      listed('d-place', 'The Chapel', [-0.6, 54.48], { json_url: `${SITE}/place/d-place.json`, model_in: { place: 'a-place', thing: 'chapel' } }),
    ],
  },
  'organisations.json': { organisations: [{ id: 'a-trust', name: 'A Trust', places: 4, website: 'https://trust.example/' }] },
  'things.json': {
    'a-place': [
      { id: 'barn', name: 'The Barn', kind: 'barn', at: [-0.6, 54.48], architect: 'Ada Mason' },
      { id: 'former-hall', name: 'The Hall', kind: 'house', former: 'Demolished in 1938', at: [-0.6, 54.48] },
    ],
  },
  'photos.json': { 'b-place': [{ id: 'commons-2', title: 'Gate', creator: 'Jo', license: 'CC0-1.0', url: 'https://commons.example/2' }] },
  'renamed.json': { 'old-place': 'a-place' },
  'place/a-place/latest.json': { model: 'model', landscape: 'landscape', photo: 'photo', history: 'history' },
  'place/a-place/model/place.json': { id: 'a-place', name: 'Old Abbey', files: { 'buildings.glb': { title: 'Buildings', url: `${SITE}/place/a-place/buildings.glb` } }, ...TERMS },
  'place/a-place/model/credits.json': { photos: [{ id: 'commons-1', title: 'West front', creator: 'Sam', license: 'CC-BY-SA-4.0', url: 'https://commons.example/1' }], ...TERMS },
  'place/a-place/photo/thumbs.json': { 'commons-1': 'data:image/webp;base64,AAAA' },
  'place/a-place/history/history.json': { entries: [{ date: '2027-01-01', title: 'Made' }], ...TERMS },
  'place/a-place/model/thing/barn.json': thing('barn', 'The Barn', { kind: 'barn' }),
  'place/a-place/model/thing/chapel.json': thing('chapel', 'The Chapel'),
  'place/a-place/model/thing/former-hall.json': thing('former-hall', 'The Hall', { former: 'Demolished in 1938', today: 'A lawn' }, 'former-buildings.glb'),
  'place/a-place/model/buildings.glb': glb(),
};
const env = {
  FILES: 'https://files.openheritage.uk',
  ASSETS: { fetch: async () => new Response(null, { status: 404 }) },
  BUILDS: {
    head: async (key) => (key in FILES ? { size: 1_500_000 } : null),
    get: async (key) => {
      if (!(key in FILES)) return null;
      const bytes = FILES[key] instanceof Uint8Array ? FILES[key] : new TextEncoder().encode(JSON.stringify(FILES[key]));
      return { httpEtag: '"tag"', body: new Blob([bytes]).stream(), json: async () => structuredClone(FILES[key]), writeHttpMetadata() {} };
    },
  },
};
const ask = (path, options) => worker.fetch(new Request(SITE + path, options), env);
const post = (body, headers) => ask('/mcp', { method: 'POST', headers: { 'content-type': 'application/json', ...headers }, body: typeof body === 'string' ? body : JSON.stringify(body) });
const META = 'io.modelcontextprotocol/';
// One request, as a program that speaks this version sends it
async function call(method, params = {}, version = OLD[0]) {
  const isNew = NEW.includes(version);
  const _meta = { [`${META}protocolVersion`]: version, [`${META}clientInfo`]: { name: 'test', version: '1' }, [`${META}clientCapabilities`]: {} };
  const name = params.name || params.uri;
  const headers = { 'mcp-protocol-version': version, ...(isNew && { 'mcp-method': method, ...(name && { 'mcp-name': name }) }) };
  const answer = await post({ jsonrpc: '2.0', id: 1, method, params: isNew ? { ...params, _meta } : params }, headers);
  return { status: answer.status, ...(await answer.json()) };
}
const use = async (name, given) => (await call('tools/call', { name, arguments: given })).result;
test.beforeEach(forget);
test.before(() => {
  console.log = () => {}; // which tools were used
});

test('a browser at /mcp goes to the page that says how to connect, and programs are told to use POST', async () => {
  const person = await ask('/mcp', { headers: { accept: 'text/html,*/*' } });
  assert.deepEqual([person.status, person.headers.get('location')], [302, '/data#mcp']);
  const program = await ask('/mcp', { headers: { accept: 'text/event-stream' } });
  assert.deepEqual([program.status, program.headers.get('allow')], [405, 'POST, GET, OPTIONS']);
  assert.equal((await ask('/mcp', { method: 'DELETE' })).status, 405);
  const first = await ask('/mcp', { method: 'OPTIONS', headers: { 'access-control-request-headers': 'mcp-method, x-other' } });
  assert.deepEqual([first.status, first.headers.get('access-control-allow-origin')], [204, '*']);
  assert.equal(first.headers.get('access-control-allow-headers'), 'mcp-method, x-other');
});

test('there is nowhere to sign in, and security.txt is still there', async () => {
  for (const path of ['/.well-known/oauth-protected-resource', '/.well-known/oauth-authorization-server/mcp', '/.well-known/openid-configuration']) {
    const answer = await ask(path);
    assert.equal(answer.status, 404);
    assert.ok(await answer.json());
  }
  assert.equal((await ask('/.well-known/security.txt')).status, 200);
});

test('each old version begins with initialize, and gets only the fields that it knows', async () => {
  for (const version of OLD) {
    const { result } = await call('initialize', { protocolVersion: version, capabilities: {}, clientInfo: { name: 'test', version: '1' } }, version);
    assert.equal(result.protocolVersion, version);
    assert.equal(result.instructions, INSTRUCTIONS);
    assert.equal('completions' in result.capabilities, version >= '2025-03-26');
    assert.equal('icons' in result.serverInfo, version >= '2025-11-25');
    const { tools } = (await call('tools/list', {}, version)).result;
    assert.equal(tools.length, TOOLS.length);
    assert.equal(tools.every((tool) => 'outputSchema' in tool), version >= '2025-06-18');
    assert.equal(tools.every((tool) => tool.annotations?.readOnlyHint === true), version >= '2025-03-26');
    const used = (await call('tools/call', { name: 'get_dataset_status' }, version)).result;
    assert.equal('structuredContent' in used, version >= '2025-06-18');
    assert.equal(JSON.parse(used.content[0].text).places, 4);
  }
  const { result } = await call('initialize', { protocolVersion: '1999-01-01', capabilities: {} });
  assert.equal(result.protocolVersion, OLD[0]); // one that we don't know gets our latest
});

test('the new version has no initialize, and every answer says who it is from and how long to keep it', async () => {
  const found = (await call('server/discover', {}, NEW[0])).result;
  assert.deepEqual([found.supportedVersions, found.resultType, found.cacheScope], [NEW, 'complete', 'public']);
  assert.ok(found.ttlMs > 0);
  assert.equal(found._meta[`${META}serverInfo`].name, 'openheritage');
  assert.equal((await call('initialize', {}, NEW[0])).status, 404);
  assert.equal((await call('server/discover')).error.code, -32601);
  const used = (await call('tools/call', { name: 'get_place', arguments: { place: 'a-place' } }, NEW[0])).result;
  assert.equal(used.structuredContent.place.name, 'Old Abbey');
  assert.ok(!('ttlMs' in used));
});

test('messages that are wrong get an answer that says why', async () => {
  const code = async (body, headers) => {
    const answer = await post(body, headers);
    return [answer.status, (await answer.json()).error.code];
  };
  assert.deepEqual(await code('{'), [400, -32700]);
  assert.deepEqual(await code({ id: 1, method: 'ping' }), [400, -32600]);
  assert.deepEqual(await code({ jsonrpc: '2.0', id: 1, method: 'nothing' }), [200, -32601]);
  assert.deepEqual(await code({ jsonrpc: '2.0', id: 1, method: 'toString' }), [200, -32601]);
  assert.deepEqual(await code({ jsonrpc: '2.0', id: 1, method: 'tools/call', params: { name: 'nothing' } }), [200, -32602]);
  assert.equal((await code(`"${'x'.repeat(70_000)}"`))[0], 413);
  assert.equal((await code('{}', { 'content-type': 'text/plain' }))[0], 415);
  const quiet = await post({ jsonrpc: '2.0', method: 'notifications/initialized' });
  assert.deepEqual([quiet.status, await quiet.text()], [202, '']);
  const two = await (await post([{ jsonrpc: '2.0', id: 1, method: 'ping' }, { jsonrpc: '2.0', method: 'notifications/initialized' }])).json();
  assert.deepEqual(two, [{ jsonrpc: '2.0', id: 1, result: {} }]);
});

test('every tool answers what its schema says, and every one is tried here', async () => {
  const tried = {
    search_places: [{}, { query: 'castle', near: '54.48,-0.6' }, { tags: ['ruin'] }, { query: 'nothing like it' }],
    get_place: [{ place: 'a-place' }, { place: 'b-place' }, { place: 'd-place' }],
    search_inside: [{}, { former: true }, { place: 'd-place', query: 'mason' }, { query: 'nothing like it' }],
    get_thing: [{ place: 'a-place', thing: 'former-hall' }, { place: 'd-place' }],
    get_photos: [{ place: 'a-place' }, { place: 'a-place', thing: 'barn' }, { place: 'b-place' }],
    list_filters: ['tags', 'organisations', 'nations', 'counties', 'kinds_of_thing'].map((kind) => ({ kind })),
    get_downloads: [{ place: 'a-place', thing: 'barn' }, { place: 'b-place' }],
    get_history: [{ place: 'a-place' }],
    show_map: [{ places: ['a-place', 'c-place'] }, { tags: ['castle'] }],
    show_in_3d: [{ place: 'a-place', thing: 'former-hall' }, { place: 'd-place' }],
    find_work: [{}, { near: '54.48,-0.6' }],
    how_to_contribute: [{}, { place: 'b-place' }],
    prepare_report: [{ kind: 'fix', place: 'a-place', thing: 'barn', what: 'Too tall' }, { kind: 'add', place: 'Somewhere', what: 'Rare' }, { kind: 'making', place: 'b-place', what: 'The gate' }],
    get_dataset_status: [{}],
    search: [{ query: 'abbey' }],
    fetch: [{ id: 'a-place' }, { id: 'a-place/barn' }],
  };
  assert.deepEqual(Object.keys(tried), TOOLS.map(({ name }) => name));
  for (const { name, output } of TOOLS)
    for (const given of tried[name]) {
      const answer = await use(name, given);
      const which = `${name} ${JSON.stringify(given)}`;
      assert.ok(!answer.isError, `${which}: ${answer.content[0].text}`);
      assert.deepEqual(wrong(answer.structuredContent, { ...output }), [], which);
      assert.deepEqual(JSON.parse(answer.content[0].text), answer.structuredContent);
    }
});

test('a search goes by distance, tags and pages, and says what to do when it finds nothing', async () => {
  const ids = async (given) => (await use('search_places', given)).structuredContent.places.map(({ id }) => id);
  assert.deepEqual(await ids({ tags: 'castle' }), ['c-place', 'b-place']); // one word where a list goes
  assert.deepEqual(await ids({ tags: ['castle'], near: '54.48,-0.6' }), ['b-place']);
  assert.deepEqual(await ids({ tags: ['castle'], has_model: false, county: 'cornwall' }), ['c-place']);
  const first = (await use('search_places', { limit: 3 })).structuredContent;
  assert.equal(first.total, 4);
  const last = (await use('search_places', { limit: 3, cursor: first.next_cursor })).structuredContent;
  assert.deepEqual([last.places.length, last.next_cursor], [1, null]);
  for (const [given, says] of [
    [{ cursor: first.next_cursor, tags: ['castle'] }, /cursor is from another search/],
    [{ query: 'castles near keswick' }, /don't know where "keswick" is.*latitude and longitude/],
    [{ tags: ['casle'] }, /no tag "casle".*list_filters/],
    [{ limit: 51, colour: 'red' }, /limit must be at most 50\. colour isn't something this takes/],
  ]) {
    const answer = await use('search_places', given);
    assert.ok(answer.isError);
    assert.match(answer.content[0].text, says);
  }
});

test('a place is found by its old id, its address or its name, and one that is drawn inside another has its model', async () => {
  for (const place of ['old-place', `${SITE}/place/a-place.json`, 'old abbey']) assert.equal((await use('get_place', { place })).structuredContent.place.id, 'a-place');
  assert.match((await use('get_place', { place: 'old abby' })).content[0].text, /Did you mean a-place/);
  const shown = (await use('show_in_3d', { place: 'd-place' })).structuredContent;
  assert.equal(shown.model_url, `${SITE}/place/a-place/chapel.glb`);
  assert.match((await use('show_in_3d', { place: 'c-place' })).content[0].text, /Nobody has drawn Far Castle/);
});

test('what is gone and what is guessed are never left out', async () => {
  const { structuredContent: hall } = await use('get_thing', { place: 'a-place', thing: 'former-hall' });
  assert.deepEqual([hall.thing.former, hall.today, hall.guessed], ['Demolished in 1938', 'A lawn', ['The roof']]);
  assert.equal((await use('show_in_3d', { place: 'a-place', thing: 'former-hall' })).structuredContent.thing.former, 'Demolished in 1938');
});

test('photographs come with their licences, and some as pictures', async () => {
  const { content, structuredContent } = await use('get_photos', { place: 'a-place' });
  assert.deepEqual(content[1], { type: 'image', data: 'AAAA', mimeType: 'image/webp' });
  assert.match(structuredContent.photos[0].licence, /BY-SA 4\.0/);
  assert.equal((await use('get_photos', { place: 'a-place', pictures: 0 })).content.length, 1);
});

test('a report is only a link to a form, which the person sends', async () => {
  const { url, sent } = (await use('prepare_report', { kind: 'fix', place: 'a-place', thing: 'barn', what: 'Too tall & red' })).structuredContent;
  const form = new URL(url);
  assert.equal(sent, false);
  assert.equal(form.origin + form.pathname, 'https://github.com/OpenCommonsUK/openheritage/issues/new');
  assert.deepEqual([form.searchParams.get('template'), form.searchParams.get('wrong')], ['fix.yml', 'Too tall & red']);
});

test('resources, prompts and the ends of words', async () => {
  const { resources } = (await call('resources/list')).result;
  for (const { uri, mimeType } of resources) assert.equal((await call('resources/read', { uri })).result.contents[0].mimeType, mimeType, uri);
  const read = async (uri) => call('resources/read', { uri });
  assert.equal(JSON.parse((await read(`${SITE}/place/old-place.json`)).result.contents[0].text).name, 'Old Abbey');
  for (const uri of [`${SITE}/place/nowhere.json`, `${SITE}/places.csv`, 'https://example.com/tags.json', 'file:///etc/passwd']) assert.equal((await read(uri)).error.code, -32002, uri);
  for (const { name, arguments: some } of PROMPTS) {
    const given = Object.fromEntries(some.map((one) => [one.name, 'Whitby']));
    assert.match((await call('prompts/get', { name, arguments: given })).result.messages[0].content.text, /Whitby/);
  }
  assert.equal((await call('prompts/get', { name: 'day_out' })).error.code, -32602);
  const ends = async (ref, argument) => (await call('completion/complete', { ref, argument })).result.completion.values;
  assert.deepEqual(await ends({ type: 'ref/prompt', name: 'story_of_a_place' }, { name: 'place', value: 'cas' }), ['c-place', 'b-place']);
  assert.deepEqual(await ends({ type: 'ref/resource', uri: `${SITE}/tag/{tag}.json` }, { name: 'tag', value: 'abb' }), ['abbey-or-priory']);
});

test('the pages for chats are only given to chats, and say where they can reach', async () => {
  const shown = TOOLS.filter(({ view }) => view);
  assert.deepEqual(shown.map(({ view }) => view), VIEWS.map(({ uri }) => uri));
  const { tools } = (await call('tools/list')).result;
  assert.equal(tools.find(({ name }) => name === 'show_map')._meta.ui.resourceUri, VIEWS[0].uri);
  for (const { uri, html } of VIEWS) {
    const [{ _meta }] = (await call('resources/read', { uri })).result.contents;
    const reached = [..._meta.ui.csp.connectDomains, ..._meta.ui.csp.resourceDomains];
    for (const [, origin] of html.matchAll(/(?:src|href)="(https:\/\/[^/"]+)/g)) assert.ok(reached.includes(origin), origin);
  }
});

test('what assistants are told is short enough to be kept, and makes sense if it is cut', () => {
  assert.ok(INSTRUCTIONS.length < 2048);
  assert.match(INSTRUCTIONS.slice(0, 512), /search_places[^]*get_place/);
  for (const { name, description } of TOOLS) assert.ok(description.length <= 1000, name);
  for (const { name } of TOOLS) assert.ok(guide().includes(`\`${name}\``), name);
  for (const words of [INSTRUCTIONS, guide(), JSON.stringify(TOOLS), JSON.stringify(PROMPTS)]) assert.doesNotMatch(words, /—/);
});

test('small mistakes in what a tool is sent are put right', () => {
  const schema = { properties: { n: { type: 'integer', default: 2 }, yes: { type: 'boolean' }, some: { type: 'array' }, word: { type: 'string' } } };
  assert.deepEqual(tidied({ n: '5', yes: 'True', some: 'one', word: 12 }, schema), { n: 5, yes: true, some: ['one'], word: '12' });
  assert.deepEqual(tidied({ n: null, word: ' ' }, schema), { n: 2 });
});

test('one building of a place is a model of its own, with only what it needs', async () => {
  const answer = await ask('/place/a-place/chapel.glb');
  assert.deepEqual([answer.status, answer.headers.get('content-type'), answer.headers.get('access-control-allow-origin')], [200, 'model/gltf-binary', '*']);
  assert.equal(answer.headers.get('content-encoding'), 'gzip');
  const bytes = new Uint8Array(await new Response(answer.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
  const { json, numbers } = opened(bytes);
  assert.deepEqual(json.nodes.map(({ name, translation }) => [name, translation]), [['chapel', [3, 0, 4]]]);
  assert.deepEqual(json.materials, [{ name: 'stone' }]);
  assert.deepEqual(numbers, Array.from({ length: 24 }, (_, i) => i + 24));
  for (const path of ['/place/a-place/nothing.glb', '/place/b-place/gate.glb']) assert.equal((await ask(path)).status, 404);
  assert.equal(await only(new Blob([glb()]).stream(), 'nothing'), null);
  assert.equal(await building(env, 'place/a-place/model', { properties: {} }), null);
});
