// What search engines and other programs are told about each page, in schema.org's vocabulary as JSON-LD. Everything that comes from the
// list of places is said here, for places with a model too. pipeline/pages.py says the rest about those: what is inside them, and their
// photos, data and models.
import { licence } from '../public/js/credits.js';
import { tagName } from '../public/js/tags.js';
import { SITE, inScript, photoOf } from './layout.js';
import { LISTS, idFrom, listed, otherNames, slugOf } from './list.js';
import { LOGOS } from './logos.js';

export const OPENCOMMONS = {
  '@type': 'Organization',
  '@id': 'https://opencommons.uk/#organisation',
  name: 'OpenCommons',
  url: 'https://opencommons.uk/',
};
const WEBSITE = { '@type': 'WebSite', '@id': `${SITE}/#website`, name: 'OpenHeritage', url: `${SITE}/`, publisher: OPENCOMMONS };

export const inHead = (value) => `<script type="application/ld+json">${inScript({ '@context': 'https://schema.org', ...value })}</script>`;
const property = (name, value, url) => ({ '@type': 'PropertyValue', name, value, ...(url && { url }) });
// Without what isn't known.
const tidy = (facts) => Object.fromEntries(Object.entries(facts).filter(([, value]) => value && value.length !== 0));

// What a place is. The first of its tags is the main thing, and the others can be something in its grounds, so most of these go by the
// first alone. A museum is one wherever it is.
const HERITAGE = 'LandmarksOrHistoricalBuildings';
const TYPES = {
  church: 'Church',
  chapel: 'Church',
  cathedral: 'Church',
  bridge: 'Bridge',
  'suspension bridge': 'Bridge',
  parkland: 'Park',
};
const NOT_A_CHURCH_NOW = ['ruin', 'church turned barn', 'church with a new job', 'holiday let'];
// Countryside, which is no landmark or building unless something there is old enough to have a date or be in an official list
const COUNTRYSIDE = new Set(
  'cave|cliffs|coast|farmland|heath or moorland|hill or mountain|island|lake|nature|river|valley|viewpoint|waterfall or gorge|woodland'.split('|'),
);
export function typesOf(place) {
  const tags = place.tags || [];
  if (COUNTRYSIDE.has(tags[0]) && !place.period && !listed(place).length) return ['Place'];
  const type = TYPES[tags[0]];
  const wrong = type === 'Church' && NOT_A_CHURCH_NOW.some((tag) => tags.includes(tag));
  return [HERITAGE, ...(type && !wrong ? [type] : []), ...(tags.includes('museum') ? ['Museum'] : [])];
}

// Schema.org has no type for a castle, a garden or most of the rest, so it lets us name one from another list. These are Wikidata's.
const KINDS = {
  'abbey or priory': 'Q44613', // monastery
  broch: 'Q82137',
  castle: 'Q23413',
  cathedral: 'Q2977',
  chapel: 'Q108325',
  'country house': 'Q16884952',
  folly: 'Q180174',
  fort: 'Q1785071',
  garden: 'Q1107656',
  henge: 'Q1035294',
  hillfort: 'Q744099',
  lighthouse: 'Q39715',
  'manor house': 'Q879050',
  mill: 'Q44494',
  monument: 'Q4989906',
  palace: 'Q16560',
  'prehistoric site': 'Q839954', // archaeological site
  'roman fort': 'Q88205',
  'roman site': 'Q839954',
  'roman villa': 'Q918230',
  'stone circle': 'Q1935728',
  'suspension bridge': 'Q12570',
  'tower house': 'Q91312',
  'town walls': 'Q16748868',
  watermill: 'Q185187',
  windmill: 'Q38720',
};
// Where the first tag is a wide one, another can say which kind it is.
const NARROWER = {
  bridge: ['suspension bridge'],
  castle: ['tower house'],
  fort: ['roman fort', 'hillfort'],
  mill: ['watermill', 'windmill'],
  'prehistoric site': ['broch', 'henge', 'hillfort', 'stone circle'],
  'roman site': ['roman fort', 'roman villa'],
};
const kindsOf = ({ tags = [] }) => {
  const [first] = tags;
  if (first === 'garden' && tags.includes('holiday let')) return []; // a building in one
  return [first, ...(NARROWER[first] || []).filter((tag) => tags.includes(tag))]
    .filter((tag) => KINDS[tag])
    .map((tag) => `https://www.wikidata.org/wiki/${KINDS[tag]}`);
};

// The islands that aren't in the UK have codes of their own, and Alderney and Sark share Guernsey's.
const CODES = { 'Isle of Man': 'IM', Jersey: 'JE', Guernsey: 'GG', Alderney: 'GG', Sark: 'GG' };

export const wikipedia = (page) => {
  const [, lang, title] = page.match(/^([a-z-]+):(.+)$/) || [null, 'en', page];
  return `https://${lang}.wikipedia.org/wiki/${encodeURIComponent(title.replaceAll(' ', '_'))}`;
};

