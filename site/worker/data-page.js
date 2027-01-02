// /data: how to use the data. It is the only description of the published files, so docs/data.md points here.
// Counts and examples come from what is published, and the meaning of each field from the schemas, so they stay right by themselves.
// tests/test_data_page.py asks for every address on it, and checks what it says about Clumber Park.
import common from '../../schemas/common.schema.json' with { type: 'json' };
import listSchema from '../../schemas/places.schema.json' with { type: 'json' };
import published from '../../schemas/published-common.schema.json' with { type: 'json' };
import { versioned } from './files.js';
import { hasOwn, idFrom, listed, otherNames } from './list.js';
import { OPEN_CODE, REPOSITORY as GIT, SITE, about, block, escaped, layout, link, schema } from './layout.js';
import { OPENCOMMONS, inHead } from './schema-org.js';
import { LAST_READ } from './sources.js';

const ODBL = 'https://opendatacommons.org/licenses/odbl/1-0/';
const BROWSE = 'https://browse.files.openheritage.uk/'; // a plain list of what is in the bucket, from a repository of its own
const EXAMPLE = 'clumber-park'; // the place that the examples are from
export const NEEDS = `place/${EXAMPLE}/model/thing/chapel.json`; // what this page reads besides the lists

const count = (n) => n.toLocaleString('en-GB');
const code = (path) => `<a href="${escaped(path)}"><code>${escaped(path)}</code></a>`;
const long = (date) => date.toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' });
// JSON with short lists on one line, as a person would write it.
const pretty = (value) =>
  JSON.stringify(value, null, 2).replace(/\[\n\s+([^[\]{}]*?)\n\s+\]/g, (_, inside) => `[${inside.replace(/\s*\n\s*/g, ' ')}]`);
// Opens a file as a table at flatdata.app, whose icon is in site/public/img/flatdata/.
const ICON = '<img src="/img/flatdata/icon.svg" alt="Flat Data icon" width="16" height="16" />';
const flat = (path, what) =>
  `<a class="flat" href="https://flatdata.app/${new URL(SITE).host}${escaped(path)}" title="Open in Flat Data" aria-label="Open in Flat Data: ${escaped(what)}">${ICON}</a>`;
// Flat Data can't read 3D models, and opens a file about one place, building or organisation at the wrong list.
const FLAT = /\.(csv|geojson)$|\/(organisations|contributors|credits|history)\.json$/;
const files = (rows) =>
  `<ul class="files">\n${rows.map(([what, path, size]) => `<li><b>${what}</b><span class="where">${code(path)}${FLAT.test(path) ? `&nbsp;${flat(path, path)}` : ''}</span>${size ? `<span class="size">${size}</span>` : ''}</li>`).join('\n')}\n</ul>`;
