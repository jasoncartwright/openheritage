// Asks the site's Worker for some addresses, for site_answers.py. It is given {files, paths} and prints what each one answers.
import { existsSync, readFileSync } from 'node:fs';
import { text } from 'node:stream/consumers';
import worker from '../site/worker/index.js';

const { files, paths } = JSON.parse(await text(process.stdin));
// A real model, as small as one can be, with a chapel in it
const model = () => {
  const words = JSON.stringify({ asset: { version: '2.0' }, scenes: [{ nodes: [0] }], nodes: [{ name: 'chapel', mesh: 0 }], meshes: [{ primitives: [] }] });
  const padded = Buffer.from(words.padEnd(Math.ceil(words.length / 4) * 4));
  const head = Buffer.alloc(20);
  const rest = Buffer.from([0, 0, 0, 0, 0x42, 0x49, 0x4e, 0]); // no numbers, because it has no shape
  [0x46546c67, 2, 28 + padded.length, padded.length, 0x4e4f534a].forEach((n, i) => head.writeUInt32LE(n, i * 4));
  return new Blob([head, padded, rest]).stream();
};
const get = async (key) =>
  key in files
    ? {
        httpEtag: '"tag"',
        body: key.endsWith('.glb') ? model() : JSON.stringify(files[key]),
        json: async () => files[key],
        writeHttpMetadata: (headers) => headers.set('content-type', 'application/json'),
      }
    : null;
const head = async (key) => (key in files ? { size: 1_500_000 } : null);
// The files in site/public/, which Cloudflare serves
const ASSETS = {
  fetch: async ({ url }) => {
    const file = new URL(`../site/public${new URL(url).pathname}`, import.meta.url);
    const there = !url.endsWith('/') && existsSync(file);
    return new Response(there ? readFileSync(file) : null, { status: there ? 200 : 404 });
  },
};
// Node has none, and what it would change in the map's page makes no difference to whether the page is there
globalThis.HTMLRewriter = class {
  on = () => this;
  transform = (page) => page;
};
const answers = {};
for (const path of paths) {
  const answer = await worker.fetch(new Request(`https://openheritage.uk${path}`), { ASSETS, BUILDS: { get, head } });
  answers[path] = {
    status: answer.status,
    link: answer.headers.get('link'),
    body: path.match(/json(\?|$)/) ? await answer.json() : await answer.text(),
  };
}
console.log(JSON.stringify(answers));