// Who took a photo and who has the copyright, as far as we know. pipeline/pages.py does the same, but for joint credits.
const NO_COPYRIGHT = { 'CC0-1.0': 'No rights reserved (CC0)', 'LicenseRef-public-domain': 'Public domain' };
const ORGANISATION = /\b(Archive|Co\.|Government|Journal|Library)(?!\w)/;
// The credits that name more than one person. They are listed, not worked out, because a credit alone doesn't tell: "Landscapes and
// Aviation" is one account, and "Kabelleger / David Gubler" is one person with a username. Leave out any that aren't clear.
const JOINT = {
  'Adrian and Janet Quantock': ['Adrian Quantock', 'Janet Quantock'],
  'Andrew and Annemarie': ['Andrew', 'Annemarie'],
  'Brendan and Ruth McCartney': ['Brendan McCartney', 'Ruth McCartney'],
  'Dmitry Tonkonog and Ksenia Fedosova': ['Dmitry Tonkonog', 'Ksenia Fedosova'],
  'Ian Thomas, derivative work by Saibo': ['Ian Thomas', 'Saibo'],
  'Jamesflomonosoff at English Wikipedia, cropped by Beyond My Ken': ['Jamesflomonosoff', 'Beyond My Ken'],
  'Jerrye & Roy Klotz, MD': ['Jerrye Klotz', 'Roy Klotz'],
  'Jo and Steve Turner': ['Jo Turner', 'Steve Turner'],
  'Jules & Jenny': ['Jules', 'Jenny'],
  'Jurek and Trish  Sienkiewicz': ['Jurek Sienkiewicz', 'Trish Sienkiewicz'],
  'Karl and Ali': ['Karl', 'Ali'],
  'Lorraine and Keith Bowdler': ['Lorraine Bowdler', 'Keith Bowdler'],
  'Mary and Angus Hogg': ['Mary Hogg', 'Angus Hogg'],
  'Mike and Kirsty Grundy': ['Mike Grundy', 'Kirsty Grundy'],
  'Rictor Norton  & David Allen': ['Rictor Norton', 'David Allen'],
  'Rose and Trev Clough': ['Rose Clough', 'Trev Clough'],
};
const creatorOf = (name) =>
  Object.hasOwn(JOINT, name)
    ? JOINT[name].map((name) => ({ '@type': 'Person', name }))
    : { '@type': ORGANISATION.test(name) ? 'Organization' : 'Person', name };
// What the pipeline has said, with each person of a joint credit. It is done here so that a new one doesn't build every model again.
export const withCreators = (said) =>
  JSON.parse(JSON.stringify(said), (key, value) => (key === 'creator' && Object.hasOwn(JOINT, value?.name ?? '') ? creatorOf(value.name) : value));

const credit = ({ creator, license }) => {
  const known = creator && creator !== 'Unknown',
    copyrightNotice = NO_COPYRIGHT[license] || (known && `© ${creator}`);
  return {
    ...(known && { creditText: creator, creator: creatorOf(creator) }),
    ...(copyrightNotice && { copyrightNotice }),
  };
};
const images = ({ id, photos }) =>
  photos.map((p) => ({
    '@type': 'ImageObject',
    contentUrl: SITE + photoOf(id, p.id),
    name: p.title,
    width: p.width,
    height: p.height,
    ...(licence(p.license, () => 1)[0] === 1 && { license: licence(p.license, (url) => url)[0] }),
    acquireLicensePage: p.url,
    ...credit(p),
  }));

const placeUrl = (place) => `${SITE}/place/${place.id}`;
const named = (place) => ({ '@type': typesOf(place), '@id': `${placeUrl(place)}#place`, name: place.name, url: placeUrl(place) });
const nation = ({ id, name }) => ({ '@type': 'AdministrativeArea', '@id': `${SITE}/nation/${id}#nation`, name, url: `${SITE}/nation/${id}` });
const county = ({ id, name, nation: whole }) => {
  const url = `${SITE}/nation/${whole.id}/${id}`;
  return { '@type': 'AdministrativeArea', '@id': `${url}#county`, name, url, containedInPlace: nation(whole) };
};
// The smallest area that we know a place is in
const areaOf = ({ council, country }) => {
  const whole = { id: slugOf(country), name: country };
  return council ? county({ id: slugOf(council), name: council, nation: whole }) : nation(whole);
};

// All that the list says about a place.
export function aboutPlace(all, place) {
  const [longitude, latitude] = place.at;
  const whole = all.byId.get(place.part_of);
  const found = [...listed(place), ...['wikidata', 'osm'].map((scheme) => idFrom(place, scheme))].filter((one) => one?.url);
  return tidy({
    ...named(place),
    additionalType: kindsOf(place),
    alternateName: otherNames(place).map(([lang, name]) => ({ '@language': lang, '@value': name })),
    description: place.description,
    image: images(place),
    geo: { '@type': 'GeoCoordinates', latitude, longitude },
    address: tidy({ '@type': 'PostalAddress', addressRegion: place.council, addressCountry: CODES[place.country] || 'GB' }),
    hasMap: place.modelled ? placeUrl(place) : `${SITE}/places?place=${place.id}`,
    containedInPlace: [whole && named(whole), areaOf(place)].filter(Boolean),
    sameAs: [...(place.websites || []), place.wikipedia && wikipedia(place.wikipedia), ...found.map(({ url }) => url)].filter(Boolean),
    identifier: listed(place).map(({ scheme, id, url }) => ({ '@type': 'PropertyValue', propertyID: LISTS[scheme], value: id, ...(url && { url }) })),
    keywords: (place.tags || []).map(tagName),
    additionalProperty: [
      ...place.organisations
        .map((id) => all.organisations.find((o) => o.id === id))
        .filter(Boolean)
        .map((o) => property('Looked after by', o.name, `${SITE}/organisation/${o.id}`)),
      ...(place.period ? [property('Period', place.period)] : []),
    ],
  });
}

