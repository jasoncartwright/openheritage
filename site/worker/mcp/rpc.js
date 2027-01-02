// The messages of the Model Context Protocol (https://modelcontextprotocol.io), which are JSON-RPC over HTTP. This reads one and says in which
// version of the protocol to answer it. There are two ways of speaking:
//
//   2026-07-28   every request says its version and what its program can do, in `params._meta`, and again in its headers
//   before that  a program begins with `initialize`, and later requests have the version in a header, or none
//
// The official library would have made the Worker three times as big, and nothing here needs a session or a stream, so this is the small part
// of it that we use. The tests talk to it with the official client, in both ways.
export const NEW = ['2026-07-28'];
export const OLD = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];
const UNSAID = '2025-03-26'; // the last version in which a program didn't have to say which it speaks
const MOST_BYTES = 65_536; // in one request
const DEEPEST = 32; // lists inside lists

const META = 'io.modelcontextprotocol/';
export const SERVER_INFO = `${META}serverInfo`;
export const SUBSCRIPTION = `${META}subscriptionId`;
// Which part of a request its Mcp-Name header repeats.
const NAMED = { 'tools/call': 'name', 'prompts/get': 'name', 'resources/read': 'uri' };

export const CODES = { parse: -32700, request: -32600, method: -32601, params: -32602, internal: -32603, resource: -32002, header: -32020, version: -32022 };

// Something wrong with the message itself. What an assistant can put right, such as a place that we don't have, is a Problem instead.
export class RpcError extends Error {
  constructor(kind, message, { data, status = 200 } = {}) {
    super(message);
    Object.assign(this, { code: CODES[kind], data, status });
  }
  body(id) {
    return { jsonrpc: '2.0', ...(id !== undefined && { id }), error: { code: this.code, message: this.message, ...(this.data && { data: this.data }) } };
  }
}
// What the assistant reads when a tool can't do what it asked, so this always says what would work.
export class Problem extends Error {}

export const isObject = (value) => value !== null && typeof value === 'object' && !Array.isArray(value);
const isId = (value) => typeof value === 'string' || Number.isInteger(value);
const bad = (message, status = 400) => new RpcError('request', message, { status });

const deep = (value, left = DEEPEST) =>
  value !== null && typeof value === 'object' && (!left || Object.values(value).some((inside) => deep(inside, left - 1)));

export async function readBody(request) {
  const tooBig = () => bad(`The request is too big. The most is ${MOST_BYTES / 1024} KB.`, 413);
  if (+request.headers.get('content-length') > MOST_BYTES) throw tooBig();
  const parts = [];
  let size = 0;
  for (const reader = request.body?.getReader(); reader; ) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.length;
    if (size > MOST_BYTES) {
      await reader.cancel();
      throw tooBig();
    }
    parts.push(value);
  }
  const type = request.headers.get('content-type')?.split(';')[0].trim().toLowerCase();
  if (type && type !== 'application/json') throw bad('Send the message as application/json.', 415);
  let message;
  try {
    message = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(await new Blob(parts).arrayBuffer()));
  } catch {
    throw new RpcError('parse', 'The body is not JSON.', { status: 400 });
  }
  if (deep(message)) throw new RpcError('parse', 'The body has too many lists inside each other.', { status: 400 });
  return message;
}

// "request", "notification" or "response".
export function kindOf(message) {
  if (!isObject(message) || message.jsonrpc !== '2.0') throw bad('Expected a JSON-RPC 2.0 message.');
  if (typeof message.method === 'string' && message.method) {
    if (!('id' in message)) return 'notification';
    if (!isId(message.id)) throw bad('The id must be a string or a whole number.');
    return 'request';
  }
  if (!('method' in message) && ('result' in message || 'error' in message)) return 'response';
  throw bad('Expected a request or a notification.');
}

// A header can have a name in it that isn't plain ASCII, as =?base64?...?=
function decoded(value) {
  const inside = value?.match(/^=\?base64\?([A-Za-z0-9+/]*={0,2})\?=$/)?.[1];
  if (inside === undefined) return value?.trim() || null;
  try {
    return new TextDecoder('utf-8', { fatal: true }).decode(Uint8Array.from(atob(inside), (c) => c.charCodeAt(0)));
  } catch {
    return '';
  }
}

// The version to answer a request in, as { version, modern }.
export function versionOf({ method, params }, headers) {
  const said = headers.get('mcp-protocol-version')?.trim() || null;
  const meta = isObject(params?._meta) ? params._meta : {};
  const claimed = meta[`${META}protocolVersion`];
  const unknown = (requested, supported) => new RpcError('version', 'Unsupported protocol version', { data: { supported, requested }, status: 400 });
  const mismatch = (what) => new RpcError('header', `Header mismatch: ${what}`, { status: 400 });
  // Anything between us that goes by the headers has to be told the same as we are
  const agrees = (needed) => {
    const named = Object.hasOwn(NAMED, method) ? params?.[NAMED[method]] : undefined;
    for (const [header, theirs, ours] of [
      ['Mcp-Method', headers.get('mcp-method')?.trim() || null, method],
      ['Mcp-Name', decoded(headers.get('mcp-name')), named],
    ]) {
      if (typeof ours !== 'string' || (theirs === null && !needed)) continue;
      if (theirs === null) throw mismatch(`${header} is missing`);
      if (theirs !== ours) throw mismatch(`${header} is not the same as in the body`);
    }
  };
  if (claimed === undefined) {
    if (method === 'initialize') {
      if (NEW.includes(said)) throw mismatch(`${said} has no initialize. Send server/discover instead`);
      return { version: OLD.includes(params?.protocolVersion) ? params.protocolVersion : OLD[0], modern: false };
    }
    if (NEW.includes(said)) throw new RpcError('params', `params._meta needs ${META}protocolVersion and ${META}clientCapabilities`, { status: 400 });
    if (said && !OLD.includes(said)) throw unknown(said, [...NEW, ...OLD]);
    agrees(false);
    return { version: said || UNSAID, modern: false };
  }
  if (typeof claimed !== 'string' || !isObject(meta[`${META}clientCapabilities`]))
    throw new RpcError('params', `params._meta needs ${META}protocolVersion, which is text, and ${META}clientCapabilities, which is an object`, { status: 400 });
  if (said !== null && said !== claimed) throw mismatch('MCP-Protocol-Version is not the same as in the body');
  if (!NEW.includes(claimed)) throw unknown(claimed, NEW);
  if (said === null) throw mismatch('MCP-Protocol-Version is missing');
  agrees(true);
  return { version: claimed, modern: true };
}