const table = (kind, columns, rows) =>
  `<div class="table-wrap"><table class="${kind}"><thead><tr>${columns.map((c) => `<th scope="col">${c}</th>`).join('')}</tr></thead><tbody>\n${rows.map((cells) => `<tr>${cells.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('\n')}\n</tbody></table></div>`;

// What each field of the list holds: the first sentence of its description. The rest is advice for people who add places.
const FIELDS = {
  ...listSchema.properties.features.items.properties.properties.properties,
  operator: published.$defs.place_facts.properties.operator,
  area: published.$defs.place_facts.properties.area,
};
const meaning = ({ description, $ref }) =>
  (description || common.$defs[$ref.split('/').pop()].description)
    .split(/(?<=\.) (?=[A-Z])/)[0]
    .replace('data/organisations.json', '/organisations.json');

const SCHEMAS = {
  places: '/places.geojson',
  organisations: '/organisations.json',
  nation: '/nation/wales.json',
  county: '/nation/wales/gwynedd.json',
  organisation: '/organisation/cadw.json',
  tags: '/tags.json',
  tag: '/tag/castle.json',
  search: '/search.json?q=castle',
  place: `/place/${EXAMPLE}.json`,
  features: `/place/${EXAMPLE}/buildings.geojson`,
  feature: `/place/${EXAMPLE}/chapel.json`,
  credits: `/place/${EXAMPLE}/credits.json`,
  history: `/place/${EXAMPLE}/history.json`,
  plants: '/plants.json',
  sources: '/sources.json',
};
const SECTIONS = {
  list: 'The list of places',
  place: 'One place',
  building: 'One building, garden or walk',
  models: '3D models',
  code: 'Code to start from',
  mcp: 'Ask with an AI assistant',
  sure: 'How sure we are',
  missing: 'What is missing',
  current: 'How current it is',
  credit: 'Using and crediting it',
  schemas: 'Schemas and changes',
  mistake: 'Report a mistake',
};
const heading = (id) => `<h2 id="${id}">${SECTIONS[id]}</h2>`;

const JAVASCRIPT = `const answer = await fetch('${SITE}/organisation/cadw.json');
const { places } = await answer.json();
const castles = places.filter((place) => place.tags?.includes('castle'));`;
const QUESTIONS = ['Which ruined abbeys are within 20 miles of Whitby?', 'What did Clumber House look like, and how do we know?', 'Show me Tower Bridge in 3D.', 'Find me a small place near Hexham that nobody has drawn yet.'];
const PYTHON = `import geopandas

places = geopandas.read_file("${SITE}/places.geojson")
wales = places[places.country == "Wales"]
wales.plot()`;

// The place whose files are listed: the one that was asked for, or the usual example.
export const chosen = ({ places, byId }, url) =>
  [url.searchParams.get('place'), EXAMPLE].map((id) => byId.get(id)).find((p) => p && hasOwn(p)) || places.find(hasOwn);

// `inside` is the chosen place's own file and `sizes` are how many bytes of its files there are to download, by name.
// `chapel` is the file of one building. Any of them can be missing.
export function dataPage(all, bar, { place, inside, sizes = {}, chapel }) {
  const { places, nations, organisations, published: at } = all;
  const modelled = places.filter((p) => p.modelled);
  const without = (field) => count(places.filter((p) => !p[field]).length);
  const holds = (field) => places.filter((p) => p[field] !== undefined).length;
  const big = (name) => (sizes[name] >= 1e6 ? `${(sizes[name] / 1e6).toFixed(1)} MB` : '');
  const title = 'Data';
  const description = `Download the list of ${count(places.length)} UK heritage places, their buildings and gardens, and 3D models. Free to use, with no key.`;

  const one = places.find((p) => otherNames(p).length && listed(p).length && idFrom(p, 'wikidata')) || places[0];
  const { at: coordinates, modelled: _, words: __, photos: ___, videos: ____, id, ...properties } = one;
  const example = { type: 'Feature', id, geometry: { type: 'Point', coordinates }, properties };
  const facts = chapel?.properties;
  const part = facts && {
    model_url: chapel.model_url,
    id: chapel.id,
    properties: {
      name: facts.name,
      identifiers: facts.identifiers,
      architect: facts.architect,
      start_date: facts.start_date,
      evidence: { heights: facts.evidence?.heights, start_date: facts.evidence?.start_date },
      model: facts.model,
    },
  };

  const chooser = `<form class="choose" action="/data#place">
<label for="which">Show the files for</label>
<select id="which" name="place" autocomplete="off">${modelled.filter(hasOwn).map((p) => `<option value="${p.id}"${p === place ? ' selected' : ''}>${escaped(p.name)}</option>`).join('')}</select>
<noscript><button type="submit">Show</button></noscript>
</form>`;

  const reference = `${heading('list')}
