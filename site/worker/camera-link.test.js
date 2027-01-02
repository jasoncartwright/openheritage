import test from 'node:test';
import assert from 'node:assert/strict';
import { readView, sayView } from '../public/js/camera-link.js';

const view = { lng: -1.0652781, lat: 53.2641672, zoom: 21.37, bearing: -34.96, pitch: 62 };
const near = (a, b, most) => assert.ok(Math.abs(a - b) <= most, `${a} isn't ${b}`);

test('the camera comes back from an address as it went in', () => {
  assert.equal(sayView(view, 800), '#21.37/53.2641672/-1.0652781/-35/62');
  for (const room of [390, 800, 1300]) {
    const got = readView(sayView(view, room), () => room);
    near(got.zoom, view.zoom, 0.006);
    near(got.center[0], view.lng, 1e-7);
    near(got.center[1], view.lat, 1e-7);
    near(got.bearing, view.bearing, 0.05);
    assert.equal(got.pitch, view.pitch);
  }
});

test('a screen with half the room is twice as far away, so that as much fits', () => {
  assert.equal(readView(sayView(view, 800), () => 400).zoom, 20.37);
});

test('the last two can be left out, and anything else is no camera', () => {
  assert.deepEqual(readView('#12/54.5/-3', () => 800), { center: [-3, 54.5], zoom: 12, bearing: 0, pitch: 0, back: 0, own: true });
  for (const hash of ['', '#', '#main-content', '#12', '#12/54.5', '#1.2.3/54/-3', '#12/95/-3', '#12/54/-3/0/199', '#12/54/-3/0/0/0', '#./54/-3'])
    assert.equal(readView(hash, () => 800), null, hash);
});

test('a camera that looks up has a pitch over 90, and its own room', () => {
  const up = { ...view, pitch: 121.5 };
  assert.equal(sayView(up, 800), '#21.37/53.2641672/-1.0652781/-35/121.5');
  const got = readView(sayView(up, 800), (pitch) => (pitch > 84 ? 400 : 800));
  assert.equal(got.zoom, 20.37);
  assert.equal(got.pitch, 121.5);
});