// A page that the pipeline has described, with what the list says about the place put into it. `image` is a picture of the model.
export function withPlace(said, all, place, image) {
  if (!said?.['@graph']) return said;
  const known = aboutPlace(all, place);
  const together = (one) => {
    if (one['@id'] === known['@id']) {
      const both = (key, same) => {
        const every = [...(known[key] || []), ...[one[key] || []].flat()];
        return every.filter((a, i) => every.findIndex((b) => same(a) === same(b)) === i);
      };
      return tidy({
        ...one,
        ...known,
        image: known.image || one.image,
        sameAs: both('sameAs', (url) => url.replace('/entity/', '/wiki/')), // Wikidata has two addresses for each thing
        identifier: both('identifier', ({ propertyID, value }) => `${propertyID} ${value}`),
        // Without what is a place in the list itself, because it needn't be in this one: Tower Bridge isn't in the Tower of London
        containsPlace: (one.containsPlace || []).filter(({ url }) => !all.elsewhere.has(url?.replace(`${SITE}/place/`, ''))),
        additionalProperty: both('additionalProperty', ({ name, value }) => `${name} ${value}`),
      });
    }
    return image && one['@type'] === '3DModel' ? { ...one, image } : one;
  };
  return { ...said, '@graph': said['@graph'].map(together) };
}

const BODIES = {
  charity: 'NGO',
  'public-body': 'GovernmentOrganization',
  government: 'GovernmentOrganization',
  council: 'GovernmentOrganization',
  university: 'CollegeOrUniversity',
};
const aboutOrganisation = ({ id, name, type, description, founded, website, identifiers = [] }) =>
  tidy({
    '@type': BODIES[type] || 'Organization',
    '@id': `${SITE}/organisation/${id}#organisation`,
    name,
    description,
    foundingDate: /^\d+$/.test(founded) && founded, // it has no way to say about when
    url: website,
    logo: LOGOS.has(id) && `${SITE}/img/logos/${id}.svg`,
    mainEntityOfPage: `${SITE}/organisation/${id}`,
    sameAs: identifiers.map(({ url }) => url).filter(Boolean),
    identifier: identifiers
      .filter(({ scheme }) => scheme.startsWith('GB-')) // the registers, by their org-id.guide codes
      .map(({ scheme, id }) => ({ '@type': 'PropertyValue', propertyID: scheme, value: id })),
  });

// `trail` is what the page shows above its name: the address and name of each page over it.
const page = (type, path, name, description, trail, more) => ({
  '@type': type,
  '@id': SITE + path,
  url: SITE + path,
  name: `${name} - OpenHeritage`,
  description,
  inLanguage: 'en-GB',
  isPartOf: WEBSITE,
  ...(trail && {
    breadcrumb: {
      '@type': 'BreadcrumbList',
      itemListElement: [['/', 'OpenHeritage'], ...trail, [path, name]].map(([url, name], i) => ({
        '@type': 'ListItem',
        position: i + 1,
        name,
        item: SITE + url,
      })),
    },
  }),
  ...more,
});

export const placePage = (all, place, trail) => {
  const about = aboutPlace(all, place);
  const words = page('WebPage', `/place/${place.id}`, place.name, place.description, trail, { mainEntity: { '@id': about['@id'] } });
  return inHead({ '@graph': [words, about] });
};

// The page with every photo of a place.
export const photosPage = ({ path, name, description, trail, place }) =>
  inHead(page('ImageGallery', path, name, description, trail, { about: named(place), image: images(place) }));

// A page that is a list. `items` are the names and paths of what this page of it shows, `total` is how many there are on all of its
// pages, and `before` how many are on those before it. `of` is the kind and the nation, county or organisation that the page is about.
export function listPage({ path, name, description, trail, items, total = items.length, before = 0, of: [kind, it] = [] }) {
  const about = { nation, county, organisation: aboutOrganisation }[kind]?.(it);
  const list = {
    '@type': 'ItemList',
    numberOfItems: total,
    itemListElement: items.map(([path, name], i) => ({ '@type': 'ListItem', position: before + i + 1, name, url: SITE + path })),
  };
  const words = page('CollectionPage', path, name, description, trail, { ...(about && { about: { '@id': about['@id'] } }), mainEntity: list });
  return inHead(about ? { '@graph': [words, about] } : words);
}
