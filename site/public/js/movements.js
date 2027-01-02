// Parts of a building that move at the press of a button, such as a bridge that opens. map-model.json says which features they are
// and how each moves, in the same way as pipeline/movements.py. Nothing here runs while they are at rest.
import { toFlat } from './flat.js';

// The nine numbers, row by row, that turn something by so many degrees about an axis of length 1
function about([x, y, z], degrees) {
  const a = (degrees * Math.PI) / 180,
    c = Math.cos(a),
    s = Math.sin(a),
    k = 1 - c;
  return [c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k];
}
const times = (m, [x, y, z]) => [0, 3, 6].map((r) => m[r] * x + m[r + 1] * y + m[r + 2] * z);

// What to multiply a part's points by, and then to add, when so much of its movement is done
function pose({ turn, itself, slide }, share) {
  if (slide) return [about([0, 0, 1], 0), slide.map((v) => v * share)];
  const round = about(turn.axis, turn.degrees * share);
  if (!itself) {
    const at = times(round, turn.at);
    return [round, turn.at.map((v, k) => v - at[k])];
  }
  const own = about(turn.axis, itself.degrees * share),
    carried = times(
      round,
      itself.at.map((v, k) => v - turn.at[k]),
    ),
    at = times(own, itself.at);
  return [own, turn.at.map((v, k) => v + carried[k] - at[k])];
}

// The same move in the map's own metres, which are turned and stretched a little against the place's
function flat({ turn, itself, slide, ...move }) {
  const spot = ([x, y, z]) => [...toFlat(x, y), z],
    way = ([x, y, z], [e, n]) => {
      const [u, v] = toFlat(e, n),
        [a, b] = toFlat(e + x, n + y);
      return [a - u, b - v, z];
    };
  if (slide) return { ...move, slide: way(slide, [0, 0]) };
  const axis = way(turn.axis, turn.at),
    long = Math.hypot(...axis);
  return {
    ...move,
    turn: { ...turn, at: spot(turn.at), axis: axis.map((v) => v / long) },
    itself: itself && { ...itself, at: spot(itself.at) },
  };
}

// `position` and `look` have where every corner is, and which way it faces, which the movements change, and `box` has the space that
// each feature takes. `moved` is told where a feature has gone: how to get from a point of it to where that was at rest.
export function movementsOf(J, position, look, feature, box, moved) {
  const pos = position.array,
    nor = look.array;
  return (J.movements || []).map(({ moves, ...movement }) => {
    const parts = moves.map(flat).map((move) => {
      const f = J.ids.indexOf(move.feature),
        from = feature.indexOf(f),
        to = feature.lastIndexOf(f) + 1,
        points = pos.slice(from * 3, to * 3),
        ways = nor.slice(from * 4, to * 4);
      // Always from where it was drawn, so that small errors don't add up
      return (share) => {
        const [m, t] = pose(move, share),
          [a, b, c, d, e, g, h, i, j] = m,
          low = [1e9, 1e9, 1e9],
          high = [-1e9, -1e9, -1e9];
        for (let n = 0, p = from * 3, q = from * 4; n < to - from; n++, p += 3, q += 4) {
          const x = points[n * 3],
            y = points[n * 3 + 1],
            z = points[n * 3 + 2],
            u = ways[n * 4],
            v = ways[n * 4 + 1],
            w = ways[n * 4 + 2];
          pos[p] = a * x + b * y + c * z + t[0];
          pos[p + 1] = d * x + e * y + g * z + t[1];
          pos[p + 2] = h * x + i * y + j * z + t[2];
          nor[q] = a * u + b * v + c * w;
          nor[q + 1] = d * u + e * v + g * w;
          nor[q + 2] = h * u + i * v + j * w;
          for (let k = 0; k < 3; k++) {
            if (pos[p + k] < low[k]) low[k] = pos[p + k];
            if (pos[p + k] > high[k]) high[k] = pos[p + k];
          }
        }
        box[f].splice(0, 6, ...low, ...high);
        position.addUpdateRange(from * 3, points.length);
        look.addUpdateRange(from * 4, ways.length);
        position.needsUpdate = look.needsUpdate = true;
        moved(f, m, t);
      };
    });
    const own = J.ids.flatMap((id, f) => (id === movement.building || id.startsWith(`${movement.building}/`) ? [f] : []));
    return {
      ...movement,
      // Whether it looks any different at the end than at the beginning
      shows: moves.some(({ turn, itself, slide }) => slide || itself || turn.degrees % 360),
      to: (share) => parts.forEach((part) => part(share)),
      // The box round the whole building: west, south and bottom, then east, north and top
      space: () => [0, 1, 2, 3, 4, 5].map((k) => Math[k < 3 ? 'min' : 'max'](...own.map((f) => box[f][k]))),
    };
  });
}

// How much of it is done after so much of its time, when it starts and stops gently
const GENTLE = 0.18; // of the time, at each end
export function eased(time) {
  const most = 1 / (1 - GENTLE),
    near = (t) => (most * t * t) / (2 * GENTLE);
  if (time < GENTLE) return near(time);
  if (time > 1 - GENTLE) return 1 - near(1 - time);
  return most * (time - GENTLE / 2);
}

// What a button does. `draw` has the map draw one frame, and is told whether that is the last for now. `changed` is for the words.
// `jumps` says whether the visitor asked for less motion, in which case it goes straight to the other end.
export function control(movement, { draw, changed, jumps }) {
  const { kind, seconds, button, back } = movement,
    there = kind === 'there-and-back';
  let time = 0, // from 0 at one end to 1 at the other
    way = 1,
    turns = 0, // how often it has gone onwards already
    going = 0;
  const show = (last) => {
    movement.to(turns + eased(time));
    draw(last);
  };
  const arrive = () => {
    going = 0;
    time = way > 0 ? 1 : 0;
    if (there) way = -way;
    else [turns, time] = [turns + 1, 0];
    show(true);
    changed();
  };
  const run = () => {
    let before = 0;
    const step = (t) => {
      time += (way * Math.min(0.1, before ? (t - before) / 1000 : 0)) / seconds; // a hidden page gets no frames
      before = t;
      if (way > 0 ? time >= 1 : time <= 0) return arrive();
      show(false);
      going = requestAnimationFrame(step);
    };
    going = requestAnimationFrame(step);
  };
  const halt = () => {
    cancelAnimationFrame(going);
    going = 0;
  };
  return {
    movement,
    get moving() {
      return going !== 0;
    },
    get words() {
      if (going) return 'Stop';
      if (time > 0 && time < 1) return 'Carry on';
      return way < 0 ? back : button;
    },
    press() {
      if (going) {
        halt();
        draw(true);
      } else if (jumps()) return arrive();
      else run();
      changed();
    },
    halt,
  };
}

// "about 15 times as fast as in life", or nothing if that is hardly so
export function pace({ seconds, real_seconds: real }) {
  const times = real / seconds;
  if (!(times >= 1.5)) return '';
  return `About ${times < 10 ? Math.round(times) : Math.round(times / 5) * 5} times as fast as in life`;
}
