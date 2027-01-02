// The pages of words: the front page, search, a nation, a county, an organisation, the tags, a place with no 3D model yet, and the map of them all.
import { licence, referred } from '../public/js/credits.js';
import { onMapOf } from '../public/js/guide.js';
import { COLOURS, OFFERED } from '../public/js/kinds.js';
import { tagId, tagName } from '../public/js/tags.js';
import { versioned } from './files.js';
import { IN, PAGE, SHOWN, belongs, byName, countyOf, findGroup, groupsOf, idFrom, listed, near, otherNames, pathOf, slugOf, written } from './list.js';
import { LOGOS } from './logos.js';
import { OPENCOMMONS, inHead, listPage, photosPage, placePage, wikipedia } from './schema-org.js';
import { nearest, partsOf, search } from './search.js';
import { cropped } from './small-map.js';
import { SITE, about, breadcrumb, escaped, githubLink, jsonLink, layout, link, photoOf, position, searchBox, shared, videoOf } from './layout.js';

const count = (n) => n.toLocaleString('en-GB');
const many = (n) => `${count(n)} ${n === 1 ? 'place' : 'places'}`;
const nationOf = (place) => `/nation/${slugOf(place.country)}`;
// Links to the lists that a place is in: its county and nation, and whoever looks after it.
const countyLink = (place) => place.council && link(`/nation/${countyOf(place)}`, place.council);
const nationLink = (place) => link(nationOf(place), place.country);
const whereLinks = (place) => [countyLink(place), nationLink(place)].filter(Boolean).join(', ');
const whoLinks = (place) => place.organisations.map((id, i) => link(`/organisation/${id}`, place.operator[i])).join(', ');
const placeUrl = (place) => `/place/${place.id}`;
const placeLink = (place) =>
  `<a href="${placeUrl(place)}"${place.modelled ? ' data-no-prefetch' : ''}>${escaped(place.name)}</a>`;
const capital = (text) => text.replace(/^./, (c) => c.toUpperCase());
export const tagLinks = (tags) => tags.map((tag) => link(`/tag/${tagId(tag)}`, tagName(tag))).join(', ');
// The same under the lists of a place with a model, which main.js makes again.
export const tagsOnMap = (tags) => `<h2>More places like this</h2><p>${tagLinks(tags)}</p>`;
const icon = (id) =>
  LOGOS.has(id) ? `<img class="site-icon" src="/img/logos/${id}.svg" alt="" width="20" height="20" loading="lazy" />` : '';
const FEW = 5; // places that an organisation needs before the nations' pages name it
const BADGE = '<span class="badge">3D model</span>';
const TITLE = 'OpenHeritage - UK heritage places in 3D'; // of the front page
const UK = ['england', 'scotland', 'wales', 'northern-ireland'];

// A small 3D box, where a page talks about 3D models.
const CUBE =
  '<svg class="cube" viewBox="0 0 16 16" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.25" stroke-linejoin="round" aria-hidden="true"><path d="M8 1.5 14 4.75v6.5L8 14.5l-6-3.25v-6.5zM2 4.75 8 8l6-3.25M8 8v6.5" /></svg>';
// Beside a link to another website: the logo of whoever's it is, one of our sister sites' icons, or a globe.
const siteIcon = (name) => `<img class="site-icon" src="/img/sites/${name}.svg" alt="" width="20" height="20" />`;

const inOthers = (place) =>
  otherNames(place)
    .map(([lang, name]) => `<span lang="${escaped(lang)}">${escaped(name)}</span>`)
    .join(', ');

// The picture of a place's model, small enough for a list. small-pictures.mjs makes them.
const smallPicture = (place) => `/img/places/small/${place.id}.webp`;
const creditOf = (photo) => `Photo: ${photo.creator}, ${licence(photo.license, (_, name) => name)[0]}`;
// A small picture of a place in a list: its model, or its first photo, whose credit is also on the place's own page. Some have neither.
// `shown` says which places have a picture of their model, in `pictures`, and where the photos come from, in `files`.
const pictureOf = (place, { pictures, files = '' }) => {
  if (pictures.has(place.id)) return [smallPicture(place), ''];
  const [photo] = place.photos;
  if (!photo) return [];
  return [files + photoOf(place.id, `${photo.id}-small`), ` title="${escaped(creditOf(photo))}"`];
};
// The same for every place that has one, as [address, credit], for the list and the pop-ups of the map.
export const picturesOf = (all, shown) =>
  Object.fromEntries(
    all.places.flatMap((place) => {
      const [src] = pictureOf(place, shown);
      return src ? [[place.id, shown.pictures.has(place.id) ? [src] : [src, creditOf(place.photos[0])]]] : [];
    }),
  );
const thumbnail = (place, shown) => {
  const [src, credit] = pictureOf(place, shown);
  if (!src) return '';
  return `<a class="thumbnail" href="${placeUrl(place)}"${place.modelled ? ' data-no-prefetch' : ''}${credit} tabindex="-1" aria-hidden="true"><img src="${src}" alt="" width="112" height="75" loading="lazy" /></a>`;
};

const NO_PICTURE = '<span class="thumbnail"></span>'; // keeps the names in line where other places in the list have one