<p>One line for each place. Open the spreadsheet in Excel, Numbers or Google Sheets, or the map file in QGIS. To look at a file here and now, choose the ${ICON} beside it. It opens as a table in ${link('https://flatdata.app/', 'Flat Data')}, where you can search, sort and filter it, and see its places on a map.</p>
${files([
  ['Every place, as a spreadsheet', '/places.csv'],
  ['Every place, for maps', '/places.geojson'],
  ['Who looks after them', '/organisations.json'],
  ['Who has contributed', '/contributors.json'],
])}
<p>If you only want some of them:</p>
<dl class="facts">
<dt>A nation</dt><dd>${nations.map((n) => `${link(`/nation/${n.id}.json`, n.name)}&nbsp;${flat(`/nation/${n.id}.json`, n.name)} (${count(n.places)})`).join(', ')}</dd>
<dt>A county</dt><dd>${code('/nation/england/nottinghamshire.json')}. The file of each nation lists its <code>counties</code>, which are the areas that councils cover.</dd>
<dt>An organisation</dt><dd>${code('/organisation/cadw.json')}. ${code('/organisations.json')} lists every organisation, with how many places it looks after.</dd>
<dt>A tag</dt><dd>${code('/tag/castle.json')}. ${code('/tags.json')} lists every tag, with how many places have it.</dd>
<dt>A search</dt><dd>${code('/search.json?q=castle')} gives 100 places at a time, and 100 of the buildings, gardens and walks inside places. <code>next</code> is the address of the next ones. <code>/search.json?q=castles+near+york</code> gives the nearest first, and a postcode works too.</dd>
</dl>
<p>This is one place from the map file:</p>
${block(pretty(example))}
<details><summary>All ${Object.keys(FIELDS).length} fields, and how many of the ${count(places.length)} places have each</summary>
${table(
  'fields',
  ['Field', 'What it holds', 'Places'],
  Object.entries(FIELDS)
    .map(([name, field]) => [name, field, holds(name)])
    .sort((a, b) => b[2] - a[2])
    .map(([name, field, n]) => [`<code>${name}</code>`, escaped(meaning(field)), count(n)]),
)}
<p>In the spreadsheet, a cell with several answers has semicolons between them, and <code>identifiers</code> is three columns: <code>listing</code>, <code>wikidata</code> and <code>osm</code>. The numbers in <code>area</code> are the columns <code>area_site</code>, <code>area_building</code> and <code>area_model</code>.</p></details>

${heading('place')}
<p>Add <code>.json</code> to the address of a place, building, garden, walk, nation, county, organisation or tag to get its data. ${link('/place/chirk-castle', 'Chirk Castle')} is at ${code('/place/chirk-castle.json')}.</p>
<p>For nearly every place in England, <code>laser_survey</code> in that file has the addresses of our copy of the open laser survey (lidar) of it and what is around it, as heights and as points.</p>
${
  place
    ? `<p>A place with a 3D model has more files.</p>
${chooser}
${files([
  ['The place, and links to everything in it', `/place/${place.id}.json`],
  ...Object.entries(inside?.files || {}).map(([name, { title }]) => [escaped(title), `/place/${place.id}/${name}`, big(name)]),
])}
<p class="muted small">Sizes are given for big downloads. Plants are many times bigger once opened.</p>
<p>Each plant has a <code>kind</code>, such as <code>oak</code>. ${code('/plants.json')} lists every kind, with its botanical name and its ids in the <a href="https://www.catalogueoflife.org">Catalogue of Life</a>, which <a href="https://www.gbif.org">GBIF</a> uses too, and Wikidata.</p>`
    : ''
}

