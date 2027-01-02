// /place/<place>/<thing>.glb: the 3D model of one building by itself. The file of a whole place has every building in it and can be 90 MB, so this
// reads that as it comes from the bucket, keeps only the parts that are of this building, and stops when it has them all.
import { SITE } from './layout.js';

const GLTF = 0x46546c67,
  JSON_CHUNK = 0x4e4f534a,
  BIN_CHUNK = 0x004e4942;
const MOST = 40_000_000; // bytes in one building, because a Worker has 128 MB of memory. The biggest so far is a quarter of this

// Which of the place's files a thing is in, if it has a model: buildings.glb, former-buildings.glb or scans.glb.
const fileOf = ({ model_url, properties }) => properties?.model && model_url?.match(/\/((?:former-)?buildings|scans)\.glb$/)?.[0].slice(1);
export const hasModel = (thing) => !!fileOf(thing);
export const modelAddress = (place, thing) => `${SITE}/place/${place}/${thing}.glb`;

// `thing` is its own JSON and `folder` is where the place's models are. Nothing if it has no model.
export async function building(env, folder, thing) {
  const name = fileOf(thing);
  const object = name && (await env.BUILDS.get(`${folder}/${name}`));
  if (!object) return null;
  const packed = object.httpMetadata?.contentEncoding === 'gzip'; // R2 hands it over as it is stored
  return only(packed ? object.body.pipeThrough(new DecompressionStream('gzip')) : object.body, thing.properties.model);
}

// The nodes of a .glb with this name, as a .glb of their own. `stream` is the whole file.
export async function only(stream, name) {
  const from = reader(stream);
  try {
    const head = new DataView((await from.take(20)).buffer);
    if (head.getUint32(0, true) !== GLTF || head.getUint32(16, true) !== JSON_CHUNK) throw new Error('This is not a .glb');
    const gltf = JSON.parse(new TextDecoder().decode(await from.take(head.getUint32(12, true))));
    const picked = pick(gltf, name);
    if (!picked) return null;
    const { json, views, size } = picked;
    if (size > MOST) throw new Error(`${name} is too big to send by itself`);
    await from.take(8); // the size and kind of the rest, which is all numbers
    const text = new TextEncoder().encode(JSON.stringify(json));
    const long = Math.ceil(text.length / 4) * 4;
    const made = new Uint8Array(20 + long + 8 + size).fill(0x20, 20, 20 + long); // JSON is filled up with spaces
    const numbers = new DataView(made.buffer);
    [GLTF, 2, made.length, long, JSON_CHUNK].forEach((n, i) => numbers.setUint32(i * 4, n, true));
    made.set(text, 20);
    numbers.setUint32(20 + long, size, true);
    numbers.setUint32(24 + long, BIN_CHUNK, true);
    let at = 0;
    for (const { start, length, to } of views) {
      await from.skip(start - at);
      await from.into(made.subarray(28 + long + to, 28 + long + to + length));
      at = start + length;
    }
    return made;
  } finally {
    await from.stop();
  }
}

// What is left of the JSON when only some nodes stay, and which bytes they need, in the order that they come in the file.
function pick({ asset, nodes, meshes, materials = [], accessors, bufferViews, textures, images, samplers }, name) {
  const mine = nodes.filter((node) => node.name === name && node.mesh !== undefined);
  if (!mine.length) return null;
  // A list that fills up with what is used, each under its new number
  const kept = (all, change = (one) => one) => {
    const places = new Map(),
      some = [];
    const number = (i) => {
      if (!places.has(i)) {
        places.set(i, some.length);
        some.push(null);
        some[places.get(i)] = change(all[i]);
      }
      return places.get(i);
    };
    return { some, number };
  };
  const ranges = kept(bufferViews);
  const values = kept(accessors, (one) => ({ ...one, bufferView: ranges.number(one.bufferView) }));
  const pictures = kept(images || [], (one) => (one.bufferView === undefined ? one : { ...one, bufferView: ranges.number(one.bufferView) }));
  const textured = kept(textures || [], (one) => ({ ...one, source: pictures.number(one.source) }));
  // A material says which textures it has as { index }, at any depth
  const renumbered = (value, key) => {
    if (Array.isArray(value) || value === null || typeof value !== 'object') return value;
    if (/Texture$/.test(key)) return { ...value, index: textured.number(value.index) };
    return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, k === 'extras' ? v : renumbered(v, k)]));
  };
  const looks = kept(materials, (one) => renumbered(one, ''));
  const shapes = kept(meshes, (mesh) => ({
    ...mesh,
    primitives: mesh.primitives.map(({ attributes, indices, material, ...rest }) => ({
      ...rest,
      attributes: Object.fromEntries(Object.entries(attributes).map(([kind, i]) => [kind, values.number(i)])),
      ...(indices !== undefined && { indices: values.number(indices) }),
      ...(material !== undefined && { material: looks.number(material) }),
    })),
  }));
  const own = mine.map((node) => ({ ...node, mesh: shapes.number(node.mesh) }));
  const views = ranges.some
    .map(({ byteOffset: start = 0, byteLength: length }, i) => ({ i, start, length }))
    .sort((a, b) => a.start - b.start);
  let size = 0;
  for (const view of views) {
    view.to = size;
    size += Math.ceil(view.length / 4) * 4;
  }
  const at = new Map(views.map(({ i, to }) => [i, to]));
  const some = (key, { some }) => some.length && { [key]: some };
  const json = {
    asset,
    scene: 0,
    scenes: [{ nodes: own.map((_, i) => i) }],
    nodes: own,
    meshes: shapes.some,
    ...some('materials', looks),
    ...some('textures', textured),
    ...some('images', pictures),
    ...(textured.some.length && samplers && { samplers }),
    accessors: values.some,
    bufferViews: ranges.some.map((view, i) => ({ ...view, byteOffset: at.get(i) })),
    buffers: [{ byteLength: size }],
  };
  return { json, views, size };
}

// Takes a stream a number of bytes at a time.
function reader(stream) {
  const source = stream.getReader();
  let left = new Uint8Array(0);
  const more = async () => {
    const { done, value } = await source.read();
    if (done) throw new Error('The file ended too soon');
    left = value;
  };
  const into = async (place) => {
    for (let at = 0; at < place.length; ) {
      if (!left.length) await more();
      const some = left.subarray(0, place.length - at);
      place.set(some, at);
      at += some.length;
      left = left.subarray(some.length);
    }
  };
  return {
    into,
    async take(bytes) {
      const taken = new Uint8Array(bytes);
      await into(taken);
      return taken;
    },
    async skip(bytes) {
      while (bytes > 0) {
        if (!left.length) await more();
        const some = Math.min(bytes, left.length);
        left = left.subarray(some);
        bytes -= some;
      }
    },
    stop: () => source.cancel().catch(() => {}),
  };
}
