// What the pipeline has published about one place, for the pages and for AI assistants.
import * as data from './data.js';
import { listsOf } from './place-file.js';

const KINDS = ['model', 'landscape', 'photo']; // a place can be shown once all of these have been published
// Data files for other people, and the folder that each one is in. The page at /data describes them.
export const DATA = {
  'buildings.geojson': 'model',
  'former-buildings.geojson': 'model',
  'guide.geojson': 'model',
  'plants.geojson': 'landscape',
  'credits.json': 'model',
  'history.json': 'history',
  'buildings.glb': 'model',
  'former-buildings.glb': 'model',
  'scans.glb': 'model',
};

export async function read(env, key) {
  return (await env.BUILDS.get(key))?.json();
}

// The folders that hold a place's files, and the version of each, or nothing if some haven't been sent.
export async function current(env, slug) {
  const latest = await read(env, `place/${slug}/latest.json`);
  if (!KINDS.every((kind) => latest?.[kind])) return null;
  // A place that was published before there were histories has none yet, and can still be shown.
  const folders = [...KINDS, 'history'].filter((kind) => latest[kind]).map((kind) => [kind, `place/${slug}/${latest[kind]}`]);
  return { ...Object.fromEntries(folders), versions: latest.versions };
}

// What our copy of the laser survey of a place has, if there is one. pipeline/landscape/england.py makes them, and not every time that a
// place is published, so this is read when somebody asks.
export const survey = (env, slug) => read(env, `place/${slug}/laser/index.json`);

// A place's own file, which is at /place/<slug>.json. Nothing if there is no such place. `latest` is its folders, if it has a model.
export async function placeFacts(env, slug, latest) {
  const about = latest ? read(env, `${latest.model}/place.json`) : listsOf(env, slug).then((all) => all?.byId.has(slug) && data.facts(all, all.byId.get(slug)));
  const [found, laser] = await Promise.all([about, survey(env, slug)]);
  return found ? data.withSurvey(found, laser) : null;
}
