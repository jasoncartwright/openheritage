import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { COLOURS, KINDS, OFFERED, kindOf } from '../public/js/kinds.js';

test('the tag that matters most says what a place looks like on the map', () => {
  assert.equal(kindOf(['lighthouse', 'coast', 'still working']), 'lighthouse');
  assert.equal(kindOf(['coast', 'lighthouse']), 'waves');
});

test('a tag that says little gives way to one that says more', () => {
  assert.equal(kindOf(['museum', 'windmill']), 'windmill');
  assert.equal(kindOf(['museum', 'georgian']), 'museum');
});

test('a place with no tag that has a drawing gets one too', () => {
  assert.equal(kindOf(['georgian']), 'monument');
  assert.equal(kindOf(), 'monument');
});

test('no tag means two drawings, and every one is in use', () => {
  const { features } = JSON.parse(readFileSync(new URL('../../data/places.geojson', import.meta.url)));
  const used = new Set(features.flatMap((f) => f.properties.tags || []));
  const tags = KINDS.flatMap((kind) => `${kind[4]}, ${kind[5]}`.split(', ')).filter(Boolean);
  assert.equal(new Set(tags).size, tags.length);
  assert.deepEqual(tags.filter((tag) => !used.has(tag)), []);
});

test('the key has every colour, and the menu only offers tags that places have', () => {
  const { features } = JSON.parse(readFileSync(new URL('../../data/places.geojson', import.meta.url)));
  const used = new Set(features.flatMap((f) => f.properties.tags || []));
  assert.deepEqual(new Set(COLOURS.map(([colour]) => colour)), new Set(KINDS.map(([, colour]) => colour)));
  assert.deepEqual(OFFERED.filter((tag) => !used.has(tag)), []);
});