${heading('building')}
<p>Each building, garden and walk has a page and a file of its own, with its sources and photo credits included.</p>
${files([
  ['A building', `/place/${EXAMPLE}/chapel.json`],
  ['A building that has gone', `/place/${EXAMPLE}/former-clumber-house.json`],
  ['A garden', `/place/${EXAMPLE}/walled-garden.json`],
  ['A walk', `/place/${EXAMPLE}/walk/history-walk.json`],
])}
${part ? `<p>Part of what the chapel's file says:</p>\n${block(pretty(part))}` : ''}
<ul>
<li><b>Positions</b> are longitude, then latitude. Heights are in metres, and <code>ele</code> is metres above sea level.</li>
<li><b>Dates</b> are in the <a href="https://www.loc.gov/standards/datetime/">Extended Date/Time Format</a>, such as <code>1886/1889</code>, or <code>1765~</code> for about 1765.</li>
<li><b>Outlines</b> of buildings with a model are the model seen from above. The rest come from OpenStreetMap or a laser survey.</li>
<li><b>Walks</b> give the <code>distance</code> you walk in kilometres. <code>mapped_distance</code> is the length of the line, which can be shorter.</li>
<li><b>Anything not explained in the schema</b> is an <a href="https://wiki.openstreetmap.org/wiki/Map_features">OpenStreetMap tag</a>.</li>
</ul>

${heading('models')}
<p>Models are glTF 2.0 files (<code>.glb</code>), which open in Blender and most other 3D programs. Each file has all the buildings of one place.</p>
<ul>
<li><b>The address</b> is <code>model_url</code> in the JSON of a place or a building. Buildings that have gone are in a file of their own, which is <code>former_model_url</code> in the place's JSON.</li>
<li><b>Scans by other people</b> are in another file, which is <code>scans_url</code>, because each keeps its own licence. The credit is in the <code>copyright</code> of its node.</li>
<li><b>Sizes</b> are in metres, and up is <code>y</code>.</li>
<li><b>The area</b> that a place's model covers is <code>model</code> under <code>area</code> in the place's JSON, in square metres. It is the whole rectangle on the map, with any sea or town in it, and not the size of the place itself.</li>
<li><b>Each building</b> is a node of its own. Its name is the <code>model</code> of the same building in its own JSON, under <code>properties</code>, and in <code>buildings.geojson</code>.</li>
<li><b>One building by itself</b> is at its own address with <code>.glb</code> after it, such as ${code(`/place/${EXAMPLE}/chapel.glb`)}.</li>
<li><b>To put one on a map</b>, use <code>crs</code> and <code>origin</code> in the file's <code>asset.extras</code>. A node is <code>x</code> metres east of the origin and <code>z</code> metres south of it.</li>
</ul>
<p>The ground isn't in these files yet. The map draws it from files of its own, which can change without notice.</p>
<p>To look through all the published files, folder by folder, go to <a href="${BROWSE}">browse.files.openheritage.uk</a>.</p>

${heading('code')}
<p>Castles looked after by Cadw, in JavaScript. It works from any website:</p>
${block(JAVASCRIPT, true)}
<p>A map of every place in Wales, in Python:</p>
${block(PYTHON, true)}

${heading('mcp')}
<p>An assistant such as Claude or ChatGPT can look things up here while you talk to it. Give it the address of our ${link('https://modelcontextprotocol.io', 'MCP')} server:</p>
${block(`${SITE}/mcp`, 'wrap')}
<ul>
<li><b>Claude:</b> add it as a ${link('https://support.claude.com/en/articles/11175166-get-started-with-custom-connectors-using-remote-mcp', 'custom connector')}.</li>
<li><b>ChatGPT:</b> add it as a ${link('https://developers.openai.com/api/docs/guides/custom-mcp-server', 'custom MCP server')}, with no authentication.</li>
<li><b>Claude Code:</b> <code>claude mcp add --transport http openheritage ${SITE}/mcp</code></li>
<li><b>Codex:</b> <code>codex mcp add openheritage --url ${SITE}/mcp</code></li>
<li><b>Anything else</b> that takes the address of a remote MCP server works too. There is nothing to sign in to.</li>
</ul>
<p>Then ask something:</p>
<ul>
${QUESTIONS.map((words) => `<li>“${words}”</li>`).join('\n')}
</ul>
<p>It can only read. If you find a mistake, it can fill in our form on GitHub for you to check and send. Some assistants can show a map or a building in 3D in the chat. ${code('/mcp/guide.md')} is what we tell them about the data.</p>

