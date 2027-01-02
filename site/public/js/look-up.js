// Looking up. MapLibre turns the camera round a spot on the ground, and so it can't look level or higher: the camera would be under
// the ground. From STEEPEST on it stays where it is instead and only its head turns, as somebody does who stands in front of
// a tower. The middle of the view is then a point in the air, and the map's own gestures, which all need ground there, are
// off until it looks down again. In a room it is the same whichever way the camera looks, or the first turn would swing it out
// through a wall.
import { lngLatToFlat, flatToLngLat } from './frame.js';
import { elevFlat } from './terrain.js';
import { groundHit } from './scene.js';

export const STEEPEST = 84, // degrees. 0 looks straight down and 90 level
  HIGHEST = 165; // nearly straight up. At 180 left and right would mean nothing
const LOW = 1.2, // metres above the ground that the camera stays at least
  WALL = 3, // and from a wall
  ASIDE = 0.6, // and from what is in a room
  NEAR = 10, // metres to the middle of the view that it stays at least, which is also how much a turn of the wheel moves it
  OUT = 15; // the zoom where it stops, because buildings are too small to look up at
const clamp = (n, least, most) => Math.min(most, Math.max(least, n)),
  rad = (a) => (a * Math.PI) / 180,
  GESTURES = ['dragPan', 'dragRotate', 'touchZoomRotate', 'touchPitch', 'scrollZoom', 'doubleClickZoom', 'keyboard'];
// The way that the camera looks: east, north and up
export const lookWay = (pitch, bearing) => [
  Math.sin(rad(bearing)) * Math.sin(rad(pitch)),
  Math.cos(rad(bearing)) * Math.sin(rad(pitch)),
  -Math.cos(rad(pitch)),
];
const along = (o, d, t) => o.map((v, k) => v + d[k] * t);

