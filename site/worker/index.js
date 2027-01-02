import { BUILT } from '../../build/site-version.js';
import { building } from './building.js';
import { csv } from './csv.js';
import { contribute } from './contribute.js';
import { agents, contributors, maker } from './contributors.js';
import * as data from './data.js';
import { NEEDS, chosen, dataPage } from './data-page.js';
import { keptFile, siteFile, versioned } from './files.js';
import { history } from './history.js';
import { REPOSITORY, SITE, about, escaped, inScript, photoOf, position, schema, shared, videoOf } from './layout.js';
import { aboutModel, alone, inside, itself } from './inside.js';
import { addGrades } from '../public/js/guide.js';
import { SHOWN, hasOwn, lists, within } from './list.js';
import { mcp } from './mcp/index.js';
import { openapi } from './openapi.js';
import * as pages from './pages.js';
import { listsOf } from './place-file.js';
import { DATA, current, placeFacts, read } from './published.js';
import { pagesSitemap, placeSitemap, sitemapIndex } from './sitemap.js';
import { withCreators, withPlace } from './schema-org.js';
import { nearest, partsOf } from './search.js';
import { cropped, smallMap } from './small-map.js';
import { listSources, listSourcesData, sources } from './sources.js';
import { upload } from './upload.js';

// Answers for openheritage.uk. Files in site/public/ are served without this, except for site/public/index.html, which is the 3D map.
const BAR = 'https://opencommons.uk/shared/bar'; // links to the other OpenCommons sites, which every one of them shows
const UNNAMED = /^([nwr]\d+|os-\d+-\d+)$/; // anything else on the map can be opened by its OpenStreetMap id, or ours
const HOUR = 'public, max-age=3600';
const PICKED = 4; // places with a model on the front page
const MINUTES = 'public, max-age=300'; // pages made from the lists
const PAGES = new Set(
  '/ /search /search.json /suggestions.json /places /places/pictures.json /places.svg /places.csv /places/3d /data /contribute /contributors /contributors/agents /sources /sources.json /tags /tags.json /organisations /nations'.split(
    ' ',
  ),
);
const LISTS = { '/places.geojson': 'places', '/organisations.json': 'organisations', '/plants.json': 'plants', '/contributors.json': 'contributors' }; // and the schema of each
// Every JSON answer names its schema twice: in its own `$schema`, and in this header, which is what JSON Schema recommends.
const describedBy = (address) => `<${address}>; rel="describedby"; type="application/schema+json"`;

// Sent with every answer. The files in site/public/ that are served without this get the same ones from site/public/_headers.
const SAFETY = {
  'content-security-policy': "frame-ancestors 'self'", // only our own pages can show ours in a frame
  'x-frame-options': 'SAMEORIGIN', // the same, for old browsers
  'x-content-type-options': 'nosniff',
  'permissions-policy': 'camera=(), microphone=(), geolocation=(self)', // only the map asks where somebody is, and only when they press Near me
  'cross-origin-opener-policy': 'same-origin',
};

export default {
  async fetch(request, env) {
    const answer = await respond(request, env);
    for (const [name, value] of Object.entries(SAFETY)) answer.headers.set(name, value);
    return answer;
  },
};

