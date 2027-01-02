// Checks what an assistant sends against the schema of the tool, which is the same one that it is shown. Only the parts of JSON Schema that
// our tools use are here. The tests check every answer with it too.
import { isObject } from './rpc.js';

const TYPES = {
  object: isObject,
  array: Array.isArray,
  string: (v) => typeof v === 'string',
  integer: Number.isInteger,
  number: Number.isFinite,
  boolean: (v) => typeof v === 'boolean',
  null: (v) => v === null,
};
const KNOWN = new Set('type title description properties required additionalProperties items enum anyOf default minimum maximum minLength maxLength maxItems'.split(' '));

// Everything that is wrong with a value, in words. Nothing if it is right.
export function wrong(value, schema, at = '') {
  const name = at || 'The input';
  const strange = Object.keys(schema).find((key) => !KNOWN.has(key));
  if (strange) throw new Error(`site/worker/mcp/schema.js doesn't know "${strange}"`);
  if (schema.anyOf) return schema.anyOf.some((one) => !wrong(value, one, at).length) ? [] : [`${name} is none of what it can be`];
  if (schema.type && !TYPES[schema.type](value)) return [`${name} must be ${/^[aio]/.test(schema.type) ? 'an' : 'a'} ${schema.type}`];
  const found = [];
  const check = (right, says) => right || found.push(`${name} ${says}`);
  if (schema.enum) check(schema.enum.includes(value), `must be one of ${schema.enum.join(', ')}`);
  if (typeof value === 'string') {
    check(value.length >= (schema.minLength ?? 0), 'must not be empty');
    check(value.length <= (schema.maxLength ?? Infinity), `must be at most ${schema.maxLength} characters`);
  }
  if (typeof value === 'number') {
    check(value >= (schema.minimum ?? -Infinity), `must be at least ${schema.minimum}`);
    check(value <= (schema.maximum ?? Infinity), `must be at most ${schema.maximum}`);
  }
  if (Array.isArray(value)) {
    check(value.length <= (schema.maxItems ?? Infinity), `must have at most ${schema.maxItems} entries`);
    if (schema.items) value.forEach((one, i) => found.push(...wrong(one, schema.items, `${at}[${i}]`)));
  }
  if (isObject(value)) {
    const inside = (key) => (at ? `${at}.${key}` : key);
    const { properties = {}, required = [] } = schema;
    for (const key of required) if (value[key] === undefined) found.push(`${inside(key)} is needed`);
    for (const [key, one] of Object.entries(value))
      if (Object.hasOwn(properties, key)) one !== undefined && found.push(...wrong(one, properties[key], inside(key)));
      else if (schema.additionalProperties === false) found.push(`${inside(key)} isn't something this takes. It takes ${Object.keys(properties).join(', ')}`);
  }
  return found;
}

// What was sent, as the tool wants it: with what was left out filled in, and the small mistakes that programs make put right, such as "5" for 5,
// one tag where a list of them goes, and null or nothing for what wasn't given.
export function tidied(given, { properties }) {
  const found = { ...given };
  for (const [key, { type, default: usual }] of Object.entries(properties)) {
    const value = found[key];
    if (value === null || value === undefined || (typeof value === 'string' && !value.trim())) {
      delete found[key];
      if (usual !== undefined) found[key] = usual;
    } else if (typeof value === 'string') {
      const text = value.trim();
      if (/^(integer|number)$/.test(type) && Number.isFinite(+text)) found[key] = +text;
      else if (type === 'boolean' && /^(true|false)$/i.test(text)) found[key] = text.toLowerCase() === 'true';
      else if (type === 'array') found[key] = [text];
      else if (type === 'string') found[key] = text;
    } else if (type === 'string' && typeof value === 'number') found[key] = String(value);
  }
  return found;
}