${heading('sure')}
<p>Every named building and garden says how each thing about it is known, in <code>evidence</code>:</p>
${table(
  'basis',
  ['Word', 'What it means', 'For example'],
  [
    ['measured', 'By a survey', `The height of ${link(`/place/${EXAMPLE}/chapel`, 'Clumber chapel')}`],
    ['recorded', 'A list, a book or a map says so', 'When the chapel was built'],
    [
      'photographs',
      'Worked out from pictures',
      `The colour of ${link(`/place/${EXAMPLE}/former-clumber-house`, 'Clumber House')}`,
    ],
    ['typical', 'Usual for its kind and date', `The windows of ${link(`/place/${EXAMPLE}/south-lodge`, 'South Lodge')}`],
    ['guess', 'Nothing says so', 'The height of Clumber House, which is no longer there'],
  ].map(([word, ...rest]) => [`<code>${word}</code>`, ...rest]),
)}
<p>Where sources disagree, <code>others</code> has the other answers. <code>guessed</code> is a short list of what not to rely on.</p>
<p>Trees and plants say it in <code>known</code>, and the top of their file explains each answer. Most trees are where a survey found them, but few have a kind that anyone recorded.</p>

${heading('missing')}
<ul>
<li><b>3D models:</b> only ${count(modelled.length)} of ${count(places.length)} places have one.</li>
<li><b>Other owners:</b> the list has places looked after by ${organisations.length} organisations. Private homes aren't in it, and most council sites aren't yet.</li>
<li><b>Age:</b> ${without('period')} places don't have a <code>period</code>, mostly coast and countryside. The rest are broad, and not all have been checked.</li>
<li><b>Size:</b> ${count(places.filter((p) => p.area?.building).length)} places say how much ground their main building covers, in square metres. ${count(places.filter((p) => p.area?.site).length)} say how much ground is inside their official boundary, as a scheduled monument or a registered park or garden, which can be more or less than visitors see. The rest have no boundary that we could match, or several.</li>
<li><b>Position:</b> ${count(holds('location_accuracy'))} are marked as approximate.</li>
<li><b>Official list numbers:</b> ${count(places.filter((p) => !listed(p).length).length)} places don't have one. That means we haven't matched it, not that the place isn't protected.</li>
<li><b>Opening times and prices</b> aren't included. Check the place's own website.</li>
</ul>

${heading('current')}
<p>${at ? `The files were last published on ${long(at)}. ` : ''}The sources of the list were last read in ${LAST_READ}. There is no set date for reading them again.</p>
<p>A correction is published soon after it is accepted, and downloads can be up to an hour behind. To see every change, or get an earlier version, look at <a href="${GIT}/commits/main/data/places.geojson">the list on GitHub</a>.</p>

${heading('credit')}
<p>The data is under the ${link(ODBL, 'Open Database License')}. You can use it for anything if you credit it. If you publish an improved version of the data, use the same licence.</p>
<p>Put this where people can see it, with the link:</p>
${block(all.terms.attribution, 'wrap')}
<p>In a paper or report, add the date you downloaded it:</p>
${block(`OpenHeritage contributors${at ? ` (${at.getUTCFullYear()})` : ''}. UK heritage places [data set]. OpenCommons. ${SITE}/data`, 'wrap')}
<p>If you use the files of one place, link to that place's sources instead, such as ${code(`/place/${EXAMPLE}/sources`)}. Every file has the right words in <code>attribution</code>.</p>
<p>Photographs and videos aren't part of the data. Each has its own licence and credit, in <code>credits.json</code>, or in the place's own file if it has no model yet. The organisations' logos belong to them.</p>
<p>${OPEN_CODE}</p>
<p>${link('/sources', 'Sources')} says where the data came from.</p>