async function respond(request, env) {
  const url = new URL(request.url);
  const taken = request.method === 'PUT' && (await upload(request, env, url));
  if (taken) return taken;
  const spoken = await mcp(request, env, url, (path) => respond(new Request(SITE + path), env));
  if (spoken) return spoken;
  if (request.method !== 'GET' && request.method !== 'HEAD')
    return new Response('Method not allowed', { status: 405, headers: { allow: 'GET, HEAD' } });
  if (url.pathname.startsWith('/v/')) {
    const kept = keptFile(url);
    return kept ? stored(request, env, kept) : (await siteFile(request, env, url)) || missing(env, url);
  }
  if (url.pathname === '/.well-known/security.txt') return securityTxt();
  if (url.pathname === '/openapi.json')
    return Response.json(openapi(), { headers: { 'cache-control': MINUTES, 'access-control-allow-origin': '*' } });
  if (Object.hasOwn(LISTS, url.pathname))
    return stored(request, env, url.pathname.slice(1), HOUR, LISTS[url.pathname]);
  if (/^\/schema\/(repository\/)?[a-z-]+\.json$/.test(url.pathname)) return stored(request, env, url.pathname.slice(1), HOUR);
  const [, slug, rest] = url.pathname.match(/^\/place\/([a-z0-9-]+)(\.json|\/.*)?$/) || [];
  if (!slug) return listed(request, env, url);
  const latest = await current(env, slug);
  const photo = rest?.match(/^\/photo\/([A-Za-z0-9-]+)\.webp$/)?.[1];
  if (photo) return stored(request, env, photoOf(slug, photo).slice(1), HOUR); // a place can have some before it has a model
  const video = rest?.match(/^\/video\/([A-Za-z0-9-]+\.web[mp])$/)?.[1];
  if (video && !env.FILES) return stored(request, env, videoOf(slug, video).slice(1)); // as for the map's files, below
  if (!latest) {
    const all = await listsOf(env, slug);
    const place = all?.byId.get(slug); // it has no model yet, so all there is to show is what the list says
    const now = !place && (await read(env, 'renamed.json'))?.[slug];
    if (now && all?.byId.has(now)) return moved(url, `/place/${now}${rest || ''}`, 301);
    if (rest === '/') return moved(url, `/place/${slug}`, 301);
    const album = /^\/photos(\.json)?$/.test(rest);
    if (!place || (rest && rest !== '.json' && !album)) return missing(env, url);
    if (rest === '/photos.json') return moved(url, `/place/${slug}.json`, 301); // which has the photos too
    if (rest === '.json') return json(await placeFacts(env, slug));
    const { place: home, thing } = place.model_in || {}; // it can be drawn in the model of another place
    const there = home && (await current(env, home));
    if (album && (there || place.photos.length <= SHOWN)) return moved(url, `/place/${slug}`, 301); // they are all there
    if (album) return words(pages.photos(all, await bar(), place, env.FILES));
    if (there) {
      const both = await listsOf(env, slug, home);
      const answer = await page(request, env, both, home, there, thing, both?.byId.get(slug) || place);
      if (answer) return answer;
    }
    return words(pages.facts(all, await bar(), place, await thumbnails(env, url, all, around(all, place))));
  }
  if (rest?.endsWith('/')) return moved(url, url.pathname.replace(/\/+$/, ''), 301);
  // The map gets its own files from files.openheritage.uk. `npm run dev` has a bucket of its own, so they come from here.
  if (!env.FILES && /^\/(model|landscape|photo)\/./.test(rest)) return stored(request, env, url.pathname.slice(1));
  if (!rest) return page(request, env, await listsOf(env, slug), slug, latest);
  if (rest === '.json') {
    const about = await placeFacts(env, slug, latest);
    return about ? json(about, HOUR) : missing(env, url);
  }
  const name = rest.slice(1);
  // Where every photo was before it had a model. Now the map shows some, and the page of sources lists them all.
  if (name === 'photos') return moved(url, `/place/${slug}/sources`, 301);
  if (name === 'history') {
    const changes = latest.history && (await read(env, `${latest.history}/history.json`));
    if (!changes) return missing(env, url);
    const [links, all] = await Promise.all([bar(), listsOf(env, slug)]);
    return words(history(changes, links, shared(all, env.FILES, [slug, changes.place.name])));
  }
  if (/^(walk\/)?[a-z0-9-]+$/.test(name)) {
    const all = await listsOf(env, slug);
    const place = all?.elsewhere.get(`${slug}/${name}`); // a place in the list, which has one address
    return place ? moved(url, `/place/${place.id}`, 301) : page(request, env, all, slug, latest, name);
  }
  if (Object.hasOwn(DATA, name)) return stored(request, env, `${latest[DATA[name]]}/${name}`, HOUR, schemaOf(name));
  // Every page has its data at the same address with .json after it.
  if (name === 'sources.json') return stored(request, env, `${latest.model}/credits.json`, HOUR, 'credits');
  if (/^walk\/[a-z0-9-]+\.json$/.test(name)) return stored(request, env, `${latest.landscape}/${name}`, HOUR, 'feature');
  const [, alone] = name.match(/^([a-z0-9-]+)\.glb$/) || [];
  if (alone) {
    const thing = await read(env, `${latest.model}/thing/${alone}.json`);
    const model = thing && (await building(env, latest.model, thing));
    if (!model) return missing(env, url);
    const headers = { 'content-type': 'model/gltf-binary', 'content-encoding': 'gzip', 'cache-control': HOUR, 'access-control-allow-origin': '*' };
    return new Response(new Blob([model]).stream().pipeThrough(new CompressionStream('gzip')), { headers, encodeBody: 'manual' });
  }
  if (/^[a-z0-9-]+\.json$/.test(name)) return stored(request, env, `${latest.model}/thing/${name}`, HOUR, 'feature');
  return missing(env, url);
}