// `metres` is how far the camera is from the middle of the view at a zoom, and `zoomAt` the other way round. `ready` is whether the
// heights of the ground are known, `built` the buildings, if they are there, and `still` whether nothing should glide.
// `room` is the box round the room that the camera is in, if it is in one, or true until the room is there.
export function lookUp(map, { metres, zoomAt, ready, built, still, room }) {
  let up = null, // while it looks up: where the eye is, and how far from there the middle of the view is
    flying = null, // while the map goes somewhere by itself, from or to a view that looks up
    easing = 0;
  const can = () => ready() && map.getZoom() >= OUT,
    eyeHere = () => {
      const { lng, lat } = map.getCenter();
      return along(
        [...lngLatToFlat(lng, lat), map.getCenterElevation()],
        lookWay(map.getPitch(), map.getBearing()),
        -metres(map.getZoom()),
      );
    };

  // What MapLibre needs to look from a spot that way
  function from(eye, pitch, bearing, away) {
    const [u, v, elevation] = along(eye, lookWay(pitch, bearing), away);
    return { center: flatToLngLat(u, v), elevation, zoom: zoomAt(away), pitch, bearing };
  }
  // The same with the middle of the view on the ground, for which it has to look down
  function lowered(eye, bearing, pitch = STEEPEST) {
    const t = groundHit({ o: eye, d: lookWay(pitch, bearing) }, 20000, -Infinity)?.t ?? 20000;
    return from(eye, pitch, bearing, t);
  }
  function begin(eye, away) {
    map.stop(); // a gesture of its own that goes on
    up = { eye, away: Math.max(NEAR, away) };
    map.setMaxPitch(HIGHEST);
    map.setCenterClampedToGround(false);
    for (const name of GESTURES) map[name].disable();
  }
  function end() {
    up = null;
    for (const name of GESTURES) map[name].enable();
  }
  // Turns the camera: its head when it looks up, and round the middle of the view as the map does otherwise
  function turn(pitch, bearing, data) {
    pitch = clamp(pitch, 0, HIGHEST);
    if ((pitch > STEEPEST || (up && room())) && (up || can())) {
      if (!up) {
        set({ pitch: STEEPEST, bearing }, data);
        begin(eyeHere(), metres(map.getZoom()));
      }
      return set(from(up.eye, pitch, bearing, up.away), data);
    }
    if (up) drop(bearing, data);
    set({ pitch: Math.min(pitch, STEEPEST), bearing }, data);
  }
  // Looks down, and is the map's again
  function drop(bearing, data) {
    set(lowered(up.eye, bearing), data);
    end();
    settle();
  }
  // The middle of the view stays on the ground from now on, as the map does by itself
  function settle() {
    map.setCenterClampedToGround(true);
    map.setMaxPitch(STEEPEST);
  }
  const near = (a, b) => Math.abs(a.lng - b[0]) < 1e-6 && Math.abs(a.lat - b[1]) < 1e-6;
  const set = (to, data) => map.jumpTo(to, data),
    nudge = (pitch, bearing, data) => turn(map.getPitch() + pitch, map.getBearing() + bearing, data);

  // Moves the eye, and not through a wall or into the ground
  function move(eye, data) {
    const way = eye.map((v, k) => v - up.eye[k]),
      far = Math.hypot(...way);
    if (far > 1e-3) {
      const d = way.map((v) => v / far),
        least = room() ? ASIDE : WALL,
        wall = built()?.pick(up.eye, d, far + least);
      if (wall) eye = along(up.eye, d, Math.max(0, wall.t - least));
      const walls = room();
      if (walls?.length) eye = eye.map((v, k) => (k < 2 ? clamp(v, walls[k] + 0.3, walls[k + 3] - 0.3) : v));
    }
    up.eye = [eye[0], eye[1], Math.max(eye[2], elevFlat(eye[0], eye[1]) + LOW)];
    if (zoomAt(up.away) < OUT) return turn(STEEPEST, map.getBearing(), data);
    set(from(up.eye, map.getPitch(), map.getBearing(), up.away), data);
  }
  // As much as so many steps of zoom would. Further out each step is longer
  function forward(steps, data) {
    if (room()) return move(along(up.eye, lookWay(90, map.getBearing()), steps), data); // a pace, along the floor
    const now = Math.max(NEAR, up.away / 2 ** steps),
      by = steps > 0 ? up.away * (1 - 2 ** -steps) : up.away - now;
    up.away = now;
    move(along(up.eye, lookWay(map.getPitch(), map.getBearing()), by), data);
  }
  // Goes on for a moment. `part` gets how much of it is new each time
  function glide(ms, part) {
    cancelAnimationFrame(easing);
    if (still()) return part(1, 1);
    const began = performance.now();
    let before = 0;
    const run = (time) => {
      const t = clamp((time - began) / ms, 0, 1),
        now = t * t * (3 - 2 * t);
      if (t < 1) easing = requestAnimationFrame(run);
      part(now - before, now);
      before = now;
    };
    easing = requestAnimationFrame(run);
  }
  function glideTo(pitch, bearing, ms, data) {
    const a = [map.getPitch(), map.getBearing()],
      round = ((((bearing - a[1]) % 360) + 540) % 360) - 180;
    glide(ms, (_, k) => turn(a[0] + (pitch - a[0]) * k, a[1] + round * k, data));
  }
  const hush = () => cancelAnimationFrame(easing);

  // ---------- a mouse or fingers. Before it looks up, these only watch for a gesture of the map's that tilts as far as it goes
  const canvas = map.getCanvas(),
    down = new Map();
  let held = null; // what the pointers do
  canvas.style.touchAction = 'none'; // MapLibre only says so while its own gestures are on
  const grasp = () => {
    const [a, b] = [...down.values()];
    return b
      ? { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, apart: Math.hypot(b.x - a.x, b.y - a.y) || 1, angle: Math.atan2(b.y - a.y, b.x - a.x) }
      : { ...a };
  };
  const restart = (kind) => (held = down.size ? { kind, at: grasp(), since: grasp(), ours: !!up } : null);
  canvas.addEventListener('pointerdown', (e) => {
    hush();
    if (e.pointerType === 'mouse') down.clear();
    down.set(e.pointerId, { x: e.clientX, y: e.clientY });
    // Ctrl or the right button turns and tilts, as it does on the rest of the map
    restart(e.pointerType !== 'mouse' ? null : e.button === 2 || (e.button === 0 && e.ctrlKey) ? 'tilt' : e.button === 0 ? 'look' : 'none');
  });
  // Once a frame, because each finger has an event of its own, and between the two of them they seem to turn
  let waiting = 0;
  window.addEventListener('pointermove', (e) => {
    if (!down.has(e.pointerId) || !held) return;
    down.set(e.pointerId, { x: e.clientX, y: e.clientY });
    cancelAnimationFrame(waiting);
    waiting = requestAnimationFrame(() => held && moved(e));
  });
  function moved(e) {
    const now = grasp(),
      data = { own: true, originalEvent: e };
    if (!held.kind) {
      // Fingers: one looks around, two together tilt, and two apart or round each other move forwards and turn
      if (!('apart' in now)) held.kind = 'look';
      else if (Math.abs(now.apart - held.since.apart) > 24 || Math.abs(now.angle - held.since.angle) > 0.2) held.kind = 'pinch';
      else if (Math.abs(now.y - held.since.y) > 12) held.kind = 'tilt';
    }
    const by = { x: now.x - held.at.x, y: now.y - held.at.y };
    if (!held.ours) {
      held.at = now;
      // From here on the gesture is ours, until the pointers are lifted
      if (held.kind !== 'tilt' || by.y >= 0 || map.getPitch() < STEEPEST - 0.01 || !can()) return;
      held.ours = true;
      return nudge(-by.y / 2, 0, data);
    }
    if (held.kind === 'look') {
      if (!held.moved && Math.hypot(now.x - held.since.x, now.y - held.since.y) < 8) return; // it may be a click
      held.moved = true;
      // What is under the pointer stays there
      const angle = map.getVerticalFieldOfView() / canvas.clientHeight;
      if (up) nudge(by.y * angle, (-by.x * angle) / Math.max(0.3, Math.sin(rad(map.getPitch()))), data);
    } else if (held.kind === 'tilt') nudge(-by.y / 2, 'apart' in now ? 0 : by.x * 0.8, data);
    else if (held.kind === 'pinch') {
      const round = ((((now.angle - held.at.angle) * 180) / Math.PI + 540) % 360) - 180;
      nudge(0, -round, data);
      if (up) forward(Math.log2(now.apart / held.at.apart), data);
    }
    held.at = now;
  }
  for (const name of ['pointerup', 'pointercancel'])
    window.addEventListener(name, (e) => {
      cancelAnimationFrame(waiting);
      if (held && down.has(e.pointerId)) moved(e); // the last of it
      if (!down.delete(e.pointerId)) return;
      restart(down.size ? 'none' : null); // the finger that is left would make it jump
    });
  canvas.addEventListener('contextmenu', (e) => up && e.preventDefault());
  canvas.addEventListener('dblclick', (e) => up && glide(300, (k) => up && forward(e.shiftKey ? -k : k, { own: true })));

  // ---------- the keyboard, the same keys as on the rest of the map
  map.getCanvasContainer().addEventListener(
    'keydown',
    (e) => {
      if (e.altKey || e.ctrlKey || e.metaKey) return;
      const x = { ArrowLeft: -1, ArrowRight: 1 }[e.key] || 0,
        y = { ArrowUp: 1, ArrowDown: -1 }[e.key] || 0,
        zoom = { '+': 1, '=': 1, '-': -1, _: -1 }[e.key] || 0;
      if (!(x || y || zoom) || !(up || (e.shiftKey && y > 0 && map.getPitch() > STEEPEST - 0.01 && can()))) return;
      e.preventDefault();
      e.stopPropagation();
      const data = { own: true, originalEvent: e };
      if (zoom) glide(300, (k) => up && forward(zoom * k, data));
      else if (e.shiftKey) glideTo(map.getPitch() + y * 10, map.getBearing() + x * 15, 300, data);
      else
        glide(300, (k) => {
          if (!up) return;
          const b = rad(map.getBearing()),
            far = ((room() ? 2 : up.away) * k) / 4;
          move(
            [up.eye[0] + (Math.sin(b) * y + Math.cos(b) * x) * far, up.eye[1] + (Math.cos(b) * y - Math.sin(b) * x) * far, up.eye[2]],
            data,
          );
        });
    },
    true,
  );

  // ---------- the buttons, which call these
  for (const [name, way] of [
    ['zoomIn', 1],
    ['zoomOut', -1],
  ]) {
    const theirs = map[name].bind(map);
    map[name] = (options, data) => {
      if (!up) return theirs(options, data);
      glide(300, (k) => up && forward(way * k, { ...data, own: true }));
      return map;
    };
  }
  // Dragging the compass
  const setPitch = map.setPitch.bind(map);
  map.setPitch = (pitch, data) => {
    if (up || (pitch > STEEPEST && can())) turn(pitch, map.getBearing(), { ...data, own: true });
    else setPitch(pitch, data);
    return map;
  };
  const setBearing = map.setBearing.bind(map);
  map.setBearing = (bearing, data) => {
    if (up) turn(map.getPitch(), bearing, { ...data, own: true });
    else setBearing(bearing, data);
    return map;
  };
  map.on('moveend', () => {
    if (!flying || up || map.isMoving()) return;
    const { then, data, to } = flying;
    flying = null;
    if (map.getPitch() > STEEPEST + 0.01) return begin(eyeHere(), metres(map.getZoom()));
    if (!map.getCenterClampedToGround() && can()) set(lowered(eyeHere(), map.getBearing(), map.getPitch()), data); // somebody can have stopped it in the air
    settle();
    if (room() && can() && (!to || near(map.getCenter(), to))) return begin(eyeHere(), metres(map.getZoom()));
    // It looks up once it is there, unless somebody stopped it on the way. Where the ground is close under it, the map has raised it
    // and it looks lower than it was told to, so that the middle of the view is what says it is there
    if (then && near(map.getCenter(), to)) glideTo(then, map.getBearing(), 700, data);
  });

  return {
    is: () => !!up,
    keeps: () => !!up || !!flying?.jumps, // whether the camera has to be just where it says
    forward,
    glideTo,
    // Puts the eye somewhere, as it looks now
    stand(eye, data) {
      if (up) move(eye, data);
    },
    // Before the map goes somewhere by itself. It `jumps` to a view that looks up, or flies to where that is and `then` looks up.
    // Says whether it comes from the air.
    release({ pitch = 0, then = 0, to = null, jumps = false, data = null } = {}) {
      hush();
      flying = null;
      const was = !!up;
      if (!was && pitch <= STEEPEST && !then && !room()) return false;
      if (was) end();
      else if (pitch > STEEPEST) map.setMaxPitch(HIGHEST);
      flying = { then, to, data, jumps };
      if (jumps) map.setCenterClampedToGround(pitch <= STEEPEST);
      return was;
    },
    // Looks down far enough for the rest of the map to work
    down: () => up && drop(map.getBearing()),
    // After the window has changed size
    again: () => up && set(from(up.eye, map.getPitch(), map.getBearing(), up.away)),
    // An address says where the camera is with a spot on the ground. For one that looks up, that is the spot that it would look at if
    // it looked as low as STEEPEST, which needs nothing more in the address.
    said: () => (up ? { ...lowered(up.eye, map.getBearing(), Math.min(map.getPitch(), STEEPEST)), pitch: map.getPitch() } : null),
    raised(view) {
      if (!(view.pitch > STEEPEST)) return view;
      const { center, zoom, pitch, bearing, ...rest } = view;
      if (!ready()) return { ...rest, center, zoom, pitch: STEEPEST, bearing };
      const at = lngLatToFlat(...center),
        away = metres(zoom),
        eye = along([...at, elevFlat(...at)], lookWay(STEEPEST, bearing), -away);
      return { ...rest, ...from(eye, Math.min(pitch, HIGHEST), bearing, Math.max(NEAR, away)) };
    },
  };
}