${heading('schemas')}
<p>Every JSON file links to a <a href="https://json-schema.org">JSON Schema</a> that says what each of its fields can hold. The link is in <code>$schema</code> at the top of the file, and in the <code>Link</code> header.</p>
<p>${code('/openapi.json')} describes every address here in one file, for programs that read <a href="https://www.openapis.org">OpenAPI</a>. They can write the code to ask for the data, or let an AI agent use it.</p>
<p>New fields may be added, and while the site is in beta, existing ones might change slightly. If a place's id changes, its old address goes on to the new one.</p>
<p>In December 2026, <code>identifiers</code> took the place of <code>listing</code>, <code>wikidata</code> and <code>osm</code> in the facts about each place, building, garden and walk, and of <code>openmap_local</code> in those about buildings. The spreadsheet still has the first three. Organisations got <code>identifiers</code> too, in place of <code>org_ids</code>, <code>wikidata</code> and <code>records</code>.</p>
<details><summary>All ${Object.keys(SCHEMAS).length} schemas</summary>
${table(
  'schemas',
  ['Schema', 'A file that follows it'],
  Object.entries(SCHEMAS).map(([name, path]) => [link(new URL(schema(name)).pathname, name), code(path)]),
)}</details>

${heading('mistake')}
<p>${link('/contribute#correct', 'Contribute')} says how to tell us, how to correct it yourself, and what you can do without a GitHub account.</p>`;

  const main = `<h1>${title}</h1>
<p class="lede">The data on this site is free to download and use, including commercially. There is no key and nothing to sign up for.</p>
<p class="beta">This site is in beta. The URLs and data formats might change slightly.</p>
<div class="ways">
<section><h2>Get the list</h2>
<p>Every place, with where it is, how old it is and who looks after it.</p>
<ul><li><a href="/places.csv">Spreadsheet (CSV)</a>&nbsp;${flat('/places.csv', 'every place')}</li><li><a href="/places.geojson">Map file (GeoJSON)</a></li><li><a href="#list">What is in it</a></li></ul></section>
<section><h2>Check how we know</h2>
<p>What was measured, what was written down and what is a guess.</p>
<ul><li><a href="#sure">How sure we are</a></li><li><a href="#missing">What is missing</a></li><li><a href="#credit">How to credit it</a></li></ul></section>
<section><h2>Build something</h2>
<p>JSON, GeoJSON and 3D models, each at an address of its own.</p>
<ul><li><a href="#place">Files for each place</a></li><li><a href="#models">3D models</a></li><li><a href="#code">Code to start from</a></li><li><a href="#mcp">Ask with an AI assistant (MCP)</a></li><li><a href="${BROWSE}">Browse all the files</a></li><li><a href="/openapi.json">OpenAPI definition</a></li></ul></section>
</div>
<div class="with-contents">
<aside><nav aria-labelledby="contents"><b id="contents">On this page</b><ul>
${Object.entries(SECTIONS)
  .map(([id, words]) => `<li><a href="#${id}">${words}</a></li>`)
  .join('\n')}
</ul></nav></aside>
<div class="reference">
${reference}
</div>
</div>
<script type="module" src="${versioned('/js/data.js')}"></script>`;

  const download = (path, encodingFormat) => ({ '@type': 'DataDownload', contentUrl: SITE + path, encodingFormat });
  const dataset = {
    '@type': 'Dataset',
    '@id': `${SITE}/data#places`,
    name: 'UK heritage places',
    description: `${count(places.length)} heritage places in the UK, with where each one is, how old it is, who looks after it and its official list numbers.`,
    url: `${SITE}/data`,
    license: ODBL,
    creditText: all.terms.attribution,
    isAccessibleForFree: true,
    ...(at && { dateModified: at.toISOString().slice(0, 10) }),
    creator: OPENCOMMONS,
    distribution: [download('/places.csv', 'text/csv'), download('/places.geojson', 'application/geo+json')],
  };
  const head = `${about('/data', title, description)}
<link rel="service-desc" type="application/json" href="/openapi.json" title="OpenAPI" />
${inHead(dataset)}`;
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}