// `without` has the kinds of list that the whole page is about, so they aren't said again for each place. `fact` says what they are sorted by,
// such as how old each one is.
const row = (place, picture, without, fact, away) => {
  const names = inOthers(place);
  const where = without.includes('county') ? '' : without.includes('nation') ? countyLink(place) : whereLinks(place);
  const said = [
    away,
    fact?.(place),
    where,
    !without.includes('organisation') && whoLinks(place),
  ];
  const beside = (names && ` <span class="muted">${names}</span>`) + (place.modelled && !without.includes('3d') ? ` ${BADGE}` : '');
  return `<li>${picture}
  ${entry(placeLink(place), place.description, said, belonging(place), beside)}
</li>`;
};
// "On the Conwy Castle map" or "Part of Windsor Castle", which is said wherever a place is in a list. `attributes` are for the link.
const belonging = (place, attributes) => (belongs.has(place) ? linkIn(belongs.get(place), attributes) : '');
const linkIn = ({ place: bigger, words }, attributes = ' data-no-prefetch') => {
  const [before, name, after] = words.map(escaped);
  return `${before}<a href="${placeUrl(bigger)}"${bigger.modelled ? attributes : ''}>${name}</a>${after}`;
};
// The words of anything in a list, in the one order that every list has: its name, what it is, the facts, and whose map it is on.
// All but the description are HTML already.
const entry = (name, description, facts, whole, beside = '') => {
  const said = facts.filter(Boolean).map((one) => `<span>${one}</span>`).join('');
  return `<div><b>${name}</b>${beside}${description && `<p>${escaped(description)}</p>`}${said && `<p class="muted said">${said}</p>`}${whole && `<p class="muted whole">${whole}</p>`}</div>`;
};
const far = (miles) => (miles < 0.1 ? 'Here' : `${miles < 9.95 ? miles.toFixed(1) : Math.round(miles)} ${miles.toFixed(1) === '1.0' ? 'mile' : 'miles'}`);
const closeBy = (miles) => (miles < 0.1 ? 'Under 0.1 miles' : far(miles));
// `line` makes each line of the list from what is in it and its picture. A list with no pictures at all has no room for them.
const withPictures = (some, pictures, line) => {
  const any = pictures.some(Boolean);
  const lines = some.map((one, i) => line(one, any ? pictures[i] || NO_PICTURE : ''));
  return `<ul class="places${any ? ' with-thumbnails' : ''}">\n${lines.join('\n')}\n</ul>`;
};
const rows = (places, shown, without = [], fact) =>
  withPictures(places, places.map((place) => thumbnail(place, shown)), (place, picture) => row(place, picture, without, fact));

// The part of a list that is on this page, and links to the pages on either side.
function paged(places, url, shown, without, fact) {
  return inPages(places, url, (some) => rows(some, shown, without, fact));
}
const whichPage = (some, url) => {
  const pages = Math.max(1, Math.ceil(some.length / PAGE));
  return [Math.min(pages, Math.max(1, parseInt(url.searchParams.get('page'), 10) || 1)), pages];
};
// The same part of a list of places, for schema-org.js.
const shownOf = (places, url) => {
  const before = (whichPage(places, url)[0] - 1) * PAGE;
  return { items: places.slice(before, before + PAGE).map((p) => [placeUrl(p), p.name]), total: places.length, before };
};
function inPages(places, url, list) {
  const [page, pages] = whichPage(places, url);
  const to = (n, rel, words) => {
    const query = new URLSearchParams(url.searchParams);
    n > 1 ? query.set('page', n) : query.delete('page');
    return n < 1 || n > pages
      ? ''
      : `<a rel="${rel}" href="${escaped(url.pathname + (query.size ? `?${query}` : ''))}">${words}</a>`;
  };
  const turn =
    pages > 1
      ? `<nav class="pagination" aria-label="Pages"><span>${to(page - 1, 'prev', '← Previous')}</span><span class="muted">Page ${page} of ${pages}</span><span>${to(page + 1, 'next', 'Next →')}</span></nav>`
      : '';
  return list(places.slice((page - 1) * PAGE, page * PAGE)) + turn;
}

// Places with a model, and the pictures of those that have one in site/public/img/places/, whose ids are in `pictures`.
const models = (places, pictures) => `<ul class="modelled">
    ${places
      .map(
        (p) => `<li>
      ${pictures.has(p.id) ? `<a href="${placeUrl(p)}" data-no-prefetch tabindex="-1" aria-hidden="true"><img src="/img/places/${p.id}.webp" alt="" width="800" height="450" loading="lazy" /></a>` : ''}
      ${entry(placeLink(p), p.description, [whereLinks(p), whoLinks(p)], belonging(p))}
    </li>`,
      )
      .join('\n    ')}
  </ul>`;

const TOP_ORGANISATIONS = 8; // on the front page, in two columns
const TOP_TAGS = 15; // on the front page
const mostUsed = (tags) => [...tags].sort((a, b) => b.places - a.places);

// Organisations in a list, with how many places each one looks after, or whatever else `fact` says about it.
const bodies = (some, fact = (o) => count(o.places)) =>
  some
    .map(
      (o) =>
        `<li>${icon(o.id)}<a href="/organisation/${o.id}">${escaped(o.name)}</a><span class="muted">${fact(o)}</span></li>`,
    )
    .join('\n    ');

// A heading with a link to the whole of its list at the other end of the line. Only a screen reader reads out `what`, because the heading shows it.
const headed = (title, href, total, what) =>
  `<div class="headed">
    <h2>${title}</h2>
    <a href="${href}">See all ${count(total)}<span class="visually-hidden"> ${what}</span></a>
  </div>`;

// `picked` are the places with a model to show, and `pictures` the ids of those that have a picture of it, in site/public/img/places/.
const inUK = (nation) => UK.includes(nation.id);
const nationList = (some) => `<ul class="nations">
    ${some.map((n) => `<li><a href="/nation/${n.id}">${escaped(n.name)}</a><span class="muted">${many(n.places)}</span></li>`).join('\n    ')}
  </ul>`;

// The box of figures that the other OpenCommons sites have on their front pages. What there is none of is left out.
function inNumbers({ places, things, organisations, photos }) {
  const different = (kind) => new Set(places.flatMap((p) => p[kind].map(({ id }) => id))).size; // one can be of two places
  const figures = [
    [link('/places', 'Places'), places.length],
    [link('/places/3d', 'Places in 3D'), places.filter((p) => p.modelled).length],
    ['Buildings, gardens and walks', things.filter(({ kind }) => kind !== 'viewpoint').length],
    [link('/organisations', 'Organisations'), organisations.length],
    ['Photos &amp; videos', (photos ?? different('photos')) + different('videos')],
  ].filter(([, n]) => n);
  return `<div class="stats-panel numbers">
    <h2 class="visually-hidden">In numbers</h2>
    <dl>
      ${figures.map(([name, n]) => `<dt>${name}</dt>\n      <dd>${count(n)}</dd>`).join('\n      ')}
    </dl>
  </div>`;
}

