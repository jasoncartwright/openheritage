// https://openheritage.uk/mcp, which lets AI assistants ask for what is on the site, by the Model Context Protocol. It only reads: to report a
// mistake, a tool gives the person a link to a form that they send themselves. rpc.js reads the messages, tools.js has the tools, and this
// answers. Nothing that anybody asks is kept, apart from the name of the tool.
import { lists } from '../list.js';
import { NEW, Problem, RpcError, SERVER_INFO, SUBSCRIPTION, isObject, kindOf, readBody, versionOf } from './rpc.js';
import { complete, readResource, resources, templates } from './resources.js';
import { tidied, wrong } from './schema.js';
import { PICTURES, TOOLS, status } from './tools.js';
import { INSTRUCTIONS, PROMPTS, SERVER, guide } from './words.js';

const HOUR = 3_600_000,
  MINUTES = 300_000;
const LONGEST = 60_000; // characters in the answer of a tool, which some programs cut off after
const TOGETHER = 10; // messages in one request, which only the version of March 2025 allows
const OPEN = { 'access-control-allow-origin': '*', 'cache-control': 'no-store' };
const METHODS = 'POST, GET, OPTIONS';
const HEADERS = 'Content-Type, Accept, Authorization, MCP-Protocol-Version, Mcp-Method, Mcp-Name, Mcp-Session-Id, Last-Event-ID';

// Nothing if the address isn't one of these. `page` asks the site for another of its addresses.
export async function mcp(request, env, url, page) {
  const path = url.pathname.replace(/^\/mcp\/$/, '/mcp');
  const reading = request.method === 'GET' || request.method === 'HEAD';
  if (path === '/mcp') {
    if (request.method === 'OPTIONS') return preflight(request);
    if (request.method === 'POST') return post(request, env, page);
    // A browser goes to the page that says how to connect. A program is asking for a stream, and there isn't one
    if (reading && /text\/html/.test(request.headers.get('accept')))
      return new Response(null, { status: 302, headers: { ...OPEN, location: '/data#mcp', vary: 'Accept' } });
    const said = new RpcError('request', 'Send JSON-RPC messages here with POST. https://openheritage.uk/data#mcp says how to connect.');
    return Response.json(said.body(), { status: 405, headers: { ...OPEN, allow: METHODS } });
  }
  if (!reading) return null;
  const kept = { 'access-control-allow-origin': '*', 'cache-control': 'public, max-age=300' };
  if (path === '/mcp/guide.md') return new Response(guide(), { headers: { ...kept, 'content-type': 'text/markdown; charset=utf-8' } });
  if (path === '/mcp/status.json') {
    const all = await lists(env);
    return all && Response.json(status(all), { headers: kept });
  }
  // Programs look here for where to sign in, and have to be told that there is nowhere
  if (/^\/\.well-known\/(oauth|openid)/.test(path)) return Response.json({ error: 'Not found' }, { status: 404, headers: OPEN });
  return null;
}

const preflight = (request) =>
  new Response(null, {
    status: 204,
    headers: {
      ...OPEN,
      'access-control-allow-methods': METHODS,
      'access-control-allow-headers': request.headers.get('access-control-request-headers') || HEADERS,
      'access-control-max-age': '86400',
      vary: 'Access-Control-Request-Headers',
    },
  });

async function post(request, env, page) {
  try {
    const message = await readBody(request);
    if (!Array.isArray(message)) {
      const { status = 200, body, stream } = await answer(message, request, env, page);
      if (stream) return new Response(stream, { headers: { ...OPEN, 'content-type': 'text/event-stream' } });
      return body ? Response.json(body, { status, headers: OPEN }) : new Response(null, { status: 202, headers: OPEN });
    }
    const said = request.headers.get('mcp-protocol-version');
    if (!message.length || message.length > TOGETHER || (said && said !== '2025-03-26'))
      throw new RpcError('request', `Send one message at a time. Only version 2025-03-26 can send several, and at most ${TOGETHER}.`, { status: 400 });
    const bodies = [];
    for (const one of message) bodies.push((await answer(one, request, env, page)).body);
    const some = bodies.filter(Boolean);
    return some.length ? Response.json(some, { headers: OPEN }) : new Response(null, { status: 202, headers: OPEN });
  } catch (error) {
    if (error instanceof RpcError) return Response.json(error.body(), { status: error.status, headers: OPEN });
    throw error;
  }
}

// The answer to one message, as { status, body }, without a body if it needs none.
async function answer(message, request, env, page) {
  let id;
  try {
    if (kindOf(message) !== 'request') return {};
    ({ id } = message);
    const { method, params = {} } = message;
    const { version, modern } = versionOf(message, request.headers);
    if (!isObject(params)) throw new RpcError('params', 'params must be an object.');
    const act = Object.hasOwn(ACTIONS, method) && ACTIONS[method];
    if (!act || (act.only && act.only !== (modern ? 'new' : 'old'))) throw new RpcError('method', `There is no method ${method}.`, { status: modern ? 404 : 200 });
    const all = act.needs === false ? null : await lists(env);
    if (!all && act.needs !== false) throw new RpcError('internal', 'The lists can\'t be read now. Try again in a minute.');
    const result = await act.run({ env, all, page, version, modern, id }, params);
    if (!modern) return { body: { jsonrpc: '2.0', id, result } };
    const whole = {
      resultType: 'complete',
      ...result,
      _meta: { ...result._meta, [SERVER_INFO]: { name: SERVER.name, title: SERVER.title, version: SERVER.version } },
      ...(act.keep && { ttlMs: act.keep, cacheScope: 'public' }), // nothing here is different for anybody
    };
    const body = { jsonrpc: '2.0', id, result: whole };
    return method === 'subscriptions/listen' ? { stream: listening(id, body) } : { body };
  } catch (error) {
    if (error instanceof RpcError) return { status: error.status, body: error.body(id) };
    console.error(error);
    return { body: new RpcError('internal', 'Something went wrong here. Try again in a minute.').body(id) };
  }
}

