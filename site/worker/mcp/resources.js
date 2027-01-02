// What a program can read or finish typing, besides the tools: the guide, the site's own data at its own addresses, and the pages that a chat shows.
import { SITE } from '../layout.js';
import { plain } from '../list.js';
import { RpcError } from './rpc.js';
import { status } from './tools.js';
import { VIEWS, VIEW_TYPE } from './views.js';
import { PROMPTS, guide } from './words.js';

const JSON_TYPE = 'application/json';
const LONGEST = 1_000_000; // characters in one answer
const OFFERED = 20; // ways to finish a word

const DOCUMENTS = [
  { uri: `${SITE}/mcp/guide.md`, name: 'guide', title: 'Guide for assistants', description: 'What is here, ids, where to start, how sure we are, what goes wrong, and the licence.', mimeType: 'text/markdown' },
  { uri: `${SITE}/mcp/status.json`, name: 'status', title: 'What is here, and how current it is', description: 'The same as the tool get_dataset_status gives.', mimeType: JSON_TYPE },
  { uri: `${SITE}/tags.json`, name: 'tags', title: 'Every tag', description: 'The kinds of place, and how many have each.', mimeType: JSON_TYPE },
  { uri: `${SITE}/organisations.json`, name: 'organisations', title: 'Every organisation', description: 'Who looks after the places.', mimeType: JSON_TYPE },
];
const template = (path, name, title, description) => ({ uriTemplate: `${SITE}${path}`, name, title, description, mimeType: JSON_TYPE });
const TEMPLATES = [
  template('/place/{place}.json', 'place', 'A place', 'The facts about a place, and links to all of its files.'),
  template('/place/{place}/{thing}.json', 'thing', 'A building, garden or viewpoint', 'One thing inside a place, with its evidence and sources.'),
  template('/tag/{tag}.json', 'tag', 'Places with a tag', 'Every place of one kind.'),
  template('/organisation/{organisation}.json', 'organisation', 'Places of an organisation', 'Every place that an organisation looks after.'),
];
const views = VIEWS.map(({ html, csp, ...view }) => ({ ...view, mimeType: VIEW_TYPE }));
export const resources = () => [...DOCUMENTS, ...views];
export const templates = () => TEMPLATES;

// `page` asks the site itself for one of its addresses, so that both say the same.
export async function readResource({ all, page }, uri, modern) {
  const missing = () => new RpcError(modern ? 'params' : 'resource', 'Resource not found', { data: { uri } });
  const shown = VIEWS.find((view) => view.uri === uri);
  if (shown) return [{ uri, mimeType: VIEW_TYPE, text: shown.html, _meta: { ui: { csp: shown.csp, prefersBorder: true } } }];
  const path = uri.startsWith(`${SITE}/`) ? uri.slice(SITE.length) : '';
  if (path === '/mcp/guide.md') return [{ uri, mimeType: 'text/markdown', text: guide() }];
  if (path === '/mcp/status.json') return [{ uri, mimeType: JSON_TYPE, text: JSON.stringify(status(all)) }];
  if (!/^\/(tags|organisations|(place|tag|organisation)\/[a-z0-9-]+|place\/[a-z0-9-]+\/(walk\/)?[a-z0-9-]+)\.json$/.test(path)) throw missing();
  let answer = await page(path);
  const moved = answer.status === 301 ? answer.headers.get('location') : null; // an old id
  if (moved?.startsWith('/')) answer = await page(moved);
  if (!answer.ok) throw missing();
  const text = await answer.text();
  if (text.length > LONGEST) throw new RpcError('internal', `That is too long to read here. Download it from ${uri}`, { data: { uri } });
  return [{ uri, mimeType: JSON_TYPE, text }];
}

// The ways to finish what somebody is typing, for a prompt or an address.
export function complete(all, { ref, argument }) {
  const { name, value = '' } = argument || {};
  const known =
    ref?.type === 'ref/prompt'
      ? PROMPTS.find((prompt) => prompt.name === ref.name)?.arguments.some((one) => one.name === name)
      : ref?.type === 'ref/resource' && TEMPLATES.find(({ uriTemplate }) => uriTemplate === ref.uri)?.uriTemplate.includes(`{${name}}`);
  if (!known || typeof value !== 'string') throw new RpcError('params', 'There is no such prompt or address, or it has no such argument.');
  const typed = plain(value.slice(0, 100));
  const starts = (some, word = ({ id }) => id) => {
    const ranked = some.map((one) => [` ${plain(one.name)}`.indexOf(` ${typed}`), word(one)]).filter(([at]) => at >= 0);
    return ranked.sort(([a], [b]) => (a > 0) - (b > 0)).map(([, id]) => id);
  };
  const values = {
    place: () => starts(all.places),
    near: () => (typed ? starts(all.places, ({ name }) => name) : []),
    thing: () => starts(all.things.filter(({ id }) => !id.includes('/'))),
    tag: () => starts(all.tags),
    organisation: () => starts(all.organisations),
    interests: () => (typed ? starts(all.tags, ({ name }) => name) : []),
  }[name]?.();
  const unique = [...new Set(values || [])];
  return { values: unique.slice(0, OFFERED), total: unique.length, hasMore: unique.length > OFFERED };
}