export function home(all, bar, picked, pictures) {
  const { places, nations, organisations } = all;
  const description = `Heritage places across the UK in 3D. Search ${count(places.length)} castles, houses, gardens, churches and stretches of coast.`;
  const modelled = places.filter((p) => p.modelled).length;
  const common = mostUsed(all.tags).slice(0, TOP_TAGS);
  const larger = organisations.slice(0, TOP_ORGANISATIONS); // they are in order of how many places they have
  const main = `<div class="index-layout">
<div>
  <p class="lede">The UK's castles, historic houses, gardens and coast, modelled publicly and reusably in 3D.</p>
  ${searchBox(FIND)}
  <script type="module" src="${versioned('/js/suggest.js')}"></script>
  ${headed('Nations', '/nations', nations.length, 'nations and islands')}
  ${nationList(nations.filter(inUK))}
  ${headed('Organisations', '/organisations', organisations.length, 'organisations')}
  <ul class="organisations">
    ${bodies(larger)}
  </ul>
  ${headed('Tags', '/tags', all.tags.length, 'tags')}
  <ul class="top-tags">
    ${common.map((t) => `<li><a href="/tag/${t.id}">${escaped(capital(tagName(t.name)))}</a> <span class="muted">${count(t.places)}</span></li>`).join('\n    ')}
  </ul>
  ${modelled > picked.length ? headed('Places in 3D', '/places/3d', modelled, 'places in 3D') : '<h2>Places in 3D</h2>'}
  ${models(picked, pictures)}
</div>
<aside class="stats-column">
  <a class="small-map" href="/places">
    <img src="/places.svg" alt="Map of the UK with a dot for every place" width="362" height="700" />
    <span>See all ${many(places.length)} on the map</span>
  </a>
  <p class="key muted"><span><i class="dot modelled-dot"></i>3D model</span><span><i class="dot"></i>No model yet</span></p>
  <div class="stats-panel invite">
    <h2>Add a place</h2>
    <p>Most places have no 3D model yet. You can make one with an AI agent, or correct what is here.</p>
    <p><a href="/contribute">How to contribute</a></p>
    <p><a href="/contributors">Contributors</a></p>
    <p>${githubLink('OpenHeritage on GitHub')}</p>
  </div>
  ${inNumbers(all)}
</aside>
</div>`;
  const head =
    about('/', TITLE, description, '/places.geojson') +
    inHead({
      '@type': 'WebSite',
      '@id': `${SITE}/#website`,
      name: 'OpenHeritage',
      url: `${SITE}/`,
      description,
      inLanguage: 'en-GB',
      publisher: OPENCOMMONS,
    });
  return layout({ title: TITLE, description, head, bar, main, home: true });
}