// Somebody who wants to hear when something changes is told that nothing will, because it only does when the site is published again.
const listening = (id, body) =>
  [{ jsonrpc: '2.0', method: 'notifications/subscriptions/acknowledged', params: { _meta: { [SUBSCRIPTION]: id }, notifications: {} } }, body]
    .map((event) => `event: message\ndata: ${JSON.stringify(event)}\n\n`)
    .join('');

const CAPABILITIES = { tools: {}, resources: {}, prompts: {}, completions: {} };
// What an older program doesn't know of is left out, because some refuse what they don't expect.
const since = (version, when, fields) => (version >= when ? fields : {});
const titled = (version, { title, ...rest }) => ({ ...rest, ...since(version, '2025-06-18', { title }) });
const server = (version) => {
  const { description, websiteUrl, icons, ...short } = SERVER;
  return { ...titled(version, short), ...since(version, '2025-11-25', { description, websiteUrl, icons }) };
};

const shown = (version, { name, title, description, input, output, view }) => ({
  ...titled(version, { name, title }),
  description,
  inputSchema: input,
  ...since(version, '2025-06-18', { outputSchema: output }),
  ...since(version, '2025-03-26', { annotations: { title, readOnlyHint: true, destructiveHint: false, idempotentHint: true, openWorldHint: false } }),
  ...(view && { _meta: { ui: { resourceUri: view }, 'ui/resourceUri': view } }), // the second is for programs from before it was settled
});

async function use(ctx, { name, arguments: given = {} }) {
  const tool = TOOLS.find((one) => one.name === name);
  if (!tool) throw new RpcError('params', `There is no tool ${name}. tools/list has them all.`);
  if (!isObject(given)) throw new RpcError('params', 'arguments must be an object.');
  console.log(`mcp ${name}`);
  const failed = (words) => ({ content: [{ type: 'text', text: words }], isError: true });
  const asked = tidied(given, tool.input);
  const mistakes = wrong(asked, tool.input);
  if (mistakes.length) return failed(`${mistakes.slice(0, 5).join('. ')}.`);
  let result;
  try {
    result = await tool.run(ctx, asked);
  } catch (error) {
    if (error instanceof Problem) return failed(error.message);
    console.error(error);
    return failed('Something went wrong here. Try again in a minute.');
  }
  const text = JSON.stringify(result);
  if (text.length > LONGEST) return failed('That answer is too long. Ask for less, with a smaller limit or more filters.');
  return {
    content: [{ type: 'text', text }, ...(result[PICTURES] || [])],
    ...since(ctx.version, '2025-06-18', { structuredContent: JSON.parse(text) }),
  };
}

function writePrompt({ name, arguments: given = {} }) {
  const prompt = PROMPTS.find((one) => one.name === name);
  if (!prompt) throw new RpcError('params', `There is no prompt ${name}. prompts/list has them all.`);
  const said = {};
  for (const { name: key, required } of prompt.arguments) {
    const value = given?.[key];
    if (value !== undefined && (typeof value !== 'string' || value.length > 500)) throw new RpcError('params', `${key} must be text of at most 500 characters.`);
    if (value?.trim()) said[key] = value.trim();
    else if (required) throw new RpcError('params', `${key} is needed.`);
  }
  return { description: prompt.description, messages: [{ role: 'user', content: { type: 'text', text: prompt.write(said) } }] };
}

// Every method: what it does, if only the old or the new way of speaking has it, for how long the answer can be kept, and if it needs the lists.
const ACTIONS = {
  initialize: {
    only: 'old',
    needs: false,
    run: ({ version }) => {
      const { completions, ...rest } = CAPABILITIES;
      return { protocolVersion: version, capabilities: { ...rest, ...since(version, '2025-03-26', { completions }) }, serverInfo: server(version), instructions: INSTRUCTIONS };
    },
  },
  ping: { only: 'old', needs: false, run: () => ({}) },
  'server/discover': {
    only: 'new',
    needs: false,
    keep: HOUR,
    run: () => ({ supportedVersions: NEW, capabilities: CAPABILITIES, serverInfo: server(NEW[0]), instructions: INSTRUCTIONS }),
  },
  'subscriptions/listen': { only: 'new', needs: false, run: ({ id }) => ({ _meta: { [SUBSCRIPTION]: id } }) },
  'tools/list': { needs: false, keep: HOUR, run: ({ version }) => ({ tools: TOOLS.map((tool) => shown(version, tool)) }) },
  'tools/call': { run: use },
  'resources/list': { needs: false, keep: HOUR, run: ({ version }) => ({ resources: resources().map((one) => titled(version, one)) }) },
  'resources/templates/list': { needs: false, keep: HOUR, run: ({ version }) => ({ resourceTemplates: templates().map((one) => titled(version, one)) }) },
  'resources/read': {
    keep: MINUTES,
    async run(ctx, { uri }) {
      if (typeof uri !== 'string') throw new RpcError('params', 'uri is needed.');
      return { contents: await readResource(ctx, uri, ctx.modern) };
    },
  },
  'prompts/list': {
    needs: false,
    keep: HOUR,
    run: ({ version }) => ({ prompts: PROMPTS.map(({ write, ...prompt }) => titled(version, prompt)) }),
  },
  'prompts/get': { needs: false, run: (_, params) => writePrompt(params) },
  'completion/complete': { run: ({ all }, params) => ({ completion: complete(all, params) }) },
};