// https://securitytxt.org. It has to say when it runs out, so each deploy gives it another year.
function securityTxt() {
  const expires = new Date(BUILT);
  expires.setUTCDate(expires.getUTCDate() + 364);
  const lines = {
    Contact: `${REPOSITORY}/security/advisories/new`,
    Expires: expires.toISOString(),
    'Preferred-Languages': 'en',
    Canonical: `${SITE}/.well-known/security.txt`,
    Policy: `${REPOSITORY}/blob/main/SECURITY.md`,
  };
  const text = Object.entries(lines).map(([name, value]) => `${name}: ${value}\n`);
  return new Response(text.join(''), { headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': MINUTES } });
}

// The front page, and everything else that is made from the lists of places and organisations.
async function listed(request, env, url) {
  const path = url.pathname;
  // The map was at /place for a morning, and /places sent people there. A browser that remembers that would go round and
  // round, so this is an address that it hasn't seen. site/public/js/places.js tidies it.
  if (path === '/place')
    return new Response(null, {
      status: 301,
      headers: { location: `/places${url.search ? `${url.search}&` : '?'}`, 'cache-control': MINUTES },
    });
  if (/^\/[^/].*\/$/.test(path)) return moved(url, path.replace(/\/+$/, ''), 301);
  if (path === '/tag/river-or-lake') return moved(url, '/tags', 301); // two tags since January 2027, "river" and "lake"
  if (/^\/sitemap(-[a-z0-9-]+)?\.xml$/.test(path)) return sitemap(env, url);
  const [, county, inCounty] = path.match(/^\/nation\/([a-z0-9-]+\/[a-z0-9-]+)(\.json)?$/) || [];
  const [, kind, id, ending] = county
    ? [path, 'county', county, inCounty]
    : path.match(/^\/(nation|organisation|tag)\/([a-z0-9-]+)(\.json)?$/) || [];
  if (!kind && !PAGES.has(path)) return missing(env, url);
  const all = await lists(env);
  if (!all) return missing(env, url);
  if (path === '/places.svg') {
    const shown = within(all.places, url.searchParams); // ?organisation=, ?nation= and ?county=, as on the map itself
    const map = shown.length && shown.length < all.places.length ? smallMap(shown, cropped(shown)) : smallMap(all.places);
    return new Response(map, { headers: { 'content-type': 'image/svg+xml', 'cache-control': MINUTES } });
  }
  if (path === '/places.csv')
    return new Response(csv(all), {
      headers: {
        'content-type': 'text/csv; charset=utf-8',
        'content-disposition': 'attachment; filename="openheritage-places.csv"',
        'cache-control': MINUTES,
        'access-control-allow-origin': '*',
      },
    });
  if (path === '/search.json') return json(await data.results(all, url));
  // These two are for our own pages, so they have no schema
  if (path === '/suggestions.json') return Response.json(data.suggestions(all, url), { headers: { 'cache-control': MINUTES } });
  if (path === '/places/pictures.json')
    return Response.json(pages.picturesOf(all, await thumbnails(env, url, all)), { headers: { 'cache-control': MINUTES } });
  if (path === '/sources.json') return json(listSourcesData(all));
  if (path === '/tags.json') return json(data.everyTag(all));
  if (ending) {
    const found = data.group(all, kind, id);
    return found ? json(found) : missing(env, url);
  }
  const links = await bar();
  if (path === '/') {
    const picked = pick(all.places.filter((p) => p.modelled));
    return words(pages.home(all, links, picked, await pictured(env, url, picked)));
  }
  if (path === '/search') return words(await pages.results(all, links, url, await thumbnails(env, url, all)));
  if (path === '/places') return everywhere(request, env, all, links, url);
  if (path === '/places/3d') return words(pages.inThreeD(all, links, url, await thumbnails(env, url, all)));
  if (path === '/contribute') return words(contribute(all, links, url));
  if (path === '/contributors') {
    const people = await read(env, 'contributors.json');
    return people ? words(contributors(people, links)) : missing(env, url);
  }
  if (path === '/contributors/agents') {
    const people = await read(env, 'contributors.json');
    return people?.agents ? words(agents(people, links)) : missing(env, url);
  }
  if (path === '/data') return words(dataPage(all, links, await examples(env, chosen(all, url))));
  if (path === '/sources') return words(listSources(links));
  if (path === '/tags') return words(pages.tags(all, links));
  if (path === '/nations') return words(pages.nations(all, links));
  if (path === '/organisations') return words(pages.organisations(all, links, url));
  const page = pages.group(all, links, url, kind, id, await thumbnails(env, url, all));
  return page ? words(page) : missing(env, url);
}

// What the page about the data shows of a place: its own file, how big the others are to download, and one building.
async function examples(env, place) {
  if (!place) return {};
  const latest = await current(env, place.id);
  const [inside, chapel] = await Promise.all([latest && read(env, `${latest.model}/place.json`), read(env, NEEDS)]);
  const names = Object.keys(inside?.files || {}).filter((name) => Object.hasOwn(DATA, name));
  const found = await Promise.all(names.map((name) => env.BUILDS.head(`${latest[DATA[name]]}/${name}`)));
  return { place, inside, chapel, sizes: Object.fromEntries(names.map((name, i) => [name, found[i]?.size])) };
}

async function sitemap(env, url) {
  const all = await lists(env);
  if (!all) return missing(env, url);
  if (url.pathname === '/sitemap.xml') return xml(sitemapIndex(all));
  if (url.pathname === '/sitemap-pages.xml') return xml(pagesSitemap(all));
  const id = url.pathname.match(/^\/sitemap-place-(.+)\.xml$/)?.[1];
  if (!all.byId.has(id) || !hasOwn(all.byId.get(id))) return missing(env, url);
  const latest = await current(env, id);
  return xml(placeSitemap(all, id, latest && (await read(env, `${latest.model}/pages.json`)), !!latest?.history));
}

// The places with a model that also have a picture of it for the front page, in site/public/img/places/.
async function pictured(env, url, places) {
  const ids = places.map((p) => p.id);
  const there = await Promise.all(ids.map((id) => inSite(env, url, `/img/places/${id}.webp`)));
  return new Set(ids.filter((_, i) => there[i]));
}

// What a list needs to show a small picture beside each place that has one.
const thumbnails = async (env, url, all, some) => ({
  pictures: await pictured(env, url, (some?.map(({ one }) => one) || all?.places || []).filter((p) => p.modelled)),
  files: env.FILES,
});

const around = (all, place) => [...partsOf(all, place).map((one) => ({ one })), ...nearest(all, place)];

// A few places at random, in a random order. The front page is kept for five minutes, so that is how often they change.
function pick(places, most = PICKED) {
  const left = [...places];
  return Array.from({ length: Math.min(most, left.length) }, () => left.splice(Math.floor(Math.random() * left.length), 1)[0]);
}

const inSite = async (env, url, path) => (await env.ASSETS.fetch(new Request(new URL(path, url), { method: 'HEAD' }))).ok;

const words = (html) => new Response(html, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': MINUTES } });
const xml = (text) =>
  new Response(text, { headers: { 'content-type': 'application/xml; charset=utf-8', 'cache-control': MINUTES } });
const json = (value, cache = MINUTES) =>
  Response.json(value, {
    headers: { 'cache-control': cache, 'access-control-allow-origin': '*', link: describedBy(value.$schema) },
  });
const schemaOf = (name) =>
  name.endsWith('.geojson') ? 'features' : ['credits.json', 'history.json'].includes(name) ? name.split('.')[0] : null;

// The map's page, with the name and description of the place, or of one thing or walk in it, already there for search engines and
// link previews. The map opens whatever is in the address. `all` is what the lists say, or at least what they say of this place. `own` is the
// place in the list that the thing is, if it is one, whose page this is then. Returns nothing if that isn't in the model that is published.
async function page(request, env, all, slug, latest, id, own) {
  const built = (name) => read(env, `${latest.model}/${name}`);
  // A place that was published before there was a pages.json only has its own page.
  const {
    place,
    things,
    walks,
    sources: credits,
  } = (await built('pages.json')) || { place: await built('page.json'), things: {}, walks: {} };
  const [of, key] = id?.startsWith('walk/') ? [walks, id.slice(5)] : [things, id];
  const thing = id === 'sources' ? credits : key && Object.hasOwn(of, key) ? of[key] : null;
  if (own && !thing) return null;
  if (id && !thing && !UNNAMED.test(id)) return missing(env, new URL(request.url));
  const home = `https://openheritage.uk/place/${slug}`,
    url = own ? `${SITE}/place/${own.id}` : thing ? `${home}/${id}` : home; // what is only known by its OpenStreetMap id counts as part of the place
  const { name, description } = own || thing || place,
    title = thing && !own ? `${name}, ${place.name}` : name;
  const [longitude, latitude] = own?.at || [];
  const geo = own ? { latitude, longitude } : place.schema_org?.['@graph']?.find((one) => one['@id'] === `${home}#place`)?.geo;
  const meta = (attribute, key, content) => `<meta ${attribute}="${key}" content="${escaped(content)}" />`;
  const inList = own || (!thing && all?.byId.get(slug)); // the place in the list that the page is about, if it is about one
  const said = own ? asPlace(thing.schema_org, `${home}/${id}`, url, own) : (thing || place).schema_org;
  const drawing = inList && all.shared[inList.id];
  const image = drawing && !drawing.credit && `${env.FILES || SITE}/place/${inList.id}/share.jpg?v=${drawing.version}`; // of the model, not a photo
  const schema_org = inList ? withPlace(said, all, inList, image) : said;
  const pictures = [own && [own.id, own.name], [`${slug}/${id}`, title], [slug, place.name]].filter(Boolean); // the first that there is
  const head =
    `<link rel="canonical" href="${url}" />` +
    `<link rel="alternate" type="application/json" href="${new URL(url).pathname}.json" title="JSON">` +
    meta('property', 'og:title', title) +
    meta('property', 'og:description', description) +
    meta('property', 'og:url', url) +
    shared(all, env.FILES, ...pictures) +
    ((!thing || own) && geo ? position(geo) : '') +
    (schema_org ? `<script type="application/ld+json">${inScript(withCreators(schema_org))}</script>` : '');
  const headers = new Headers({ 'content-type': 'text/html; charset=utf-8', 'cache-control': 'public, max-age=60' });
  if (id === 'sources') {
    const [page, links] = await Promise.all([built('page.json'), bar()]);
    const version = latest.versions?.photo;
    // The same address that the map uses, so that a browser only gets it once.
    const small = `${env.FILES || ''}/${latest.photo}/thumbs.json${version ? `?v=${version}` : ''}`;
    return new Response(
      sources({
        name: place.name,
        home: `/place/${slug}`,
        title: `${title} - OpenHeritage`,
        description,
        head,
        bar: links,
        page,
        small,
      }),
      {
        headers,
      },
    );
  }
  const others = Object.entries(place.other_names || {}).flatMap(([lang, names]) => names.map((name) => [lang, name]));
  const folders = Object.fromEntries(Object.entries(latest).map(([k, v]) => [k, k === 'versions' ? v : `/${v}`]));
  const links = await bar();
  const tags = all?.byId.get(slug)?.tags; // from the list, because a place's own files don't have them
  const answer = mapWith(env, { title, description, head, bar: links, all, slug, latest: folders })
    .on('#name', { element: (e) => void e.setInnerContent(place.name) })
    .on('#lead', { element: (e) => void e.setInnerContent(place.description) });
  if (others.length) {
    const lines = others.map(([lang, name]) => `<span lang="${escaped(lang)}">${escaped(name)}</span>`).join('');
    answer.on('#names', { element: (e) => void e.removeAttribute('hidden').setInnerContent(lines, { html: true }) });
  }
  if (tags)
    answer.on('#tags', { element: (e) => void e.removeAttribute('hidden').setInnerContent(pages.tagsOnMap(tags), { html: true }) });
  const here = own || (!thing && !id && all?.byId.get(slug)); // these are only on a place's own page
  if (here) {
    const [shown, people] = await Promise.all([
      thumbnails(env, request.url, all, around(all, here)),
      read(env, 'contributors.json'),
    ]);
    const close = pages.nearbyOnMap(all, here, shown);
    for (const [box, says] of [
      ['#videos', pages.videosOnMap(here, env.FILES)],
      ['#nearby', close],
      ['#maker', maker(people, here.id)],
    ])
      answer.on(box, {
        element: (e) => {
          e.setAttribute('data-of', here.id);
          if (says) e.removeAttribute('hidden').setInnerContent(says, { html: true });
        },
      });
  }
  if (thing) {
    const says = own ? itself(`/place/${slug}`, place.name, thing, pages.onMap(all, own)) : alone(`/place/${slug}`, place.name, thing);
    answer
      .on('#home', { element: (e) => void e.setAttribute('hidden', '') })
      .on('#detail', {
        element: (e) => void e.removeAttribute('hidden').setInnerContent(says, { html: true }),
      });
  } else {
    const [about, listed, walks] = await Promise.all([
      built('page.json'),
      read(env, `${latest.landscape}/listed.json`),
      read(env, `${latest.landscape}/walks.json`),
    ]);
    if (about?.guide) {
      addGrades(about.guide, listed || []);
      const to = (id) => `/place/${all?.elsewhere.get(`${slug}/${id}`)?.id || `${slug}/${id}`}`;
      const list = inside(`/place/${slug}`, place.name, about, walks || [], new URL(request.url).searchParams.get('list'), to);
      const model = aboutModel(`/place/${slug}`, !!latest.history);
      answer
        .on('#lists', { element: (e) => void e.setInnerContent(list, { html: true }) })
        .on('#model', { element: (e) => void e.removeAttribute('hidden').setInnerContent(model, { html: true }) });
    }
  }
  return drawn(request, env, answer, headers);
}

// What search engines are told about a thing in a model, when it is a place in the list with an address of its own. It isn't said to be
// in the other place, because it needn't be: Tower Bridge isn't in the Tower of London.
function asPlace(said, from, to, { name, description }) {
  const { '@graph': [webpage, it, ...others] = [], ...rest } = JSON.parse(
    JSON.stringify(said).replaceAll(`"${from}"`, `"${to}"`).replaceAll(`"${from}#`, `"${to}#`),
  );
  if (!it) return null;
  const { breadcrumb: _, ...page } = webpage;
  const { containedInPlace: __, ...facts } = it;
  return { ...rest, '@graph': [{ ...page, name: `${name} - OpenHeritage`, description }, facts, ...others] };
}

// The page of the 3D map, site/public/index.html, with what every address of it needs. `mapWith` says what changes in it, and `drawn` makes
// the answer.
const mapWith = (env, { title, description, head, bar, all, slug, latest }) =>
  new HTMLRewriter()
    .on('title', { element: (e) => void e.setInnerContent(`${title} - OpenHeritage`) })
    .on('meta[name="description"]', { element: (e) => void e.setAttribute('content', description) })
    .on('.skip-link', { element: (e) => void e.after(bar, { html: true }) })
    .on('head', { element: (e) => void e.append(head, { html: true }) })
    // At the bottom, so that a browser has something to show before it gets to this
    .on('script[src$="/main.js"]', { element: (e) => void e.before(settings(env, all, slug, latest), { html: true }) })
    .on('script[src^="/js/"]', { element: (e) => void e.setAttribute('src', versioned(e.getAttribute('src'))) })
    .on('link[href^="/js/"], link[href^="/css/"]', {
      element: (e) => void e.setAttribute('href', versioned(e.getAttribute('href'))),
    });
// What the map needs to know before it starts, as JSON in the page: where the built files are, the folder of each kind for the place that is
// open, and the other places in the list that are drawn in its model, with what they are in it. The map gets the rest of those from
// places.geojson. site/public/js/frame.js reads this, and so do pipeline/opens.py and pipeline/camera.py.
function settings(env, all, slug, latest) {
  const others = [...(all?.elsewhere.values() || [])].filter(({ model_in }) => model_in.place === slug);
  const inside = others.map(({ id, name, model_in: { place, thing } }) => [id, { place, thing, name }]);
  const told = { files: env.FILES || undefined, latest, inside: inside.length ? Object.fromEntries(inside) : undefined };
  return `<script type="application/json" id="settings">${inScript(told)}</script>`;
}
async function drawn(request, env, answer, headers) {
  const map = await env.ASSETS.fetch(new Request(new URL('/', request.url)));
  if (env.FILES) headers.set('link', `<${env.FILES}>; rel=preconnect; crossorigin`);
  return new Response(answer.transform(map).body, { headers });
}

// The same map with every place on it, and none of them open yet.
async function everywhere(request, env, all, bar, url) {
  const modelled = all.places.filter((p) => p.modelled);
  const { title, description, main } = pages.map(all, url, await pictured(env, url, modelled));
  const head =
    about('/places', title, description, '/places.geojson') +
    '<link rel="preload" href="/places.geojson" as="fetch" crossorigin />';
  const answer = mapWith(env, { title, description, head, bar, all })
    .on('#home, #tools', { element: (e) => void e.setAttribute('hidden', '') })
    .on('#every', { element: (e) => void e.removeAttribute('hidden').setInnerContent(main, { html: true }) });
  return drawn(request, env, answer, new Headers({ 'content-type': 'text/html; charset=utf-8', 'cache-control': MINUTES }));
}

// The page works without the bar, so nothing waits long for it.
async function bar() {
  try {
    const answer = await fetch(BAR, { signal: AbortSignal.timeout(3000), cf: { cacheTtlByStatus: { '200-299': 3600 } } });
    return answer.ok ? await answer.text() : '';
  } catch {
    return '';
  }
}

// A file that the pipeline published. It was stored with its own type, encoding and cache-control.
async function stored(request, env, key, cache, follows) {
  const object = await env.BUILDS.get(key, { onlyIf: request.headers });
  if (!object) return missing(env, new URL(request.url));
  const headers = new Headers({ etag: object.httpEtag });
  object.writeHttpMetadata(headers);
  headers.set('access-control-allow-origin', '*');
  if (cache) headers.set('cache-control', cache);
  if (follows) headers.set('link', describedBy(schema(follows)));
  if (!object.body) return new Response(null, { status: 304, headers });
  return new Response(object.body, { headers, encodeBody: headers.has('content-encoding') ? 'manual' : 'automatic' });
}

function moved(url, path, status) {
  return new Response(null, { status, headers: { location: path + url.search, 'cache-control': 'public, max-age=300' } });
}

// Programs that ask for a file get a short answer, and people get a page that helps them to find what they wanted.
async function missing(env, url) {
  if (/\.(geo)?json$/.test(url.pathname))
    return Response.json({ error: 'Not found' }, { status: 404, headers: { 'access-control-allow-origin': '*' } });
  const headers = { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' };
  if (url.pathname.startsWith('/v/') || /\.(?!html?$)[a-z0-9]+$/i.test(url.pathname))
    return new Response('Not found\n', { status: 404, headers });
  const [all, links] = await Promise.all([lists(env), bar()]);
  const picked = pick(all?.places.filter((p) => p.modelled) || [], 2);
  const html = pages.notFound(all, links, url, picked, await thumbnails(env, url, all));
  return new Response(html, { status: 404, headers: { ...headers, 'content-type': 'text/html; charset=utf-8' } });
}