// Every place that has a 3D model. The front page only has room for a few of them.
export function inThreeD(all, bar, url, shown) {
  const modelled = all.places.filter((p) => p.modelled);
  const title = 'Places in 3D';
  const description = `${many(modelled.length)} across the UK with a 3D model, and what each one is.`;
  const main = `<h1>${title}</h1>
<p>${many(modelled.length)}. <a href="/places">See every place on the map</a></p>
${paged(modelled, url, shown, ['3d'])}`;
  const head =
    about('/places/3d', title, description, '/places.geojson') +
    listPage({ path: '/places/3d', name: title, description, ...shownOf(modelled, url) });
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

// Something inside a place, in a list with places. Those have pictures, so this one says whose map it is on.
const thingRow = ({ id, name, kind, date, former, description, place }, picture, miles) => {
  const said = [former && `${former}.`, description].filter(Boolean).join(' ') || (kind === 'walk' ? 'A walk, drawn on the map.' : '');
  return `<li>${picture}
  ${entry(`<a href="${placeUrl(place)}/${id}" data-no-prefetch>${escaped(name)}</a>`, said, [miles != null && far(miles), date && escaped(date)], linkIn({ place, words: onMapOf(place.name) }))}
</li>`;
};

const WITHIN = { places: 'Places', things: 'Inside places' }; // ?in=
const FIND = 'Place, building or postcode'; // what the search box says

export async function results(all, bar, url, shown) {
  const query = (url.searchParams.get('q') || '').trim().slice(0, 200);
  const { places, things, groups, corrected, near, unknown } = await search(all, query);
  const each = { places, things };
  const both = places.length > 0 && things.length > 0;
  const only = both && Object.hasOwn(WITHIN, url.searchParams.get('in') || '') ? url.searchParams.get('in') : null;
  const order = near ? (a, b) => a.miles - b.miles : (a, b) => a.rank - b.rank; // places come first where they are equal
  const found = only ? each[only] : [...places, ...things].sort(order);
  const total = places.length + things.length;
  const choice = (id, name, n) => {
    const words = `${name} <span class="muted">${count(n)}</span>`;
    const to = `/search?${new URLSearchParams({ q: query, ...(id && { in: id }) })}`;
    return `<a href="${escaped(to)}"${id === only ? ' aria-current="page"' : ''}>${words}</a>`;
  };
  const choices = [choice(null, 'Everything', total), ...Object.keys(WITHIN).map((id) => choice(id, WITHIN[id], each[id].length))];
  const counted = [
    places.length && many(places.length),
    things.length && `${count(things.length)} ${things.length === 1 ? 'thing' : 'things'} inside places`,
  ].filter(Boolean);
  const said = total
    ? `${counted.join(' and ')} found${near ? ` within 50 miles of ${escaped(near.name)}, nearest first` : ''}`
    : groups.length
      ? ''
      : unknown
        ? `Nothing matches, and we don't know where “${escaped(unknown)}” is. Try a full postcode, a council or one of the places here.`
        : 'Nothing matches. Try fewer words, or part of a name.';
  const offered = groups
    .map(([kind, one]) => `${link(pathOf(kind, one), kind === 'tag' ? capital(tagName(one.name)) : one.name)} <span class="muted">${count(one.places)}</span>`)
    .join(', ');
  const list = (some) =>
    withPictures(some, some.map(({ one }) => (one.place ? '' : thumbnail(one, shown))), ({ one, miles }, picture) =>
      one.place ? thingRow(one, picture, miles) : row(one, picture, [], null, miles != null && far(miles)),
    );
  const main = `<h1>Search</h1>
${searchBox(FIND, query)}
${corrected ? `<p>Nothing matches “${escaped(query)}”, so this is for “<b>${escaped(corrected)}</b>”.</p>` : ''}
${offered ? `<p>Lists: ${offered}</p>` : ''}
${query && said ? `<p class="muted">${said}</p>` : ''}
${both ? `<nav class="narrow" aria-label="What to show">${choices.join('')}</nav>` : ''}
${found.length ? inPages(found, url, list) : ''}`;
  const head = `<meta name="robots" content="noindex" />
<link rel="alternate" type="application/json" href="/search.json?${escaped(new URLSearchParams({ q: query }))}" title="JSON" />`;
  const title = query ? `${query} - Search - OpenHeritage` : 'Search - OpenHeritage';
  const description = 'Search heritage places across the UK, and the buildings, gardens and walks inside them.';
  return layout({
    title,
    description,
    head,
    bar,
    main,
    ownSearch: true,
    results: query ? total + groups.length : null,
  });
}

const GUESSES = 5; // the most things that a page that isn't there offers instead

// For an address with nothing at it. It offers what the address seems to be about or, if that can't be told, the `picked` places.
export function notFound(all, bar, url, picked, shown) {
  const guesses = all ? near(all, url.pathname, GUESSES) : [];
  const places = guesses.filter((one) => all.byId.get(one.id) === one);
  const groups = guesses
    .filter((one) => !places.includes(one))
    .map((one) => {
      const kind = ['nation', 'county', 'tag', 'organisation'].find((k) => groupsOf(all, k).includes(one));
      return `<li><div><b>${link(pathOf(kind, one), kind === 'tag' ? capital(tagName(one.name)) : one.name)}</b><p>${many(one.places)}</p></div></li>`;
    });
  const offered = guesses.length
    ? `<h2>Were you looking for…</h2>
${groups.length ? `<ul class="places">${groups.join('')}</ul>` : ''}
${places.length ? rows(places, shown) : ''}`
    : picked.length
      ? `<h2>Places in 3D</h2>
${models(picked, shown.pictures)}`
      : '';
  const title = 'Page not found';
  const main = `<h1>${title}</h1>
<p class="lede">Nothing stands at this address. The link may be wrong, or the page may have moved.</p>
${searchBox('Search places')}
<p>Or see <a href="/places">every place on the map</a>, or go to the <a href="/">front page</a>.</p>
${offered}`;
  return layout({
    title: `${title} - OpenHeritage`,
    description: 'There is nothing at this address.',
    head: '<meta name="robots" content="noindex" />',
    bar,
    main,
    ownSearch: true,
    status: 404,
  });
}

const KINDS = {
  charity: 'Charities',
  'public-body': 'Public bodies',
  government: 'Government',
  council: 'Councils',
  church: 'Churches',
  university: 'Universities and colleges',
  company: 'Companies and estates',
};

// The ways to sort the organisations. They are in order of name first, and stay so among equals. Those with no known year go last
// whichever way round the years are.
const year = (o) => parseInt(o.founded, 10); // "1895", or "1096~" for about 1096
const byYear = (way) => (a, b) => !a.founded - !b.founded || (a.founded ? way * (year(a) - year(b)) : 0);
const founded = (o) => (o.founded ? o.founded.replace(/(.*)~/, 'about $1') : 'Year not certain');
// What each is called, how it compares two organisations, and what it says about each one if not how many places it has.
const ORGANISATION_SORTS = {
  type: ['Type'], // under a heading for each
  name: ['Name', () => 0],
  places: ['Most places', (a, b) => b.places - a.places],
  oldest: ['Oldest first', byYear(1), founded],
  newest: ['Newest first', byYear(-1), founded],
};

// The menu that sorts a list, which site/public/js/sort.js makes work as soon as something is chosen. `offered` has
// the keys of those to choose from, the usual one first, and `kept` is the rest of what is in the address.
const sortMenu = (path, sorts, offered, sort, kept = '') => `<form class="sort" action="${path}">
${kept}
<label for="sort">Sort by</label>
<select id="sort" name="sort" autocomplete="off">${offered.map((key, i) => `<option value="${i ? key : ''}"${key === sort ? ' selected' : ''}>${sorts[key][0]}</option>`).join('')}</select>
<noscript><button type="submit">Sort</button></noscript>
</form>
<script type="module" src="${versioned('/js/sort.js')}"></script>`;

// Every organisation, under what kind it is, or in one list in the order that the address asks for.
export function organisations(all, bar, url) {
  const title = 'Organisations';
  const description = `The ${count(all.organisations.length)} organisations that look after the UK's heritage places in the list, and how many each one has.`;
  const asked = url.searchParams.get('sort');
  const sort = Object.hasOwn(ORGANISATION_SORTS, asked) ? asked : 'type';
  const [, compare, fact] = ORGANISATION_SORTS[sort];
  const named = [...all.organisations].sort((a, b) => byName(a.name, b.name));
  const list = (some) => `<ul class="organisations">
    ${bodies(some, fact)}
  </ul>`;
  const lists = compare
    ? [list([...named].sort(compare))]
    : Object.entries(KINDS)
        .map(([type, name]) => [name, named.filter((o) => o.type === type)])
        .filter(([, some]) => some.length)
        .map(([name, some]) => `<h2>${name}</h2>\n  ${list(some)}`);
  const main = `<h1>${title}</h1>
<div class="count">
<p>${count(named.length)} ${named.length === 1 ? 'organisation' : 'organisations'}</p>
${sortMenu('/organisations', ORGANISATION_SORTS, Object.keys(ORGANISATION_SORTS), sort)}
</div>
${lists.join('\n')}
${jsonLink('/organisations.json')}`;
  const items = named.map((o) => [`/organisation/${o.id}`, o.name]);
  const head =
    about('/organisations', title, description, '/organisations.json') + listPage({ path: '/organisations', name: title, description, items });
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

// The list of them in the breadcrumb of every page under it, where its whole title would be long.
const NATIONS = ['/nations', 'Nations'];

// The nations of the UK, then the islands round it that aren't part of it.
export function nations(all, bar) {
  const title = 'Nations and islands';
  const description = 'How many heritage places are in each nation of the UK, the Isle of Man and the Channel Islands.';
  const lists = [
    ['United Kingdom', all.nations.filter(inUK)],
    ['Isle of Man and Channel Islands', all.nations.filter((n) => !inUK(n))],
  ].filter(([, some]) => some.length);
  const main = `<h1>${title}</h1>
${lists.map(([name, some]) => `<h2>${name}</h2>\n  ${nationList(some)}`).join('\n')}`;
  const items = lists.flatMap(([, some]) => some).map((n) => [`/nation/${n.id}`, n.name]);
  const head = about('/nations', title, description) + listPage({ path: '/nations', name: title, description, items });
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

// Every tag, in order of name, and the bigger the more places have it. The biggest has hundreds of times as many as the smallest, so
// sizes go by how many times it doubles.
export function tags(all, bar) {
  const most = Math.log(Math.max(2, ...all.tags.map((t) => t.places)));
  const title = 'Tags';
  const description = `What the UK's heritage places are, in ${count(all.tags.length)} tags, from ${mostUsed(all.tags)
    .slice(0, 3)
    .map((t) => tagName(t.name))
    .join(', ')} to the rarest.`;
  const main = `<h1>${title}</h1>
<ul class="tags">
${all.tags.map((t) => `<li style="--size:${(Math.log(t.places) / most).toFixed(2)}"><a href="/tag/${t.id}" title="${many(t.places)}">${escaped(tagName(t.name))}</a></li>`).join('\n')}
</ul>
${jsonLink('/tags.json')}`;
  const items = all.tags.map((t) => [`/tag/${t.id}`, capital(tagName(t.name))]);
  const head = about('/tags', title, description, '/tags.json') + listPage({ path: '/tags', name: title, description, items });
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

// The ways to sort the places of a nation, a county, an organisation or a tag. They are in order of name already, and stay so among equals.
const AGES = ['Prehistoric', 'Roman', 'Early medieval', 'Medieval', 'Tudor and Stuart', 'Georgian', 'Victorian', '20th century'];
const UNDATED = 'Undated'; // mostly coast and countryside, which go last whichever way round the ages are
const byAge = (way) => (a, b) => !a.period - !b.period || way * (AGES.indexOf(a.period) - AGES.indexOf(b.period));
const age = (place) => place.period || UNDATED;
// How big a place is: the ground inside its official boundary, or else under its main building. Not what its model covers, which has
// the country or the town round it as well.
const sizeOf = ({ area }) => area?.site || area?.building;
const bySize = (way) => (a, b) => !sizeOf(a) - !sizeOf(b) || (sizeOf(a) ? way * (sizeOf(a) - sizeOf(b)) : 0);
const HECTARE = 10_000; // square metres
const inWords = (metres) => {
  if (metres < HECTARE) return `${count(metres)} m²`;
  const hectares = metres / HECTARE;
  const said = hectares < 9.95 ? Number(hectares.toFixed(1)) : count(Math.round(hectares));
  return `${said} ${said === 1 ? 'hectare' : 'hectares'}`;
};
const size = (place) =>
  sizeOf(place) ? `${place.area.site ? 'Site' : 'Main building'} ${inWords(sizeOf(place))}` : 'Area not known';
// What each is called, how it compares two places, and what it says about each one.
const SORTS = {
  name: ['Name', () => 0],
  county: ['County', (a, b) => byName(a.council || a.country, b.council || b.country)],
  area: ['Biggest area', bySize(-1), size],
  smallest: ['Smallest area', bySize(1), size],
  oldest: ['Oldest first', byAge(1), age],
  newest: ['Newest first', byAge(-1), age],
  '3d': ['3D models first', (a, b) => b.modelled - a.modelled],
};

// The counties of a nation, closed because England has more than a hundred.
const countyList = (some) =>
  some.length
    ? `<details class="counties">
<summary>${count(some.length)} ${some.length === 1 ? 'county or council area' : 'counties and council areas'}</summary>
<ul>
${some.map((c) => `<li>${link(pathOf('county', c), c.name)} <span class="muted">${count(c.places)}</span></li>`).join('\n')}
</ul>
</details>`
    : '';

// A nation, a county, an organisation or a tag, whichever `kind` says, with the places in it. A nation or a county can be narrowed down
// by organisation, and the others by nation. `id` is a county's key.
export function group(all, bar, url, kind, id, shown) {
  const it = findGroup(all, kind, id);
  if (!it) return null;
  const area = kind === 'nation' || kind === 'county';
  const other = area ? 'organisation' : 'nation';
  const name = kind === 'tag' ? capital(tagName(it.name)) : it.name;
  const every = all.places.filter(IN[kind](id));
  const parts = groupsOf(all, other)
    .map((o) => ({ ...o, places: every.filter(IN[other](o.id)) }))
    .filter((o) => o.places.length)
    .sort((a, b) => b.places.length - a.places.length);
  const part = parts.find((o) => o.id === url.searchParams.get(other)); // anything else in the address is taken no notice of
  // For links to this page: the first place with a model, or else with a photograph
  const pictured = [...every].sort((a, b) => b.modelled - a.modelled).map((p) => [p.id, p.name]);
  const path = pathOf(kind, it);
  const showing = part?.places || every;
  const [dated, modelled] = [(p) => p.period, (p) => p.modelled];
  const offered = { area: sizeOf, smallest: sizeOf, oldest: dated, newest: dated, '3d': modelled }; // only where a place here has one
  const sorts = Object.keys(SORTS).filter((key) =>
    key === 'county' ? kind !== 'county' : !offered[key] || showing.some(offered[key]),
  );
  const asked = url.searchParams.get('sort');
  const sort = sorts.includes(asked) ? asked : 'name';
  const to = (part, sort) => {
    const query = new URLSearchParams({ ...(part && { [other]: part.id }), ...(sort !== 'name' && { sort }) });
    return escaped(path + (query.size ? `?${query}` : ''));
  };
  const choice = (href, name, n, on) =>
    `<a href="${href}"${on ? ' aria-current="true"' : ''}>${escaped(name)} <span>${count(n)}</span></a>`;
  // England has more than a hundred organisations, and most look after one place.
  const named = kind === 'nation' ? parts.filter((o) => o.places.length >= FEW || o === part) : parts;
  const choices = [
    choice(to(null, sort), 'All', every.length, !part),
    ...named.map((o) => choice(to(o, sort), o.name, o.places.length, o === part)),
  ];
  const description = {
    nation: `${many(every.length)} in ${it.name}, with what each one is and who looks after it.`,
    county: `${many(every.length)} in ${it.name}, ${it.nation?.name}, with what each one is and who looks after it.`,
    organisation: `${it.description ? `${it.description} ` : ''}${many(every.length)} looked after by ${it.name}, with what each one is and where.`,
    tag: `${many(every.length)} tagged “${tagName(it.name)}”, with what each one is, where, and who looks after it.`,
  }[kind];
  const elsewhere = [
    it.website && `${icon(id) || siteIcon('website')}${link(referred(it.website), host(it.website))}`,
    ...(it.identifiers || [])
      .filter(({ scheme }) => scheme.startsWith('GB-')) // the charity and company registers
      .map(({ scheme, url }) => {
        const site = scheme === 'GB-COH' ? 'OpenCompanies' : 'OpenCharities';
        return siteIcon(site.toLowerCase()) + link(url, site);
      }),
  ].filter(Boolean);
  const seen = new URLSearchParams({ ...(it.nation && { nation: it.nation.id }), [kind]: it.id, ...(part && { [other]: part.id }) });
  const kept = part ? `<input type="hidden" name="${other}" value="${part.id}" />` : '';
  const sortForm = sortMenu(path, SORTS, sorts, sort, kept);
  const trail = {
    nation: [NATIONS],
    county: [NATIONS, [`/nation/${it.nation?.id}`, it.nation?.name]],
    organisation: [['/organisations', 'Organisations']],
    tag: [['/tags', 'Tags']],
  }[kind];
  const title = `<h1>${kind === 'organisation' ? icon(id) : ''}${escaped(name)}</h1>
${it.description ? `<p>${escaped(it.description)}</p>` : ''}`;
  const narrower =
    parts.length > 1
      ? `<nav class="choices" aria-label="${area ? 'Organisations' : 'Nations'}">${choices.join('')}${named.length < parts.length ? '<a href="/organisations">All organisations</a>' : ''}</nav>`
      : '';
  const counted = `<div class="count">
<p>${many(showing.length)}${part ? (area ? ` looked after by ${escaped(part.name)}` : ` in ${escaped(part.name)}`) : ''}</p>
${showing.length > 1 ? sortForm : ''}
</div>`;
  const [, compare, fact] = SORTS[sort];
  const inOrder = [...showing].sort(compare);
  const list = `${paged(inOrder, url, shown, [kind, part && other], fact)}
${jsonLink(`${path}.json`)}`;
  // All but a tag have a column beside the list, which on a phone goes between the name and the list.
  const beside = () => {
    const { width, height } = cropped(showing);
    return `<aside class="beside">
<a class="small-map" href="/places?${escaped(seen)}">
<img src="/places.svg?${escaped(seen)}" alt="" width="${width}" height="${height}" />
<span>See ${showing.length > 1 ? 'them' : 'it'} on the map</span>
</a>
${narrower}
${elsewhere.length ? `<ul class="elsewhere">${elsewhere.map((one) => `<li>${one}</li>`).join('')}</ul>` : ''}
${kind === 'nation' ? countyList(all.counties.filter((c) => c.nation.id === id)) : ''}
</aside>`;
  };
  const main = `${breadcrumb(trail)}
${
  kind !== 'tag' && showing.length
    ? `<div class="with-sidebar">
<div class="titled">${title}</div>
${beside()}
<div class="listed">${counted}
${list}</div>
</div>`
    : `${title}
${counted}
${narrower}
${list}`
}`;
  return layout({
    title: `${name} - OpenHeritage`,
    description,
    head:
      about(path, name, description, `${path}.json`, shared(all, shown?.files, ...pictured)) +
      listPage({ path, name, description, trail, ...shownOf(inOrder, url), of: [kind, it] }),
    bar,
    main,
  });
}

// An entry in an official list, and what kind it is, because a house and its park can have one each.
const listing = (entry) =>
  `${entry.url ? link(entry.url, written(entry)) : escaped(written(entry))}${entry.type ? ` (${entry.type})` : ''}`;
const wikipediaLink = (page) => link(wikipedia(page), 'Wikipedia');

const host = (url) => new URL(url).hostname.replace(/^www\./, '');
// A place's page on an official website, with the icon of the organisation whose site it is. site/public/js/main.js does the same on the map.
const website = (url, organisations) => {
  const whose = organisations.find((o) => host(o.website) === host(url));
  return `${whose ? icon(whose.id) : ''}${link(referred(url), host(url))}`;
};

// Photos of a place, the first one the largest. site/public/js/photos.js opens them larger, and without it they are links to the whole photo.
// `files` is where the pictures come from. A place's own page shows the first few, with a link to the rest on the last of them. The others are
// in a <template>, which loads nothing, so that the large photos still go through them all. `every` shows them all, on a page of their own.
const gallery = ({ id, photos }, files, every) => {
  const shown = every ? photos : photos.slice(0, SHOWN),
    rest = photos.slice(shown.length);
  const figure = (p, i) => {
    const whole = files + photoOf(id, p.id),
      small = files + photoOf(id, `${p.id}-small`),
      sizes = i ? '(max-width: 640px) 46vw, 270px' : '(max-width: 640px) 94vw, 550px';
    return `<figure>
  <a href="${whole}" data-no-prefetch${p.year ? ` data-year="${p.year}"` : ''}><img${i >= SHOWN ? ' loading="lazy"' : ''} src="${whole}" srcset="${small} ${Math.min(480, p.width)}w, ${whole} ${p.width}w" sizes="${sizes}" alt="${escaped(p.title)}" width="${p.width}" height="${p.height}" /></a>
  ${i === shown.length - 1 && rest.length ? `<a class="all-photos" href="/place/${id}/photos">Show all ${count(photos.length)} photos</a>\n  ` : ''}<figcaption>${link(p.url, p.creator)}<span>${licence(p.license, link)[0]}</span></figcaption>
</figure>`;
  };
  const figures = photos.map(figure);
  return photos.length
    ? `<div class="gallery ${shown.length > SHOWN ? 'of-many' : `of-${shown.length}`}">\n${figures.slice(0, shown.length).join('\n')}\n</div>
${rest.length ? `<template id="more-photos">\n${figures.slice(shown.length).join('\n')}\n</template>\n` : ''}<script type="module" src="${versioned('/js/photos.js')}"></script>`
    : '';
};

// Videos of a place. Nothing but the picture is loaded until somebody presses play, because a video can be 150 MB. We took the sound
// out of each, and the licences ask us to say so, which /sources does.
const films = ({ id, videos }, files) =>
  videos
    .map((v) => {
      const at = (kind) => files + videoOf(id, `${v.id}.${kind}`);
      return `<figure class="video${v.height > v.width ? ' tall' : ''}">
  <video controls muted playsinline preload="none" poster="${at('webp')}" width="${v.width}" height="${v.height}" aria-label="${escaped(v.title)}">
    <source src="${at('webm')}" type="video/webm" />
    <a href="${at('webm')}">${escaped(v.title)}</a>
  </video>
  <figcaption>${escaped(v.title)}${v.year ? `, ${v.year}` : ''}. By ${link(v.url, v.creator)}, ${licence(v.license, link)[0]}.</figcaption>
</figure>`;
    })
    .join('\n');

// The same for the panel of the map.
export const videosOnMap = (place, files = '') => (place.videos.length ? `<h2>Videos</h2>\n${films(place, files)}` : '');

// A small map of where a place is, which site/public/js/place-map.js draws. Without it there is nothing to see. It has the same
// attributes as on the other OpenCommons sites, which opencommons.uk/standards describes. A position that is only approximate has no
// pin, and is seen from further out.
const MAP_HEAD = `<link rel="preconnect" href="https://maptiles.opencommons.uk" crossorigin />
<link rel="stylesheet" href="https://opencommons.uk/shared/maplibre-gl.css?v=6.21.0" />
<script type="module" src="${versioned('/js/place-map.js')}"></script>`;
const mapOf = ({ name, at: [longitude, latitude], location_accuracy }) => {
  const rough = location_accuracy === 'approximate';
  return `<div class="place-map">
<div data-oc-map data-lat="${latitude}" data-lng="${longitude}" data-zoom="${rough ? 11 : 12}"${rough ? ' data-no-pin' : ''} role="region" aria-label="Map of the area around ${escaped(name)}"></div>${rough ? '\n<p class="muted">We only know roughly where this is.</p>' : ''}
</div>`;
};

// What the list says about a place, as pairs of what it is and the HTML for it.
function known(all, place) {
  const organisations = place.organisations.map((id) => all.organisations.find((o) => o.id === id)).filter(Boolean);
  const whole = all.byId.get(place.part_of);
  const [wikidata, osm] = ['wikidata', 'osm'].map((scheme) => idFrom(place, scheme));
  return [
    ['Looked after by', organisations.map((o) => `${icon(o.id)}${link(`/organisation/${o.id}`, o.name)}`).join('<br />')],
    ['Where', whereLinks(place)],
    ['Part of', whole && placeLink(whole)],
    ['Period', place.period && escaped(place.period)],
    ['Tags', place.tags && tagLinks(place.tags)],
    ['Listing', listed(place).map(listing).join('<br />')],
    ['Official website', (place.websites || []).map((at) => website(at, organisations)).join('<br />')],
    [
      'Read more',
      [
        place.wikipedia && wikipediaLink(place.wikipedia),
        wikidata && link(wikidata.url, 'Wikidata'),
        osm && link(osm.url, 'OpenStreetMap'),
      ]
        .filter(Boolean)
        .join(', '),
    ],
  ].filter(([, value]) => value);
}
const factList = (said) => said.map(([name, value]) => `<dt>${name}</dt><dd>${value}</dd>`).join('\n  ');

// What the map's page says about a place that is drawn in the model of another. The listing is with the rest of what is drawn, and
// site/public/js/main.js shows the same.
const ON_MAP = new Set(['Looked after by', 'Official website', 'Read more', 'Tags']);
export const onMap = (all, place) => ({
  name: place.name,
  names: inOthers(place),
  facts: `<dl>${factList(known(all, place).filter(([name]) => ON_MAP.has(name)))}</dl>`,
});

// The places that are part of one, and the places closest to it, each under its heading. Most places have only the second.
const around = (all, place, listOf) =>
  [
    ['Also here', partsOf(all, place).map((one) => ({ one }))],
    ['Nearby', nearest(all, place)],
  ]
    .filter(([, some]) => some.length)
    .map(([heading, some]) => `<h2>${heading}</h2>\n${listOf(some)}`)
    .join('\n');

// Both for the panel of the map. `shown` is as for `thumbnail`.
export const nearbyOnMap = (all, place, shown) => {
  const line = ({ one, miles }) => {
    const [src, credit] = pictureOf(one, shown);
    const picture = src ? `<img src="${src}" alt=""${credit} width="64" height="48" loading="lazy" />` : '<span class="no"></span>';
    const said = [miles != null && closeBy(miles), one.operator.join(', ')].filter(Boolean).join(' · ');
    return `<li><a class="row" href="${placeUrl(one)}"${one.modelled ? ` data-place="${one.id}" data-no-prefetch` : ''}>${picture}<span><b>${escaped(one.name)}</b><small>${escaped(said)}</small></span></a></li>`;
  };
  return around(all, place, (some) => `<ul>\n${some.map(line).join('\n')}\n</ul>`);
};
// The same on the page of a place with no model.
const nearby = (all, place, shown) =>
  around(all, place, (some) =>
    withPictures(some, some.map(({ one }) => thumbnail(one, shown)), ({ one, miles }, picture) =>
      row(one, picture, [], null, miles == null ? undefined : closeBy(miles)),
    ),
  );

// The pages that a place is under: the list of nations, its nation and its county.
const above = (place) => [
  NATIONS,
  [nationOf(place), place.country],
  ...(place.council ? [[`/nation/${countyOf(place)}`, place.council]] : []),
];

// Every photo of a place whose own page only has room for the first few.
export function photos(all, bar, place, files = '') {
  const [home, title] = [placeUrl(place), `Photos of ${place.name}`];
  const path = `${home}/photos`;
  const description = `${count(place.photos.length)} photos of ${place.name}, each with who took it and its licence.`;
  const trail = [...above(place), [home, place.name]];
  const main = `${breadcrumb(trail)}
<h1>${escaped(title)}</h1>
<p>${count(place.photos.length)} photos, each with who took it and its licence.</p>
${gallery(place, files, true)}
${jsonLink(`${home}.json`)}`;
  const head =
    about(path, title, description, `${home}.json`, shared(all, files, [place.id, place.name])) +
    photosPage({ path, name: title, description, trail, place });
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

// A place that is in the list but has no 3D model yet. Once it has one, the map is at this address instead.
export function facts(all, bar, place, shown) {
  const files = shown.files || '';
  const names = otherNames(place);
  const path = placeUrl(place);
  const trail = above(place);
  const main = `${breadcrumb(trail)}
<h1>${escaped(place.name)}</h1>
${names.length ? `<p class="names">${inOthers(place)}</p>` : ''}
<p class="lede">${escaped(place.description)}</p>
${gallery(place, files)}
${films(place, files)}
<p>${CUBE}This place doesn't have a 3D model yet. <a href="/contribute?place=${place.id}">Make one</a> or <a href="/places?place=${place.id}">see it on the map of every place</a></p>
<div class="facts-and-map">
<dl class="facts">
  ${factList(known(all, place))}
</dl>
${mapOf(place)}
</div>
${jsonLink(`${path}.json`)}
${nearby(all, place, shown)}`;
  const [longitude, latitude] = place.at;
  const geo = { latitude, longitude };
  const head =
    about(path, place.name, place.description, `${path}.json`, shared(all, files, [place.id, place.name])) +
    position(geo) +
    MAP_HEAD +
    placePage(all, place, trail);
  return layout({ title: `${place.name} - OpenHeritage`, description: place.description, head, bar, main });
}

// What is in the panel of the 3D map while it shows every place. site/public/js/places.js gets it from here too.
// `pictures` are the ids of the places that have a picture of their model.
export function map(all, url, pictures) {
  const menu = (name, every, groups) => {
    const chosen = url.searchParams.get(name);
    const options = groups.map((g) => `<option value="${g.id}"${g.id === chosen ? ' selected' : ''}>${escaped(g.name)}</option>`);
    return `<select name="${name}" aria-label="${every.replace('All ', '').replace(/^./, (c) => c.toUpperCase())}" autocomplete="off"><option value="">${every}</option>${options.join('')}</select>`;
  };
  const kinds = OFFERED.map((tag) => ({ id: tagId(tag), name: capital(tagName(tag)) })).filter(({ id }) => all.tags.some((t) => t.id === id));
  const periods = AGES.map((name) => ({ id: slugOf(name), name }));
  const modelled = all.places.filter((p) => p.modelled);
  const dot = (colour, words) => `<span><i class="dot" style="background:${colour}"></i>${words}</span>`;
  const thumbnail = (p) =>
    pictures.has(p.id)
      ? `<img src="${smallPicture(p)}" alt="" width="320" height="180" loading="lazy" />`
      : '<span class="no">3D</span>';
  // Beside the link to the place, because a link can't be inside another
  const inWhole = (p) => (belongs.has(p) ? `<p class="whole">${belonging(p, ` data-whole="${belongs.get(p).place.id}"`)}</p>` : '');
  const main = `<div class="about">
<h1 tabindex="-1">Places</h1>
${searchBox('Search places')}
</div>
<form id="filters">
${menu('tag', 'All kinds', kinds)}
${menu('period', 'All periods', periods)}
${menu('nation', 'All nations', all.nations)}
${menu('organisation', 'All organisations', [...all.organisations].sort((a, b) => byName(a.name, b.name)))}
<button id="near-me" type="button" aria-pressed="false" hidden>Near me</button>
<p id="shown" role="status">${many(all.places.length)}</p>
<details class="key">
<summary>What the dots mean</summary>
<p><span><i class="dot modelled-dot"></i>Has a 3D model</span>${COLOURS.map(([colour, words]) => dot(colour, words)).join('')}</p>
</details>
</form>
<section id="in-view">
<h2>Places in view</h2>
<ul>
${modelled.map((p) => `<li><a class="row" href="${placeUrl(p)}" data-place="${p.id}">${thumbnail(p)}<span><b>${escaped(p.name)}</b><small>${escaped([p.council, p.country].filter(Boolean).join(', '))}</small></span></a>${inWhole(p)}</li>`).join('\n')}
</ul>
<button id="more-places" class="btn" type="button" hidden>Show more</button>
</section>
<noscript><p>The map needs JavaScript. The <a href="/">front page</a> has the same places as lists.</p></noscript>`;
  return {
    title: 'Map of places',
    description: `A map of ${many(all.places.length)} across the UK, showing which have a 3D model.`,
    main,
  };
}
