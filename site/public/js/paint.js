// Every surface is drawn here in code: no photographs are used as textures.
import * as THREE from '../lib/three.js';
let seed = 1;
export const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
export const reseed = (s) => {
  seed = s;
};
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const shade = (h, k) =>
  `rgb(${hex(h)
    .map((v) => Math.max(0, Math.min(255, (v * k) | 0)))
    .join()})`;
function speckle(g, n, a, amt) {
  const d = g.getImageData(0, 0, n, n),
    p = d.data;
  for (let i = 0; i < p.length; i += 4) {
    const k = 1 + (rnd() - 0.5) * amt;
    p[i] *= k;
    p[i + 1] *= k;
    p[i + 2] *= k;
  }
  g.putImageData(d, 0, 0);
}
function bricks(g, n, cols, mortar, rows, per) {
  g.fillStyle = mortar;
  g.fillRect(0, 0, n, n);
  const h = n / rows,
    w = n / per;
  for (let r = 0; r < rows; r++)
    for (let c = -1; c <= per; c++) {
      g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.88 + rnd() * 0.24);
      g.fillRect((c + (r % 2) * 0.5) * w + 0.7, r * h + 0.7, w - 1.4, h - 1.4);
    }
}
function ashlar(g, n, base, rows, per, line = 0.86) {
  const h = n / rows,
    w = n / per;
  g.fillStyle = shade(base, line);
  g.fillRect(0, 0, n, n);
  for (let r = 0; r < rows; r++)
    for (let c = -1; c <= per; c++) {
      g.fillStyle = shade(base, 0.93 + rnd() * 0.13);
      g.fillRect((c + (r % 2) * 0.5) * w + 1, r * h + 1, w - 1.5, h - 1.5);
    }
}
// Soot and damp that run down a wall in soft, broad patches, so that no one stone stands out. They meet at the edges.
function weathered(g, n) {
  for (let i = 0; i < 26; i++) {
    const x = rnd() * n,
      y = rnd() * n,
      wide = n * (0.04 + rnd() * 0.12),
      dark = rnd() < 0.6;
    for (const a of [x - n, x, x + n])
      for (const b of [y - n, y, y + n]) {
        g.save();
        g.translate(a, b);
        g.scale(1, 1.8);
        const soft = g.createRadialGradient(0, 0, 0, 0, 0, wide);
        soft.addColorStop(0, dark ? 'rgba(40,36,32,.2)' : 'rgba(190,165,130,.14)');
        soft.addColorStop(1, 'rgba(110,100,85,0)');
        g.fillStyle = soft;
        g.fillRect(-wide, -wide, wide * 2, wide * 2);
        g.restore();
      }
  }
}
// Small stones of one colour, none of them big enough to see by itself
function grit(g, n, base) {
  g.fillStyle = base;
  g.fillRect(0, 0, n, n);
  for (let i = 0; i < 9000; i++) {
    g.fillStyle = shade(base, 0.74 + rnd() * 0.5);
    g.fillRect(rnd() * n, rnd() * n, 2 + rnd() * 3, 2 + rnd() * 3);
  }
}
// Rubble: rough stones of all sizes in uneven courses, with wide pale joints. Its rows and edges meet, so that it repeats.
function rubble(g, n, cols, mortar, rows, per) {
  g.fillStyle = mortar;
  g.fillRect(0, 0, n, n);
  const cuts = (parts) => {
    const wide = Array.from({ length: parts }, () => 0.6 + rnd() * 0.8);
    const all = wide.reduce((a, b) => a + b);
    return wide.map((w) => (w / all) * n);
  };
  let y = 0;
  for (const h of cuts(rows)) {
    let x = rnd() * n;
    for (const w of cuts(per)) {
      g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.86 + rnd() * 0.24);
      const [a, b, c, d] = [0, 0, 0, 0].map(() => rnd() * h * 0.22);
      for (const left of [x, x - n]) {
        g.beginPath();
        g.moveTo(left + 1.2 + a, y + 1);
        g.lineTo(left + w - 1.2 - b, y + 1 + b * 0.4);
        g.lineTo(left + w - 1, y + h - 1 - c);
        g.lineTo(left + w - 1.5 - c, y + h - 1);
        g.lineTo(left + 1 + d, y + h - 1 - d * 0.3);
        g.lineTo(left + 1, y + 1 + a);
        g.fill();
      }
      x = (x + w) % n;
    }
    y += h;
  }
  speckle(g, n, 1, 0.1);
}
// Rough stones of all sizes, fitted together in uneven courses. `rows` has to be even, so that the picture repeats.
function fitted(g, n, cols, mortar, rows, per) {
  g.fillStyle = mortar;
  g.fillRect(0, 0, n, n);
  const h = n / rows,
    w = n / per / 2;
  const corners = Array.from({ length: rows }, () =>
    Array.from({ length: per * 2 }, () => [(rnd() - 0.5) * w * 0.9, (rnd() - 0.5) * h * 0.42]),
  );
  const at = (r, k) => {
    const [x, y] = corners[r % rows][k % (per * 2)];
    return [k * w + x, r * h + y];
  };
  for (let r = 0; r < rows; r++)
    for (let k = r % 2; k < per * 2; k += 2) {
      const shape = [at(r, k), at(r, k + 1), at(r, k + 2), at(r + 1, k + 2), at(r + 1, k + 1), at(r + 1, k)];
      const [mx, my] = [0, 1].map((i) => shape.reduce((sum, c) => sum + c[i], 0) / 6);
      g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.92 + rnd() * 0.14);
      const size = 0.86 + rnd() * 0.08;
      for (const dx of [0, -n])
        for (const dy of [0, -n, n]) {
          g.beginPath();
          for (const [x, y] of shape) g.lineTo(mx + (x - mx) * size + dx, my + (y - my) * size + dy);
          g.fill();
        }
    }
  speckle(g, n, 1, 0.1);
}
// Rubble brought roughly to courses: every stone has its own shape, and the rows wander. It repeats on every side.
function courses(g, n, cols, mortar, rows, per) {
  const wide = n / per,
    high = n / rows,
    stones = Array.from({ length: rows * per }, (_, i) => {
      const row = (i / per) | 0;
      return {
        x: ((i % per) + (row % 2) * 0.5 + 0.12 + rnd() * 0.76) * wide,
        y: (row + 0.32 + rnd() * 0.36) * high,
        size: rnd() * 0.28,
        colour: hex(cols[(rnd() * cols.length) | 0]).map(((k) => (v) => v * k)(0.82 + rnd() * 0.3)),
      };
    }),
    joint = hex(mortar),
    d = g.getImageData(0, 0, n, n);
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      const column = (x / wide) | 0,
        row = (y / high) | 0;
      let near = 1e9,
        next = 1e9,
        mine;
      for (let j = row - 2; j <= row + 2; j++)
        for (let i = column - 2; i <= column + 2; i++) {
          const stone = stones[((j + rows) % rows) * per + ((i + per) % per)],
            dx = Math.abs(x - stone.x) % n,
            dy = Math.abs(y - stone.y) % n,
            u = Math.min(dx, n - dx) / wide,
            v = Math.min(dy, n - dy) / high,
            far = (u ** 4 + v ** 4) ** 0.25 - stone.size;
          if (far < near) [next, near, mine] = [near, far, stone];
          else if (far < next) next = far;
        }
      const edge = Math.min(1, (next - near) / 0.13),
        at = (y * n + x) * 4;
      for (let c = 0; c < 3; c++) d.data[at + c] = joint[c] + (mine.colour[c] - joint[c]) * edge;
      d.data[at + 3] = 255;
    }
  g.putImageData(d, 0, 0);
  speckle(g, n, 1, 0.16);
}
// Rough stones of every size and shape, fitted together without courses. Each point is part of the stone whose middle is nearest,
// and the joints are where two are about as near. It meets itself at the edges, so that it repeats.
function wild(g, n, cols, mortar, across) {
  const step = n / across,
    stones = Array.from({ length: across * across }, (_, i) => ({
      x: ((i % across) + 0.05 + rnd() * 0.9) * step,
      y: (((i / across) | 0) + 0.05 + rnd() * 0.9) * step,
      size: rnd() ** 2 * 0.75 * step,
      colour: hex(cols[(rnd() * cols.length) | 0]).map(((k) => (v) => v * k)(0.8 + rnd() * 0.35)),
    })),
    joint = hex(mortar),
    d = g.getImageData(0, 0, n, n);
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      const column = (x / step) | 0,
        row = (y / step) | 0;
      // The sides waver, or the stones would look like a honeycomb
      const turn = (2 * Math.PI) / n,
        u = x + step * (0.12 * Math.sin(turn * 9 * y + 1.7 * Math.sin(turn * 5 * x)) + 0.03 * Math.sin(turn * (23 * y + 13 * x))),
        v = y + step * (0.12 * Math.sin(turn * 8 * x + 1.7 * Math.sin(turn * 6 * y)) + 0.03 * Math.sin(turn * (21 * x - 17 * y)));
      let near = 1e9,
        next = 1e9,
        mine;
      for (let j = row - 2; j <= row + 2; j++)
        for (let i = column - 2; i <= column + 2; i++) {
          const stone = stones[((j + across) % across) * across + ((i + across) % across)],
            dx = Math.abs(u - stone.x),
            dy = Math.abs(v - stone.y),
            far = Math.hypot(Math.min(dx, n - dx) * 0.8, Math.min(dy, n - dy) * 1.25) - stone.size;
          if (far < near) [next, near, mine] = [near, far, stone];
          else if (far < next) next = far;
        }
      const edge = Math.min(1, (next - near) / (step * 0.2)),
        at = (y * n + x) * 4;
      for (let c = 0; c < 3; c++) d.data[at + c] = joint[c] + (mine.colour[c] - joint[c]) * edge;
      d.data[at + 3] = 255;
    }
  g.putImageData(d, 0, 0);
  speckle(g, n, 1, 0.16);
}
// Squared stones of many sizes in rough courses, with the mortar showing between them
function coursed(g, n, cols, mortar, rows, wide = 1.7, vary = 0.22) {
  g.fillStyle = mortar;
  g.fillRect(0, 0, n, n);
  const high = Array.from({ length: rows }, () => 0.7 + rnd() * 0.6),
    all = high.reduce((a, b) => a + b),
    gap = (n / rows) * 0.09;
  let y = 0;
  for (const part of high) {
    const h = (part / all) * n,
      long = Array.from({ length: Math.round(rows / wide) }, () => 0.5 + rnd()),
      sum = long.reduce((a, b) => a + b);
    let x = rnd() * n;
    for (const l of long) {
      const w = (l / sum) * n,
        split = rnd() < 0.14 && h > n / rows; // two thin stones, one on the other
      for (let k = 0; k < (split ? 2 : 1); k++) {
        const t = split ? h / 2 : h,
          c = Math.min(w, t) * 0.14,
          j = () => (rnd() - 0.5) * c * 0.9,
          at = [
            [c, 0],
            [w - gap - c, 0],
            [w - gap, c],
            [w - gap, t - gap - c],
            [w - gap - c, t - gap],
            [c, t - gap],
            [0, t - gap - c],
            [0, c],
          ].map(([a, b]) => [a + j() + x, b + j() + y + k * t]);
        g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 1 - vary / 2 + rnd() * vary);
        for (const dx of [-n, 0]) {
          g.beginPath();
          at.forEach(([a, b], i) => (i ? g.lineTo(a + dx, b) : g.moveTo(a + dx, b)));
          g.fill();
        }
      }
      x += w;
    }
    y += h;
  }
  speckle(g, n, 1, 0.14);
}
function slates(g, n, base, rows, per, spread = 0.34) {
  const h = n / rows,
    w = n / per;
  for (let r = 0; r < rows; r++)
    for (let c = -1; c <= per; c++) {
      const x = (c + (r % 2) * 0.5) * w;
      g.fillStyle = shade(base, 0.97 + (rnd() - 0.5) * spread);
      g.fillRect(x, r * h, w, h);
      g.fillStyle = 'rgba(0,0,0,.28)';
      g.fillRect(x, (r + 1) * h - 1.6, w, 1.6);
      g.fillRect(x, r * h, 1, h);
    }
}
// Wide soft stains over a wall. Whatever goes over one edge comes back at the other.
function blotches(g, n, list) {
  for (const [colour, count, across, strong] of list)
    for (let i = 0; i < count; i++) {
      const x = rnd() * n,
        y = rnd() * n,
        r = n * across * (0.5 + rnd());
      for (const a of [-n, 0, n])
        for (const b of [-n, 0, n]) {
          const soft = g.createRadialGradient(x + a, y + b, 0, x + a, y + b, r);
          soft.addColorStop(0, `rgba(${colour},${strong})`);
          soft.addColorStop(1, `rgba(${colour},0)`);
          g.fillStyle = soft;
          g.fillRect(x + a - r, y + b - r, 2 * r, 2 * r);
        }
    }
}
// Rock without courses or joints. Whatever goes over one edge comes back at the other, so that it repeats without a seam.
function rock(g, n, base, patches, marks) {
  g.fillStyle = base;
  g.fillRect(0, 0, n, n);
  const wrapped = (x, y, draw) => {
    for (const a of [-n, 0, n])
      for (const b of [-n, 0, n]) {
        g.save();
        g.translate(x + a, y + b);
        draw();
        g.restore();
      }
  };
  for (const [colour, count, size, alpha] of patches)
    for (let i = 0; i < count; i++) {
      const w = n * size * (0.4 + rnd()),
        h = w * (0.4 + rnd() * 0.6),
        turn = rnd() * 3.14;
      g.globalAlpha = alpha * (0.5 + rnd() * 0.5);
      g.fillStyle = colour;
      wrapped(rnd() * n, rnd() * n, () => {
        g.beginPath();
        g.ellipse(0, 0, w, h, turn, 0, 6.3);
        g.fill();
      });
    }
  g.globalAlpha = 1;
  if (marks) {
    g.strokeStyle = 'rgba(70,50,25,.22)'; // where a pick has been
    g.lineWidth = n / 300;
    for (let i = 0; i < 420; i++) {
      const l = n * (0.02 + rnd() * 0.03);
      wrapped(rnd() * n, rnd() * n, () => {
        g.beginPath();
        g.moveTo(0, 0);
        g.lineTo(l * 0.6, l);
        g.stroke();
      });
    }
  }
  speckle(g, n, 0, 0.14);
}
// Smooth stone in large blocks: the stains run across the joints, which are fine, and no block stands out from the next.
function smooth(g, n, base, patches, rows, per, joint) {
  rock(g, n, base, patches);
  const h = n / rows,
    w = n / per;
  g.fillStyle = joint;
  for (let r = 0; r < rows; r++) {
    g.fillRect(0, r * h, n, n / 300);
    for (let c = 0; c < per; c++) g.fillRect((c + (r % 2) * 0.5) * w, r * h, n / 340, h);
  }
}
// Old squared stone: courses of different heights and blocks of different lengths. Its colour drifts from one patch to the
// next, so that no block stands out.
function squared(g, n, colours, joint, rows) {
  const heights = Array.from({ length: rows }, () => 0.7 + rnd() * 0.75),
    all = heights.reduce((a, b) => a + b);
  g.fillStyle = joint;
  g.fillRect(0, 0, n, n);
  let y = 0;
  for (const part of heights) {
    const h = (part / all) * n,
      start = rnd() * n;
    for (let x = 0; x < n; ) {
      let w = h * (1.1 + rnd() * 1.7);
      if (n - x - w < h) w = n - x;
      const drift = 0.5 + 0.28 * Math.sin((x / n) * 6.283 + y / 90) + 0.22 * Math.sin((y / n) * 6.283 + 2),
        pick = Math.max(0, Math.min(colours.length - 1, Math.floor((drift + (rnd() - 0.5) * 0.45) * colours.length)));
      g.fillStyle = shade(colours[pick], 0.92 + rnd() * 0.14);
      for (const wrap of [0, -n]) g.fillRect(x + start + wrap + 1, y + 1, w - 2, h - 2);
      x += w;
    }
    y += h;
  }
  speckle(g, n, 0, 0.16);
}
// Rock with a crust of lichen, uneven at every size and without any round marks. It repeats without a seam.
// The first two colours run from bare stone to weathered, `crust` is the dark lichen, `pale` the light one, and `thick`
// says how much of the dark one there is, from 0 to 1.
function crusted(g, _, [bare, worn], crust, pale, thick = 0.42) {
  const n = g.canvas.width; // painted dot by dot, so in the canvas's own size
  const noise = (cells) => {
    const v = Array.from({ length: cells * cells }, rnd);
    return (x, y) => {
      const u = (x / n) * cells,
        w = (y / n) * cells,
        i = Math.floor(u),
        j = Math.floor(w),
        a = (u - i) ** 2 * (3 - 2 * (u - i)),
        b = (w - j) ** 2 * (3 - 2 * (w - j)),
        at = (p, q) => v[(((q % cells) + cells) % cells) * cells + (((p % cells) + cells) % cells)];
      return (at(i, j) * (1 - a) + at(i + 1, j) * a) * (1 - b) + (at(i, j + 1) * (1 - a) + at(i + 1, j + 1) * a) * b;
    };
  };
  const layers = (from, many, fall = 1.6) => {
    const all = Array.from({ length: many }, (_, k) => noise(from * 2 ** k));
    return (x, y) => all.reduce((sum, f, k) => sum + (f(x, y) - 0.5) / fall ** k, 0);
  };
  const [tone, patch, light, pit] = [layers(4, 7), layers(34, 4, 1.15), layers(30, 4, 1.2), layers(90, 2)],
    step = (a, b, v) => {
      const t = Math.max(0, Math.min(1, (v - a) / (b - a)));
      return t * t * (3 - 2 * t);
    },
    [one, two, dark, white] = [bare, worn, crust, pale].map(hex),
    d = g.getImageData(0, 0, n, n);
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      const t = step(-0.45, 0.45, tone(x, y)),
        c = step(0.3 - thick, 1.05 - thick, patch(x, y) + 0.45 * tone(y, x)) * 0.45, // small spots, closer together in some places
        w = step(0.35, 0.8, light(x, y)) * 0.35,
        p = 1 - step(0.3, 0.8, pit(x, y)) * 0.3 * step(-0.2, 0.4, tone(y, x)), // more pits in some places than in others
        k = (y * n + x) * 4;
      for (let i = 0; i < 3; i++) {
        let v = one[i] + (two[i] - one[i]) * t;
        v += (dark[i] - v) * c;
        v += (white[i] - v) * w;
        d.data[k + i] = v * p;
      }
      d.data[k + 3] = 255;
    }
  g.putImageData(d, 0, 0);
  speckle(g, n, 0, 0.12);
}
// Straw that hangs down, in a few colours.
function straw(g, n, ground, colours) {
  g.fillStyle = ground;
  g.fillRect(0, 0, n, n);
  for (let i = 0; i < 5200; i++) {
    const x = rnd() * n,
      y = rnd() * n;
    g.strokeStyle = shade(colours[(rnd() * 5) | 0], 0.85 + rnd() * 0.3);
    g.globalAlpha = 0.7;
    g.lineWidth = 1 + rnd();
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + (rnd() - 0.5) * 5, y + 12 + rnd() * 26);
    g.stroke();
  }
  g.globalAlpha = 1;
}
// A tuft of long grass, seen from the side. Its blades fan out from the bottom, and `dry` of them are bent over.
function tuft(g, n, colours, dry) {
  g.clearRect(0, 0, n, n);
  g.lineCap = 'round';
  for (let i = 0; i < 190; i++) {
    const back = i < 70, // the ones behind are darker
      lean = (rnd() - 0.5) * 1.9,
      x = n * (0.5 + (rnd() - 0.5) * 0.5 + lean * 0.06),
      long = n * (0.5 + rnd() * 0.5) * (1 - 0.22 * Math.abs(lean)),
      over = rnd() < dry ? 0.5 + rnd() * 0.5 : rnd() * 0.35, // how far its end hangs
      side = Math.sign(lean) || 1,
      to = [x + lean * long * 0.62 + side * over * n * 0.13, n - long * (1 - over * 0.4)],
      by = [x + lean * long * 0.22, n - long * 0.72];
    g.strokeStyle = shade(colours[(rnd() * colours.length) | 0], (back ? 0.62 : 0.9) + rnd() * 0.25);
    for (let k = 0; k < 3; k++) {
      g.lineWidth = [7, 4.5, 2.5][k];
      const t = [0.45, 0.75, 1][k], // it gets thinner towards its end
        p = (a, b, c) => (1 - t) * (1 - t) * a + 2 * t * (1 - t) * b + t * t * c;
      g.beginPath();
      g.moveTo(x, n);
      g.quadraticCurveTo(x + (by[0] - x) * t, n + (by[1] - n) * t, p(x, by[0], to[0]), p(n, by[1], to[1]));
      g.stroke();
    }
  }
}
function sash(g, x, y, w, h, frame, cols, rows, sill) {
  g.fillStyle = 'rgba(0,0,0,.35)';
  g.fillRect(x - 3, y - 3, w + 6, h + 5);
  g.fillStyle = frame;
  g.fillRect(x, y, w, h);
  const cw = w / cols,
    ch = h / rows;
  for (let i = 0; i < cols; i++)
    for (let j = 0; j < rows; j++) {
      const k = 0.7 + 0.5 * (1 - j / rows) + rnd() * 0.12;
      g.fillStyle = `rgb(${(52 * k) | 0},${(64 * k) | 0},${(74 * k) | 0})`;
      g.fillRect(x + i * cw + 2.5, y + j * ch + 2.5, cw - 5, ch - 5);
    }
  if (sill) {
    g.fillStyle = sill;
    g.fillRect(x - 6, y + h, w + 12, 8);
    g.fillRect(x - 6, y - 14, w + 12, 11);
  }
}
// A white window with a pane of glass at each of these places, as shares of its size: across, down, width and height
function panes(g, n, lights) {
  g.fillStyle = '#f0eee8';
  g.fillRect(0, 0, n, n);
  for (const [x, y, w, h] of lights) {
    const [a, b, c, d] = [x * n, y * n, w * n, h * n],
      k = 0.85 + rnd() * 0.35,
      q = g.createLinearGradient(a, b, a + c, b + d);
    q.addColorStop(0, `rgb(${(66 * k) | 0},${(80 * k) | 0},${(92 * k) | 0})`);
    q.addColorStop(1, `rgb(${(32 * k) | 0},${(39 * k) | 0},${(46 * k) | 0})`);
    g.fillStyle = 'rgba(0,0,0,.3)';
    g.fillRect(a - 4, b - 6, c + 8, d + 10);
    g.fillStyle = q;
    g.fillRect(a, b, c, d);
  }
}
// A door with four panels, and two panes of glass at the top
function panelled(g, n, paint, panel, glass) {
  g.fillStyle = paint;
  g.fillRect(0, 0, n, n);
  for (const y of [0.06, 0.34, 0.7])
    for (const x of [0.12, 0.56]) {
      const h = y === 0.34 ? 0.3 : 0.22;
      g.fillStyle = y < 0.1 ? glass : panel;
      g.fillRect(x * n, y * n, 0.32 * n, h * n);
      g.strokeStyle = 'rgba(255,255,255,.16)';
      g.lineWidth = 4;
      g.strokeRect(x * n, y * n, 0.32 * n, h * n);
    }
  g.fillStyle = '#c9b46a';
  g.beginPath();
  g.arc(n * 0.9, n * 0.55, 9, 0, 7);
  g.fill();
}
function blocks(g, n, cols, rows, per) {
  // squared stone, each block its own shade
  const h = n / rows,
    w = n / per;
  g.fillStyle = shade(cols[1], 0.82);
  g.fillRect(0, 0, n, n);
  for (let r = 0; r < rows; r++)
    for (let c = -1; c <= per; c++) {
      g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.92 + rnd() * 0.16);
      g.fillRect((c + (r % 2) * 0.5) * w + 1.2, r * h + 1.2, w - 2.4, h - 2.4);
    }
}
// Old work, where no two courses or stones are the same size. Each of the `cols` is as likely as the others, and `round`
// is how much the corners have worn. Whatever goes over one edge comes back at the other.
function uneven(g, n, cols, joint, rows, per, { gap = 2, round = 4, vary = 0.4, wander = 0.25 } = {}) {
  g.fillStyle = joint;
  g.fillRect(0, 0, n, n);
  const heights = Array.from({ length: rows }, () => 1 + (rnd() - 0.5) * wander * 2),
    tall = heights.reduce((a, b) => a + b);
  let y = 0;
  for (const height of heights) {
    const h = (height / tall) * n,
      widths = Array.from({ length: per }, () => 1 + (rnd() - 0.5) * vary * 2),
      wide = widths.reduce((a, b) => a + b);
    let x = rnd() * n;
    for (const width of widths) {
      const w = (width / wide) * n;
      g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.88 + rnd() * 0.22);
      const lift = rnd() * gap * 0.6;
      for (const at of [x, x - n]) {
        g.beginPath();
        g.roundRect(at + gap / 2, y + gap / 2 + lift, w - gap, h - gap - lift, round);
        g.fill();
      }
      x = (x + w) % n;
    }
    y += h;
  }
}
// Soft marks that the weather has left, over whatever is there already
function stains(g, n, cols, count, size, alpha) {
  for (let i = 0; i < count; i++) {
    const w = n * size * (0.3 + rnd()),
      h = w * (0.6 + rnd() * 1.6),
      x = rnd() * n,
      y = rnd() * n;
    g.globalAlpha = alpha * (0.4 + rnd() * 0.6);
    g.fillStyle = cols[(rnd() * cols.length) | 0];
    for (const a of [-n, 0, n])
      for (const b of [-n, 0, n]) {
        g.beginPath();
        g.ellipse(x + a, y + b, w, h, 0, 0, 6.3);
        g.fill();
      }
  }
  g.globalAlpha = 1;
}
function tracery(g, n, lights) {
  // pointed lights and foils cut through red stone, leaded glass behind
  g.fillStyle = '#93553f';
  g.fillRect(0, 0, n, n);
  const pane = (path) => {
    g.save();
    g.beginPath();
    path();
    g.clip();
    g.fillStyle = '#39444d';
    g.fillRect(0, 0, n, n);
    for (let i = 0; i < 260; i++) {
      g.fillStyle = ['#46606c', '#5b4a4c', '#3b5148', '#6a6550', '#33414e', '#574057'][(rnd() * 6) | 0];
      g.globalAlpha = 0.5;
      g.fillRect(rnd() * n, rnd() * n, 22, 16);
    }
    g.globalAlpha = 1;
    g.strokeStyle = 'rgba(16,18,20,.7)';
    g.lineWidth = 2;
    for (let y = 0; y < n; y += 24) {
      g.beginPath();
      g.moveTo(0, y);
      g.lineTo(n, y);
      g.stroke();
    }
    g.strokeStyle = '#2a2a28';
    g.lineWidth = 5;
    for (let y = 90; y < n; y += 92) {
      g.beginPath();
      g.moveTo(0, y);
      g.lineTo(n, y);
      g.stroke();
    }
    g.restore();
  };
  const m = n * 0.035,
    W = (n - m) / lights,
    top = lights > 2 ? 0.4 : 0.3;
  for (let i = 0; i < lights; i++) {
    const x0 = m / 2 + i * W + m / 2,
      x1 = x0 + W - m,
      c = (x0 + x1) / 2,
      w = (x1 - x0) / 2,
      t = n * (top + (lights > 2 ? 0.05 * Math.abs(i - 1.5) - 0.025 : 0));
    pane(() => {
      g.moveTo(x0, n * 0.99);
      g.lineTo(x0, t + w * 1.1);
      g.quadraticCurveTo(x0 + w * 0.1, t + w * 0.3, c, t - w * 0.25);
      g.quadraticCurveTo(x1 - w * 0.1, t + w * 0.3, x1, t + w * 1.1);
      g.lineTo(x1, n * 0.99);
    });
  }
  const foil = (x, y, r) => {
    for (let k = 0; k < 4; k++)
      pane(() => {
        const a = (k * Math.PI) / 2 + Math.PI / 4;
        g.arc(x + Math.cos(a) * r * 0.55, y + Math.sin(a) * r * 0.55 * 0.8, r * 0.52, 0, 7);
      });
  };
  if (lights > 2) {
    foil(n * 0.5, n * 0.15, n * 0.1);
    foil(n * 0.27, n * 0.3, n * 0.075);
    foil(n * 0.73, n * 0.3, n * 0.075);
  } else foil(n * 0.5, n * 0.17, n * 0.12);
}
// One colour with a scatter of soft specks in others.
const plain = (g, n, colour, specks, count = 700) => {
  g.fillStyle = colour;
  g.fillRect(0, 0, n, n);
  for (let i = 0; i < count; i++) {
    g.globalAlpha = 0.25;
    g.fillStyle = specks[i % specks.length];
    const size = 1 + rnd() * (count > 2000 ? 2 : 5);
    g.fillRect(rnd() * n, rnd() * n, size, size);
  }
  g.globalAlpha = 1;
};

// Clock dials, and the hands of those that don't turn: how far round from twelve each is, how long, and how wide
const blueDial = (g, n) => {
  g.fillStyle = '#ece8dc';
  g.fillRect(0, 0, n, n);
  g.fillStyle = '#c9b78d';
  for (let i = 0; i < 7; i++)
    for (const x of [0, n - 56]) g.fillRect(x + (x && i % 2 ? 16 : 0), (i * n) / 7 + 2, i % 2 ? 40 : 56, n / 7 - 4);
  g.save();
  g.translate(n / 2, n / 2);
  g.fillStyle = '#a9c6d2';
  g.beginPath();
  g.arc(0, 0, n * 0.33, 0, 7);
  g.fill();
  g.strokeStyle = '#8d7a45';
  g.lineWidth = 7;
  g.stroke();
  g.fillStyle = '#7d6a35';
  for (let i = 0; i < 12; i++) {
    g.rotate(Math.PI / 6);
    g.fillRect(-4, -n * 0.31, 8, i % 3 == 2 ? 34 : 22);
  }
  g.restore();
};
const blackDial = (g, n) => {
  g.fillStyle = '#efece2';
  g.fillRect(0, 0, n, n);
  g.save();
  g.translate(n / 2, n / 2);
  g.fillStyle = '#17191b';
  g.beginPath();
  g.arc(0, 0, n * 0.49, 0, 7);
  g.fill();
  g.strokeStyle = '#efece2';
  g.lineWidth = n * 0.17;
  g.beginPath();
  g.arc(0, 0, n * 0.375, 0, 7);
  g.stroke();
  g.fillStyle = '#17191b';
  for (let i = 0; i < 12; i++) {
    g.rotate(Math.PI / 6);
    // The hours in Roman numerals, too small to read, as strokes
    for (const x of i % 3 === 2 ? [-0.036, 0, 0.036] : [-0.02, 0.02]) g.fillRect((x - 0.009) * n, -0.445 * n, 0.018 * n, 0.14 * n);
  }
  g.restore();
};
const dialHands = (g, n, colour, hands) => {
  g.strokeStyle = colour;
  g.lineCap = 'round';
  for (const [a, l, w] of hands) {
    g.lineWidth = w;
    g.beginPath();
    g.moveTo(n / 2, n / 2);
    g.lineTo(n / 2 + Math.sin(a) * l * n, n / 2 - Math.cos(a) * l * n);
    g.stroke();
  }
};
const P = {
  // [metres per repeat across, up] or 'bay' when the mesh supplies whole window bays
  brick: [2.7, 1.8, (g, n) => bricks(g, n, ['#a4573d', '#94492f', '#ae6547', '#8b4a36', '#a55c40'], '#a08c7a', 24, 12)],
  bluegrey: [2, 2, (g, n) => plain(g, n, '#4b6878', ['#58788a', '#3f5764'])],
  aluminium: [2, 2, (g, n) => plain(g, n, '#b3b7b9', ['#c1c5c7', '#a3a7a9'])],
  polishedmetal: [2, 2, (g, n) => plain(g, n, '#b3b7b9', ['#b6babc', '#b0b4b6'])],
  greenpanel: [2, 2, (g, n) => plain(g, n, '#1c8069', ['#22907a', '#17705c'])],
  bluegreen: [2, 2, (g, n) => plain(g, n, '#8fb8b4', ['#9cc2be', '#82aaa6'])],
  redwash: [2.7, 1.8, (g, n) => bricks(g, n, ['#cb5d42', '#c75a3f', '#ce6045', '#c95c41'], '#bd5339', 24, 12)],
  // each diamond is one repeat wide, so the dark headers meet at its edges
  oldbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#8d5546', '#7d4b41', '#9a604e', '#74473f', '#87574c', '#6a4540'], '#a5968a', 24, 12)],
  wornbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#866455', '#7d5c4f', '#8f6d5d', '#7a5e53', '#8a6858'], '#978a7c', 24, 12)],
  darkbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#604b41', '#57443c', '#69534a', '#544540', '#645048'], '#7a6f65', 24, 12)],
  climbingleaves: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#2f4019';
      g.fillRect(0, 0, n, n);
      const greens = ['#56772c', '#668a34', '#769a3e', '#86aa4a', '#99ba58', '#48661f'];
      for (let i = 0; i < 2600; i++) {
        const [x, y, a, r] = [rnd() * n, rnd() * n, rnd() * 6.3, n * (0.011 + rnd() * 0.01)];
        g.fillStyle = shade(greens[Math.min(5, (i / 2600) * 4 + rnd() * 2) | 0], 0.85 + rnd() * 0.3);
        for (const across of [x, x < r * 2 ? x + n : x - n])
          for (const down of [y, y < r * 2 ? y + n : y - n]) {
            g.beginPath();
            g.ellipse(across, down, r * 1.25, r * 0.8, a, 0, 6.3);
            g.fill();
          }
      }
    },
  ],
  bark: [
    1.2,
    1.6,
    (g, n) => {
      plain(g, n, '#93866f', ['#a89b84', '#776b57'], 900);
      for (let i = 0; i < 260; i++) {
        g.fillStyle = i % 3 ? '#6d614f' : '#b3a78f';
        g.globalAlpha = 0.15 + rnd() * 0.3;
        g.fillRect(rnd() * n, rnd() * n, 1 + rnd() * 3, n * (0.04 + rnd() * 0.14));
      }
      g.globalAlpha = 1;
    },
  ],
  brownsandstone: [3.2, 3.2, (g, n) => ashlar(g, n, '#85705b', 15, 6, 0.8)],
  buffsandstone: [3.2, 3.2, (g, n) => ashlar(g, n, '#94876a', 14, 5, 0.78)],
  lichenedstone: [
    3.2,
    3.2,
    (g, n) => {
      ashlar(g, n, '#8f8e80', 8, 3, 0.7);
      for (const [colour, count, size] of [
        ['#6d7060', 260, 0.05],
        ['#a5a594', 240, 0.04],
        ['#55564e', 160, 0.03],
      ])
        for (let i = 0; i < count; i++) {
          g.fillStyle = colour;
          g.globalAlpha = 0.04 + rnd() * 0.09;
          g.beginPath();
          g.ellipse(rnd() * n, rnd() * n, n * size * (0.3 + rnd()), n * size * (0.5 + rnd() * 1.3), 0, 0, 6.3);
          g.fill();
        }
      g.globalAlpha = 1;
    },
  ],
  brownbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#957558', '#84664d', '#a17e60', '#765c49', '#927053', '#a47359'], '#a5988a', 24, 12)],
  tudorbrick: [
    2.7,
    1.8,
    (g, n) => {
      bricks(g, n, ['#9c6450', '#8b5747', '#a87159', '#80524a', '#95624f', '#754c45'], '#b3a497', 24, 12);
      const h = n / 24,
        w = n / 12;
      for (let r = 0; r < 24; r++) {
        const x = Math.abs(12 - r) / 2;
        for (const at of [x, 12 - x]) {
          g.fillStyle = 'rgba(52,40,44,.36)';
          for (const side of [-n, 0, n]) g.fillRect(at * w - w * 0.25 + side, r * h + 0.7, w * 0.5, h - 1.4);
        }
      }
    },
  ],
  brickwin: [
    'bay',
    0,
    (g, n) => {
      bricks(g, n, ['#a4573d', '#94492f', '#ae6547', '#8b4a36', '#a55c40'], '#a08c7a', 38, 14);
      sash(g, n * 0.34, n * 0.24, n * 0.32, n * 0.52, '#efece2', 3, 4, '#c9bda4');
    },
  ],
  stone: [3.2, 3.2, (g, n) => ashlar(g, n, '#d3c6a6', 10, 5)],
  stonewin: [
    'bay',
    0,
    (g, n) => {
      ashlar(g, n, '#cfc2a4', 10, 5);
      sash(g, n * 0.34, n * 0.24, n * 0.32, n * 0.5, '#f0ede4', 3, 4, '#ded3b8');
    },
  ],
  ashlar: [2.4, 2.4, (g, n) => ashlar(g, n, '#cfc4a8', 6, 3, 0.93)],
  pinkashlar: [2.4, 2.4, (g, n) => blocks(g, n, ['#a6785d', '#986b52', '#b18469', '#8b6350', '#b58c72'], 8, 4)],
  redstone: [2.4, 2.4, (g, n) => blocks(g, n, ['#9c5a43', '#8e4f3b', '#a7654c', '#7f4a3a', '#a86a50'], 8, 4)],
  darkred: [2.4, 2.4, (g, n) => blocks(g, n, ['#76503f', '#6a4638', '#805a48', '#5e4035', '#875f4b'], 8, 4)],
  grinshill: [
    3.2,
    2.8,
    (g, n) =>
      smooth(
        g,
        n,
        '#c4ae8c',
        [
          ['#b19a78', 60, 0.09, 0.22],
          ['#d0be9f', 60, 0.09, 0.25],
          ['#8b7f6c', 30, 0.03, 0.14], // stains
        ],
        7,
        3,
        'rgba(66,50,34,.42)',
      ),
  ],
  greysandstone: [
    3.2,
    2.8,
    (g, n) =>
      smooth(
        g,
        n,
        '#a9a292',
        [
          ['#8f8878', 70, 0.08, 0.3],
          ['#bdb7a8', 70, 0.08, 0.3],
          ['#6f6a5d', 50, 0.03, 0.22], // stains
          ['#c9c9bb', 40, 0.014, 0.4], // lichen
        ],
        8,
        4,
        'rgba(50,44,34,.42)',
      ),
  ],
  carvedgrey: [
    1.6,
    1.6,
    (g, n) =>
      rock(g, n, '#9b958a', [
        ['#857f75', 70, 0.09, 0.25],
        ['#aca69b', 70, 0.08, 0.25],
        ['#c4c3b8', 90, 0.006, 0.45], // lichen
        ['#6d685f', 40, 0.02, 0.2],
      ]),
  ],
  mixedstone: [
    4.8,
    4.8,
    (g, n) => squared(g, n, ['#96604e', '#a06a56', '#985f50', '#a5735f', '#a37c6a', '#a68a78', '#a4958a'], '#836556', 15),
  ],
  steetley: [3.6, 2.8, (g, n) => blocks(g, n, ['#e2d1a4', '#dac897', '#e8dab2', '#d3bf90', '#dfd0a6'], 8, 5)],
  rock: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#8f8c84', [
        ['#6f6d68', 90, 0.07, 0.35],
        ['#aaa69b', 90, 0.06, 0.4],
        ['#c3c3b4', 70, 0.018, 0.6], // lichen
        ['#5d5c55', 60, 0.012, 0.5],
      ]),
  ],
  oldrubble: [4.8, 4.8, (g, n) => courses(g, n, ['#907c74', '#9c897b', '#7c726c', '#a99a87', '#8a7671', '#968a7e', '#a08e7c', '#80736c'], '#84786d', 24, 14)],
  crag: [
    6,
    6,
    (g, n) => {
      // Broken volcanic rock: slanting shards that lie over each other, some catching the light, with weeds in the cracks
      g.fillStyle = '#2f2a25';
      g.fillRect(0, 0, n, n);
      const m = n / 6,
        shard = (x, y, long, wide, turn, colour, edge) => {
          const at = [-1, -0.55, 0.35, 1, 0.5, -0.45].map((u, i) => [u * long * (0.7 + rnd() * 0.45), [0.1, -0.8, -1, -0.1, 0.9, 1][i] * wide * (0.6 + rnd() * 0.6)]);
          for (const a of [x - n, x, x + n])
            for (const b of [y - n, y, y + n]) {
              if (a < -n * 0.3 || a > n * 1.3 || b < -n * 0.3 || b > n * 1.3) continue;
              g.save();
              g.translate(a, b);
              g.rotate(turn);
              g.beginPath();
              at.forEach(([u, v], i) => (i ? g.lineTo(u, v) : g.moveTo(u, v)));
              g.closePath();
              g.fillStyle = colour;
              g.fill();
              if (edge) {
                g.strokeStyle = 'rgba(14,12,10,.55)';
                g.lineWidth = m * 0.022;
                g.stroke();
              }
              g.restore();
            }
        };
      for (let i = 0; i < 1500; i++) {
        const size = i < 260 ? 0.75 : i < 700 ? 0.4 : 0.17,
          light = rnd();
        shard(rnd() * n, rnd() * n, m * size * (0.6 + rnd() * 0.7), m * size * (0.25 + rnd() * 0.3), -0.5 + (rnd() - 0.5) * 0.9, shade(light < 0.12 ? '#6d6357' : light < 0.5 ? '#4a4239' : '#38322c', 0.7 + rnd() * 0.55), rnd() < 0.6);
      }
      for (let i = 0; i < 14; i++) {
        const x = rnd() * n,
          y = rnd() * n;
        for (let k = 0; k < 16; k++) shard(x + (rnd() - 0.5) * m * 0.7, y + (rnd() - 0.5) * m * 0.3, m * 0.07, m * 0.035, rnd() * 3, shade('#6c6a3c', 0.7 + rnd() * 0.5), false);
      }
    },
  ],
  wetrock: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#57503f', [
        ['#3d382e', 90, 0.07, 0.4],
        ['#6f654c', 80, 0.05, 0.4],
        ['#7d6d3e', 60, 0.025, 0.45], // weed
        ['#2f2b25', 60, 0.015, 0.5],
      ]),
  ],
  palegranite: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#a39b8d', [
        ['#8d877b', 80, 0.06, 0.35],
        ['#b8b1a2', 90, 0.04, 0.4],
        ['#b89f8c', 40, 0.05, 0.25], // pink feldspar
        ['#8b8a74', 70, 0.02, 0.4], // lichen
        ['#6f6b62', 50, 0.01, 0.45],
      ]),
  ],
  cutrock: [
    2.4,
    2.4,
    (g, n) =>
      rock(
        g,
        n,
        '#b9a27c',
        [
          ['#a38b63', 60, 0.1, 0.3],
          ['#cbb894', 60, 0.09, 0.35],
          ['#8f7a58', 40, 0.03, 0.25],
        ],
        true,
      ),
  ],
  carved: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#c2b08c', [
        ['#a9966f', 70, 0.08, 0.3],
        ['#d3c4a3', 70, 0.07, 0.35],
        ['#8d8268', 60, 0.02, 0.4],
        ['#c9c9b6', 40, 0.016, 0.5], // lichen
      ]),
  ],
  darkrock: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#64524c', [
        ['#77605a', 80, 0.08, 0.35],
        ['#4a3b37', 80, 0.06, 0.4],
        ['#54604f', 40, 0.05, 0.25], // moss
        ['#92807a', 160, 0.014, 0.35],
        ['#2f2624', 900, 0.006, 0.45], // pits
      ]),
  ],
  carvedred: [
    1.4,
    1.4,
    (g, n) =>
      rock(g, n, '#7f6d4f', [
        ['#86563f', 45, 0.08, 0.22], // where the red stone shows
        ['#5e6239', 130, 0.06, 0.3], // moss
        ['#92835f', 90, 0.05, 0.3],
        ['#959b80', 420, 0.02, 0.24], // grey lichen, and orange
        ['#a08a3c', 170, 0.02, 0.26],
        ['#b0b59c', 1300, 0.006, 0.36],
        ['#3d382b', 3000, 0.0035, 0.42], // pits
      ]),
  ],
  vermic: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#a89f8c';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 900; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          r = n * (0.008 + rnd() * 0.018);
        g.fillStyle = shade(rnd() < 0.55 ? '#5d5749' : '#d2cab6', 0.85 + rnd() * 0.3);
        g.globalAlpha = 0.8;
        g.beginPath();
        g.ellipse(x, y, r, r * (0.5 + rnd() * 0.5), rnd() * 3, 0, 7);
        g.fill();
      }
      g.globalAlpha = 1;
    },
  ],
  flint: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#75654f'; // the mortar, in the shade between them
      g.fillRect(0, 0, n, n);
      const rows = 17,
        high = n / rows;
      for (let row = 0; row < rows; row++)
        for (let x = rnd() * high; x < n; ) {
          const wide = high * (0.8 + rnd() * 0.8),
            stone = rnd();
          g.fillStyle = shade(stone < 0.6 ? '#a08a6c' : stone < 0.85 ? '#8d7f6b' : '#c3b496', 0.8 + rnd() * 0.35);
          for (const left of [0, -n, n]) {
            g.beginPath();
            g.ellipse(left + x + wide / 2, (row + 0.5) * high, wide * 0.44, high * 0.41, (rnd() - 0.5) * 0.5, 0, 7);
            g.fill();
          }
          x += wide;
        }
    },
  ],
  thatch: [3, 3, (g, n) => straw(g, n, '#7d705a', ['#6b5f4b', '#8f8168', '#5a513f', '#a19376', '#75694f'])],
  stillwater: [
    5,
    5,
    (g, n) => {
      g.fillStyle = '#2c3a35';
      g.fillRect(0, 0, n, n);
      // Broken reflections of sky and leaves, in long soft streaks that meet at the edges
      for (let i = 0; i < 420; i++) {
        const [x, y, long] = [rnd() * n, rnd() * n, n * (0.04 + rnd() * 0.13)];
        g.fillStyle = ['#1f2a27', '#1f2a27', '#43584a', '#5c7480', '#7f98a6'][(rnd() * 5) | 0];
        g.globalAlpha = 0.12 + rnd() * 0.25;
        for (const across of [x - n, x, x + n])
          for (const down of [y - n, y, y + n]) {
            g.beginPath();
            g.ellipse(across, down, long, n * (0.003 + long / n / 24), 0, 0, 6.3);
            g.fill();
          }
      }
      g.globalAlpha = 1;
    },
  ],
  larch: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#54381f'; // between the boards
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 12; i++) {
        g.fillStyle = shade('#a87247', 0.82 + rnd() * 0.32);
        g.fillRect(0, (i * n) / 12, n, n / 12 - 2);
      }
    },
  ],
  oldwash: [
    2.7,
    1.8,
    (g, n) => {
      bricks(g, n, ['#8a6255', '#9b7768', '#7d5649', '#a98a7c', '#906a5c'], '#b7a698', 24, 12);
      // What is left of the wash, in soft clouds that meet at the edges
      for (let i = 0; i < 260; i++) {
        const [x, y, r] = [rnd() * n, rnd() * n, n * (0.02 + rnd() * 0.07)];
        g.fillStyle = i % 4 ? '#e2dbd2' : '#8f6a5e';
        g.globalAlpha = 0.05 + rnd() * 0.12;
        for (const across of [x - n, x, x + n])
          for (const down of [y - n, y, y + n]) {
            g.beginPath();
            g.ellipse(across, down, r, r * 0.6, 0, 0, 6.3);
            g.fill();
          }
      }
      g.globalAlpha = 1;
    },
  ],
  palethatch: [3, 3, (g, n) => straw(g, n, '#87775c', ['#6d5e45', '#a3926f', '#594c37', '#bba983', '#7f6f54'])],
  darkthatch: [3, 3, (g, n) => straw(g, n, '#665b4d', ['#5a5043', '#7a6d5b', '#4a4138', '#8a7d69', '#665b4c'])],
  whitewater: [
    3,
    3,
    (g, n) => {
      g.fillStyle = '#a9b4b2';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 3400; i++) {
        const x = rnd() * n,
          y = rnd() * n;
        g.strokeStyle = ['#ffffff', '#f1f5f4', '#dfe7e6', '#7f8d8b', '#c6d0ce'][(rnd() * 5) | 0];
        g.globalAlpha = 0.35 + rnd() * 0.4;
        g.lineWidth = 1 + rnd() * 3;
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + (rnd() - 0.5) * 7, y + 6 + rnd() * 24);
        g.stroke();
      }
      g.globalAlpha = 1;
    },
  ],
  chequer: [
    1.9,
    1.9,
    (g, n) => {
      const c = n / 2;
      for (let a = 0; a < 2; a++)
        for (let b = 0; b < 2; b++) {
          const dark = (a + b) % 2;
          g.save();
          g.beginPath();
          g.rect(a * c, b * c, c, c);
          g.clip();
          g.fillStyle = dark ? '#33241a' : '#84694f';
          g.fillRect(a * c, b * c, c, c);
          for (let i = -c; i < c * 2; i += 9) {
            g.strokeStyle = shade(dark ? '#4a3526' : '#a88a6b', 0.75 + rnd() * 0.45);
            g.lineWidth = 6;
            g.beginPath();
            if (dark) {
              g.moveTo(a * c + i, b * c);
              g.lineTo(a * c + i - c, b * c + c);
            } else {
              g.moveTo(a * c + i - c, b * c);
              g.lineTo(a * c + i, b * c + c);
            }
            g.stroke();
          }
          g.restore();
        }
    },
  ],
  slats: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#2b2421';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 16; i++) {
        g.fillStyle = shade('#6d5648', 0.8 + rnd() * 0.3);
        g.fillRect(0, (i * n) / 16, n, n / 34);
      }
      g.fillStyle = '#8e4f3b';
      g.fillRect(n * 0.47, 0, n * 0.06, n);
    },
  ],
  tracery: [
    'bay',
    0,
    (g, n) => {
      tracery(g, n, 4);
    },
  ],
  slate: [4, 4, (g, n) => slates(g, n, '#737577', 18, 13)],
  darkslate: [4, 4, (g, n) => slates(g, n, '#5f6062', 20, 14, 0.14)],
  tile: [3.2, 3.2, (g, n) => slates(g, n, '#9a5a40', 20, 16)],
  dulltile: [3.2, 3.2, (g, n) => slates(g, n, '#77574a', 20, 16)],
  darkredtile: [3.2, 3.2, (g, n) => slates(g, n, '#67524b', 20, 16)],
  browntile: [3.2, 3.2, (g, n) => slates(g, n, '#7d6a58', 20, 16)],
  weatheredtile: [3.2, 3.2, (g, n) => slates(g, n, '#7c4a3a', 20, 16)],
  redbrowntile: [3.2, 3.2, (g, n) => slates(g, n, '#855745', 20, 16)],
  darktile: [3.2, 3.2, (g, n) => slates(g, n, '#5b514a', 20, 16)],
  lead: [
    3,
    3,
    (g, n) => {
      g.fillStyle = '#8f959a';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 5; i++) {
        g.fillStyle = 'rgba(255,255,255,.18)';
        g.fillRect((i * n) / 5, 0, 3, n);
        g.fillStyle = 'rgba(0,0,0,.22)';
        g.fillRect((i * n) / 5 + 3, 0, 3, n);
      }
    },
  ],
  glass: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#b4c9cc';
      g.fillRect(0, 0, n, n);
      g.fillStyle = '#f4f4ee';
      for (const q of [0, 0.5]) {
        g.fillRect(q * n - 5, 0, 10, n);
      }
      g.fillRect(n - 5, 0, 5, n);
      g.fillRect(0, 0, n, 9);
      g.fillRect(0, n - 6, n, 6);
    },
  ],
  white: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#ece8dc';
      g.fillRect(0, 0, n, n);
    },
  ],
  orangebrick: [
    2.7,
    1.8,
    (g, n) => bricks(g, n, ['#c8734a', '#bc673f', '#d0835b', '#b26139', '#c66f47', '#d48f69', '#be6c46'], '#bfa98f', 24, 12),
  ],
  brightorangebrick: [
    2.7,
    1.8,
    (g, n) => bricks(g, n, ['#e2824f', '#d67444', '#ea9363', '#cc6d3e', '#df7d4a', '#ec9d72', '#d87b4a'], '#d8b89a', 24, 12),
  ],
  smoothbuff: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#c4ae8c', [
        ['#b19a78', 60, 0.09, 0.2],
        ['#d0be9f', 60, 0.09, 0.22],
        ['#8b7f6c', 26, 0.03, 0.12], // stains
      ]),
  ],
  lichened: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#aa9b80', [
        ['#93846a', 70, 0.09, 0.3],
        ['#b5a589', 60, 0.08, 0.28],
        ['#c6c4b2', 80, 0.011, 0.5], // lichen
        ['#6f7048', 34, 0.03, 0.22], // moss
        ['#5d5444', 40, 0.02, 0.22],
      ]),
  ],
  fineashlar: [
    3.2,
    2.8,
    (g, n) =>
      smooth(
        g,
        n,
        '#b0a08f',
        [
          ['#9d8c7b', 60, 0.1, 0.25],
          ['#c0b1a0', 60, 0.09, 0.25],
          ['#8f7768', 30, 0.05, 0.18],
        ],
        9,
        4,
        'rgba(70,56,44,.2)',
      ),
  ],
  mossytile: [
    3.2,
    3.2,
    (g, n) => {
      slates(g, n, '#75685a', 20, 16);
      for (let i = 0; i < 420; i++) {
        g.fillStyle = ['#6d7a3a', '#5c6932', '#7f8a46', '#4f5a30'][i % 4];
        g.globalAlpha = 0.25 + rnd() * 0.45;
        const row = Math.floor(rnd() * 20);
        g.fillRect(rnd() * n, ((row + 0.55) * n) / 20, 8 + rnd() * 46, (n / 20) * (0.25 + rnd() * 0.4));
      }
      g.globalAlpha = 1;
    },
  ],
  wornred: [
    3.2,
    2.8,
    (g, n) =>
      smooth(
        g,
        n,
        '#87604f',
        [
          ['#744f40', 70, 0.09, 0.3],
          ['#987262', 60, 0.08, 0.28],
          ['#5f4a3f', 40, 0.03, 0.25],
          ['#a49587', 30, 0.014, 0.35],
        ],
        8,
        4,
        'rgba(45,28,20,.3)',
      ),
  ],
  weatheredslate: [3, 3, (g, n) => slates(g, n, '#a69d8b', 24, 16)],
  stainedgrey: [
    4.2,
    3.6,
    (g, n) =>
      smooth(
        g,
        n,
        '#aaa294',
        [
          ['#8f897a', 60, 0.1, 0.35],
          ['#b3aea0', 60, 0.09, 0.4],
          ['#5d594e', 50, 0.04, 0.28], // soot and damp
          ['#6c7350', 40, 0.03, 0.4], // moss
          ['#a58d80', 40, 0.05, 0.3], // pinker stone
          ['#d2d0c2', 90, 0.01, 0.55], // lichen
        ],
        7,
        4,
        'rgba(38,34,27,.55)',
      ),
  ],
  lichenedcoping: [
    1.8,
    1.8,
    (g, n) =>
      rock(g, n, '#b09a92', [
        ['#97807a', 60, 0.09, 0.3],
        ['#c4b2aa', 60, 0.08, 0.3],
        ['#d6cdc6', 150, 0.012, 0.65], // lichen
        ['#75655d', 60, 0.012, 0.5],
      ]),
  ],
  patchedstone: [
    4.8,
    4.8,
    (g, n) => squared(g, n, ['#8d574c', '#9c675a', '#a57b6f', '#a8948b', '#a39d99', '#b0a9a2', '#98908c'], '#7b6a62', 13),
  ],
  worntarmac: [3, 3, (g, n) => plain(g, n, '#6c6a66', ['#7a7874', '#5e5c59', '#74716a'], 4000)],
  bareearth: [
    2.4,
    2.4,
    (g, n) =>
      rock(g, n, '#64533f', [
        ['#514231', 70, 0.08, 0.25],
        ['#766350', 70, 0.07, 0.25],
        ['#8a633c', 50, 0.01, 0.7], // fallen leaves
        ['#4a382a', 90, 0.012, 0.7],
      ]),
  ],
  freshwhite: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#fafbf9';
      g.fillRect(0, 0, n, n);
    },
  ],
  clockdial: ['bay', 0, blueDial], // for hands that turn
  clock: [
    'bay',
    0,
    (g, n) => {
      blueDial(g, n);
      dialHands(g, n, '#5d5030', [
        [-1.05, 0.17, 10],
        [0.55, 0.26, 7],
      ]);
    },
  ],
  sage: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#414831'; // between the boards
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 12; i++) {
        g.fillStyle = shade('#75805a', 0.92 + rnd() * 0.16);
        g.fillRect((i * n) / 12, 0, n / 12 - 2, n);
      }
    },
  ],
  timber: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#4a3b2b'; // between the boards
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 12; i++) {
        g.fillStyle = shade('#80684c', 0.8 + rnd() * 0.35);
        g.fillRect(0, (i * n) / 12, n, n / 12 - 2);
      }
    },
  ],
  clad: [
    6,
    6,
    (g, n) => {
      g.fillStyle = '#a4a9ab';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 24; i++) {
        g.fillStyle = `rgba(0,0,0,${i % 2 ? 0.1 : 0.02})`;
        g.fillRect((i * n) / 24, 0, n / 24, n);
      }
    },
  ],
  concrete: [
    4,
    4,
    (g, n) => {
      g.fillStyle = '#b1ada3';
      g.fillRect(0, 0, n, n);
    },
  ],
  lancet: [
    'bay',
    0,
    (g, n) => {
      // paired pointed lights in red dressings
      ashlar(g, n, '#d3c6a6', 24, 5);
      const top = n * 0.16,
        bot = n * 0.66,
        w = n * 0.13;
      const light = (x, k, c) => {
        g.fillStyle = c;
        g.beginPath();
        g.moveTo(x - k, bot);
        g.lineTo(x - k, top + k * 2.1);
        g.quadraticCurveTo(x - k, top + k * 0.7, x, top);
        g.quadraticCurveTo(x + k, top + k * 0.7, x + k, top + k * 2.1);
        g.lineTo(x + k, bot);
        g.fill();
      };
      g.fillStyle = '#a3634a';
      g.beginPath();
      g.moveTo(n * 0.2, bot + 12);
      g.lineTo(n * 0.2, n * 0.26);
      g.quadraticCurveTo(n * 0.2, n * 0.13, n * 0.5, n * 0.06);
      g.quadraticCurveTo(n * 0.8, n * 0.13, n * 0.8, n * 0.26);
      g.lineTo(n * 0.8, bot + 12);
      g.fill();
      for (const x of [0.36, 0.64]) {
        light(n * x, w + 6, '#e0d3b2');
        light(n * x, w - 4, '#39424c');
        g.strokeStyle = '#7f7a70';
        g.lineWidth = 2;
        for (let y = top + 60; y < bot; y += 26) {
          g.beginPath();
          g.moveTo(n * x - w + 5, y);
          g.lineTo(n * x + w - 5, y);
          g.stroke();
        }
      }
      g.fillStyle = '#39424c';
      g.beginPath();
      g.arc(n * 0.5, n * 0.155, n * 0.045, 0, 7);
      g.fill();
    },
  ],
  dark: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#2d2a27';
      g.fillRect(0, 0, n, n);
    },
  ],
  // Squared chalk with dark flint nodules among it.
  chalkflint: [
    2.2,
    2.2,
    (g, n) => {
      g.fillStyle = '#a79f8f'; // mortar
      g.fillRect(0, 0, n, n);
      const rows = 16,
        high = n / rows;
      for (let row = 0; row < rows; row++)
        for (let x = rnd() * high; x < n; ) {
          const wide = high * (0.7 + rnd() * 0.9),
            stone = rnd(),
            lift = (rnd() - 0.5) * high * 0.3,
            turn = (rnd() - 0.5) * 0.25;
          g.fillStyle = shade(stone < 0.66 ? '#cdc7b8' : stone < 0.82 ? '#8f8a80' : '#4d4a48', 0.88 + rnd() * 0.24);
          for (const left of [0, -n, n]) {
            // Chalk is squared, and flint is a round nodule.
            g.beginPath();
            if (stone < 0.66) {
              const w = wide * 0.45,
                h = high * (0.36 + rnd() * 0.08);
              const y = (row + 0.5) * high + lift;
              g.moveTo(left + x + wide / 2 - w, y - h * 0.8);
              g.lineTo(left + x + wide / 2 + w * 0.8, y - h);
              g.lineTo(left + x + wide / 2 + w, y + h * 0.7);
              g.lineTo(left + x + wide / 2 - w * 0.8, y + h);
            } else g.ellipse(left + x + wide / 2, (row + 0.5) * high + lift, wide * 0.42, high * 0.36, turn, 0, 7);
            g.fill();
          }
          x += wide;
        }
      speckle(g, n, 1500, 0.1);
    },
  ],
  // Pale carved granite with black specks.
  speckledgranite: [
    0.45,
    0.45,
    (g, n) =>
      rock(g, n, '#cfcfcb', [
        ['#e2e2df', 900, 0.009, 0.5],
        ['#a3a5a5', 1500, 0.0045, 0.7],
        ['#6d6f71', 900, 0.0035, 0.8],
      ]),
  ],
  greenbronze: [
    1.5,
    1.5,
    (g, n) =>
      rock(g, n, '#7fb09a', [
        ['#6a9c86', 70, 0.07, 0.4],
        ['#98c4ae', 60, 0.05, 0.35],
        ['#4f7566', 40, 0.02, 0.35],
      ]),
  ],
  pane: [
    'bay',
    0,
    (g, n) => {
      const sky = g.createLinearGradient(0, 0, n * 0.35, n);
      for (const [at, colour] of [
        [0, '#8c9aa3'],
        [0.35, '#5d6a72'],
        [0.7, '#39434a'],
        [1, '#2b3338'],
      ])
        sky.addColorStop(at, colour);
      g.fillStyle = sky;
      g.fillRect(0, 0, n, n);
      g.fillStyle = 'rgba(214,226,232,.16)'; // the sky, slanting across it
      g.beginPath();
      g.moveTo(n * 0.1, n);
      g.lineTo(n * 0.55, 0);
      g.lineTo(n * 0.85, 0);
      g.lineTo(n * 0.4, n);
      g.fill();
    },
  ],
  diamonds: [
    0.6,
    0.9,
    (g, n) => {
      const cols = ['#2f363b', '#3a4349', '#272d31', '#454e52', '#33393a', '#4c5455'],
        k = n / 6;
      g.fillStyle = '#767b7c';
      g.fillRect(0, 0, n, n);
      for (let r = 0; r < 12; r++) {
        for (let c = 0; c < 6; c++) {
          const x = (c + (r % 2) / 2) * k,
            y = (r * k) / 2;
          g.fillStyle = cols[(rnd() * cols.length) | 0];
          for (const a of [x, x - n])
            for (const b of [y, y - n]) {
              g.beginPath();
              g.moveTo(a + k / 2, b + 5);
              g.lineTo(a + k - 5, b + k / 2);
              g.lineTo(a + k / 2, b + k - 5);
              g.lineTo(a + 5, b + k / 2);
              g.fill();
            }
        }
      }
    },
  ],
  // Septaria, a brown stone in small rough lumps, with broken courses of thin Roman bricks through it, as in Colchester Castle
  septaria: [
    4,
    4,
    (g, n) => {
      const cols = ['#dab27f', '#e8c08d', '#c69e73', '#eac896', '#b39270', '#d0ae82', '#e4ae76', '#bba583', '#ecd3a6'],
        reds = ['#d4704c', '#de8055', '#c26349', '#e2946a', '#b2604a'],
        rows = 34,
        high = n / rows;
      courses(g, n, cols, '#84694c', rows, 22);
      // Most runs of brick are one course high, and some are two. They stop and start again.
      for (let run = 0; run < 42; run++) {
        const from = run * 0.382 * n + rnd() * n * 0.25, // spread out, or they would gather in places that are seen to repeat
          deep = run % 6 ? 1 : 2,
          top = (run % rows) * high;
        for (let k = 0; k < deep; k++) {
          let x = from + rnd() * high * 2;
          const end = x + n * (0.1 + rnd() * 0.3),
            y = top + k * high * 0.62;
          while (x < end) {
            const wide = high * (1.3 + rnd() * 1.5),
              lift = (rnd() - 0.5) * high * 0.16,
              thick = high * (0.34 + rnd() * 0.12);
            for (const a of [x % n, (x % n) - n])
              for (const b of [y, y - n]) {
                g.fillStyle = '#937a5c';
                g.fillRect(a - 1, b + lift - 1, wide + 1, thick + 2.4);
              }
            const red = shade(reds[(rnd() * reds.length) | 0], 0.86 + rnd() * 0.26);
            for (const a of [x % n, (x % n) - n])
              for (const b of [y, y - n]) {
                g.fillStyle = red;
                g.beginPath();
                g.roundRect(a, b + lift, wide - 1.4, thick, 1.5);
                g.fill();
              }
            x += wide;
          }
        }
      }
      stains(g, n, ['#f2d3a4', '#dd9162', '#a98a6c'], 60, 0.07, 0.16); // one part of the wall is paler or redder than the next
      stains(g, n, ['#372a20', '#45362a'], 150, 0.008, 0.6); // holes where stones have gone
      speckle(g, n, 1, 0.2);
    },
  ],
  oldredbrick: [
    1.5,
    1.5,
    (g, n) => {
      const cols = ['#a85e42', '#b0664a', '#a05a42', '#a9604a', '#b46f50', '#98543f'];
      uneven(g, n, cols, '#a38a76', 22, 7, { gap: 2.2, round: 3, vary: 0.2, wander: 0.14 });
      stains(g, n, ['#4e3b34', '#5e463c', '#6b5a50'], 40, 0.08, 0.22); // soot
      stains(g, n, ['#c0a892', '#bb7a58'], 60, 0.03, 0.3); // where the face or the mortar has gone
      speckle(g, n, 0, 0.18);
    },
  ],
  fadedbrick: [
    1.8,
    1.8,
    (g, n) => {
      const cols = ['#a98a78', '#b09482', '#a18270', '#b39c8c', '#a48b7e', '#987a6a'];
      uneven(g, n, cols, '#bdb2a2', 26, 8, { gap: 3, round: 3, vary: 0.2, wander: 0.14 });
      stains(g, n, ['#6b5f56', '#c9bfb0', '#857468'], 90, 0.06, 0.26);
      speckle(g, n, 0, 0.16);
    },
  ],
  limewash: [
    3,
    3,
    (g, n) => {
      g.fillStyle = '#ddd8ca';
      g.fillRect(0, 0, n, n);
      stains(g, n, ['#cdc6b4', '#e9e5da', '#c4bda9', '#e4dfd2'], 120, 0.09, 0.2);
      stains(g, n, ['#a79f8b', '#b5ad99'], 16, 0.02, 0.16); // where it has come away
      g.strokeStyle = 'rgba(96,90,76,.4)'; // cracks
      for (let i = 0; i < 9; i++) {
        let x = n * (0.1 + rnd() * 0.8),
          y = n * (0.1 + rnd() * 0.6);
        g.lineWidth = 0.8 + rnd();
        g.beginPath();
        g.moveTo(x, y);
        for (let k = 0; k < 7; k++) g.lineTo((x += (rnd() - 0.5) * n * 0.05), (y += rnd() * n * 0.04));
        g.stroke();
      }
      speckle(g, n, 0, 0.08);
    },
  ],
  darkblue: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#1f4a66';
      g.fillRect(0, 0, n, n);
      speckle(g, n, 0, 0.06);
    },
  ],
  flagstone: [
    2.4,
    2.4,
    (g, n) => {
      g.fillStyle = '#94836f';
      g.fillRect(0, 0, n, n);
      stains(g, n, ['#857563', '#a2917c', '#8c8072', '#9c8871'], 160, 0.06, 0.35);
      stains(g, n, ['#6c6154', '#b0a18d'], 90, 0.012, 0.35);
      speckle(g, n, 0, 0.16);
    },
  ],
  yellow: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#e3bd4a';
      g.fillRect(0, 0, n, n);
      speckle(g, n, 0, 0.05);
    },
  ],
  limerubble: [
    3.2,
    3.2,
    (g, n) => {
      const cols = ['#ddd4bf', '#d9cfb9', '#e0d8c4', '#d5cab1', '#dbd1ba', '#cfc4aa'];
      uneven(g, n, cols, '#aa9e82', 17, 8, { gap: 2, round: 7, vary: 0.6, wander: 0.4 });
      stains(g, n, ['#e6dcc6', '#cbbfa4', '#d8ccb2', '#b9ad93'], 170, 0.05, 0.3); // one stone runs into the next
      stains(g, n, ['#5f5a4c', '#6f6853', '#7f7762'], 120, 0.012, 0.36); // pits
      stains(g, n, ['#8a8069', '#777060'], 22, 0.12, 0.14);
      speckle(g, n, 0, 0.18);
    },
  ],
  stainedrubble: [
    3.2,
    3.2,
    (g, n) => {
      const cols = ['#cbb78f', '#c5b088', '#d6c6a2', '#b7a27c', '#c8b590', '#a3937a', '#ddd2b8', '#b3a68e', '#c2a67a'];
      uneven(g, n, cols, '#8e7e5e', 14, 7, { gap: 2.2, round: 7, vary: 0.6, wander: 0.35 });
      stains(g, n, ['#d6c6a2', '#b7a57f', '#c9b792', '#a59676'], 180, 0.055, 0.3); // one stone runs into the next
      stains(g, n, ['#3f3a30', '#544c3c', '#696049'], 120, 0.013, 0.36); // pits
      stains(g, n, ['#5a5344', '#6d6350'], 26, 0.12, 0.17); // black where the rain doesn't wash it
      speckle(g, n, 0, 0.2);
    },
  ],
  oldtile: [
    2.4,
    2.4,
    (g, n) => {
      const cols = ['#5a463b', '#524038', '#614838', '#4c3f39', '#6d4a3c', '#59483c', '#54463f'];
      uneven(g, n, cols, '#2c211d', 20, 14, { gap: 2.4, round: 2, vary: 0.12, wander: 0.05 });
      speckle(g, n, 0, 0.16);
    },
  ],
  headstone: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#c0b9a2';
      g.fillRect(0, 0, n, n);
      stains(g, n, ['#a49e87', '#d0cab4', '#9ba071', '#8b9066', '#d6d1bf'], 240, 0.05, 0.36); // green, and pale where it is dry
      stains(g, n, ['#6b6b52', '#5d5c4c', '#e2dfd0', '#a8a45e'], 150, 0.01, 0.34); // lichen
      speckle(g, n, 0, 0.22);
    },
  ],
  // Flint nodules of every grey, set close in pale mortar.
  greyflint: [
    1.8,
    1.8,
    (g, n) => {
      rock(g, n, '#b3aa97', [
        ['#8d8a83', 520, 0.03, 1],
        ['#5b5a58', 420, 0.028, 1],
        ['#c9c4b8', 260, 0.024, 1],
        ['#3c3d40', 260, 0.024, 1],
        ['#77736b', 260, 0.02, 1],
      ]);
    },
  ],
  gardenbrick: [
    2.7,
    1.8,
    (g, n) => bricks(g, n, ['#9c6a52', '#8a5847', '#a67a62', '#79554a', '#93705e', '#a08672', '#a45c44'], '#a4937e', 24, 12),
  ],
  maroon: [
    2,
    2,
    (g, n) => rock(g, n, '#5a2a2e', [['#66343a', 60, 0.05, 0.4], ['#4c2226', 60, 0.05, 0.4]]),
  ],
  deepblue: [
    2,
    2,
    (g, n) => rock(g, n, '#2f4f97', [['#3b5ca6', 60, 0.05, 0.4], ['#274387', 60, 0.05, 0.4]]),
  ],
  marble: [
    2,
    2,
    (g, n) => rock(g, n, '#dad6cc', [['#e6e3dc', 70, 0.08, 0.35], ['#bfbab0', 60, 0.07, 0.3], ['#aaa59b', 30, 0.05, 0.2]]),
  ],
  portland: [
    2.4,
    2.4,
    (g, n) => {
      ashlar(g, n, '#cfcbbc', 6, 3, 0.93);
      for (let i = 0; i < 40; i++) {
        const x = rnd() * n,
          y = rnd() * n * 0.8,
          h = n * (0.05 + rnd() * 0.15);
        g.fillStyle = `rgba(96, 92, 80, ${0.03 + rnd() * 0.06})`;
        g.fillRect(x, y, n * (0.01 + rnd() * 0.03), h);
      }
    },
  ],
  oldstone: [3.2, 3.2, (g, n) => ashlar(g, n, '#c2b89e', 9, 4)],
  granitecourses: [3.2, 3.2, (g, n) => ashlar(g, n, '#b3b1a8', 8, 4, 0.8)],
  ragstone: [3.2, 3.2, (g, n) => rubble(g, n, ['#afa893', '#a29c8a', '#bab29c', '#97928a', '#b1a78f'], '#c1b9a6', 15, 8)],
  graniterubble: [
    4.6,
    4.6,
    (g, n) => {
      fitted(g, n, ['#ada492', '#a29987', '#b4ab98', '#9a917f', '#afa28c', '#a69c8a'], '#aba18e', 22, 9);
      for (const [colour, count, size] of [
        ['#7d776a', 60, 0.03], // stains
        ['#c9c6b6', 90, 0.014], // lichen
      ])
        for (let i = 0; i < count; i++) {
          g.globalAlpha = 0.06 + rnd() * 0.12;
          g.fillStyle = colour;
          g.beginPath();
          g.ellipse(rnd() * n, rnd() * n, n * size * (0.4 + rnd()), n * size * (0.3 + rnd() * 0.6), rnd() * 3.14, 0, 6.3);
          g.fill();
        }
      g.globalAlpha = 1;
    },
  ],
  pinkstone: [
    3.2,
    3.2,
    (g, n) => {
      blocks(g, n, ['#b0958a', '#a48b7e', '#b9a496', '#988377', '#ad9c90'], 9, 4);
      speckle(g, n, 1, 0.1);
    },
  ],
  // Soot lies thickest along some of the courses, and a block here and there has stayed pale
  blackstone: [
    4,
    3,
    (g, n) => {
      ashlar(g, n, '#7a705d', 10, 5, 0.6);
      const h = n / 10,
        w = n / 5;
      for (let r = 0; r < 10; r++) {
        g.fillStyle = `rgba(22,20,17,${0.05 + rnd() * 0.45})`;
        g.fillRect(0, r * h, n, h * (0.5 + rnd() * 0.5));
        g.fillStyle = 'rgba(176,160,126,0.4)';
        if (rnd() < 0.6) g.fillRect((((rnd() * 4) | 0) + (r % 2) * 0.5) * w + 1, r * h + 1, w - 2, h - 2);
      }
      speckle(g, n, 1, 0.12);
    },
  ],
  buffrag: [3.2, 3.2, (g, n) => coursed(g, n, ['#d6c8ab', '#c7b899', '#e0d3b8', '#b7a98e', '#d2c09c', '#c2b8a4'], '#a39781', 21, 1.6, 0.2)],
  dampstone: [3.2, 3.2, (g, n) => coursed(g, n, ['#8f8064', '#83755c', '#9a8a6c', '#766a54'], '#665a47', 17)],
  caenstone: [2.4, 2.4, (g, n) => ashlar(g, n, '#e3d8bc', 6, 3, 0.9)],
  palegoldenstone: [2.4, 2.4, (g, n) => ashlar(g, n, '#cbb48c', 6, 3, 0.9)],
  warmgranite: [3.2, 3.2, (g, n) => ashlar(g, n, '#c1b6a2', 8, 4, 0.78)],
  granite: [3.2, 3.2, (g, n) => ashlar(g, n, '#8b8a84', 10, 5, 0.72)],
  darkstone: [3.2, 3.2, (g, n) => ashlar(g, n, '#a3927a', 9, 4, 0.8)],
  darkrubble: [3.2, 3.2, (g, n) => rubble(g, n, ['#93846a', '#7d7060', '#a8946f', '#6f6558', '#b09a75'], '#9c8d73', 15, 8)],
  sootyrubble: [
    4.8,
    4.8,
    (g, n) => {
      courses(g, n, ['#907f6c', '#87776a', '#998571', '#7f7165', '#96806f', '#8d7a66', '#a58f76', '#6f645b'], '#7c6e60', 26, 15);
      weathered(g, n);
    },
  ],
  basaltblocks: [
    3.2,
    3.2,
    (g, n) => uneven(g, n, ['#3a3b3b', '#444442', '#32353a', '#4b4945', '#3e3c39', '#35383c'], '#a49e91', 13, 7, { gap: n / 120, round: n / 170, vary: 0.55, wander: 0.35 }),
  ],
  basaltrubble: [
    3.2,
    3.2,
    (g, n) => uneven(g, n, ['#5b5a58', '#696662', '#494a4b', '#78706a', '#6c6864', '#867a73', '#555656'], '#9c9385', 10, 8, { gap: n / 95, round: n / 50, vary: 0.8, wander: 0.6 }),
  ],
  whinstone: [3.2, 3.2, (g, n) => wild(g, n, ['#7d7468', '#857a6d', '#756d63', '#8d8171', '#7b756b', '#827667'], '#9a9184', 17)],
  mixedrubble: [
    3.2,
    3.2,
    (g, n) => {
      rubble(g, n, ['#a0917d', '#948877', '#a99984', '#998675', '#8c8375', '#a48f7b'], '#6f665a', 14, 7);
      blotches(g, n, [['70,64,56', 12, 0.13, 0.28], ['184,164,132', 8, 0.12, 0.25]]);
    },
  ],
  cobbles: [2, 2, (g, n) => rubble(g, n, ['#8f8775', '#7f7766', '#9c9380', '#877e6c', '#776f60'], '#5f5848', 28, 24)],
  setts: [3.2, 3.2, (g, n) => rubble(g, n, ['#77767a', '#6c6d70', '#82807c', '#74706a'], '#5a5752', 20, 11)],
  darkcarving: [2, 2, (g, n) => plain(g, n, '#81786a', ['#968c7c', '#6a6256', '#74705f'], 1500)],
  bronze: [2, 2, (g, n) => plain(g, n, '#4d4a3a', ['#5f6650', '#3b382d'])],
  brownbronze: [2, 2, (g, n) => plain(g, n, '#6b5f48', ['#7f8369', '#524a38'])],
  gold: [2, 2, (g, n) => plain(g, n, '#b8933f', ['#cda850', '#a07c30'])],
  warmrubble: [3.2, 3.2, (g, n) => rubble(g, n, ['#a5875f', '#94764f', '#b3966c', '#8a7258', '#ae8a62'], '#b39c78', 18, 7)],
  warmcourses: [4.8, 4.8, (g, n) => courses(g, n, ['#a18a70', '#927b64', '#ab947a', '#8a7766', '#a88a74', '#97846f', '#9d8579'], '#a08f79', 29, 13)],
  redpaint: [2, 2, (g, n) => plain(g, n, '#a3281f', ['#b23a30', '#8f221b'])],
  pinkrubble: [3.2, 3.2, (g, n) => rubble(g, n, ['#a39382', '#ab998a', '#978a7c', '#9d9080', '#b0a18f'], '#b3a290', 20, 7)],
  tawnystone: [
    4.8,
    4.8,
    (g, n) => {
      rubble(g, n, ['#b8a27e', '#b39d79', '#bca888', '#b09c7c', '#b7a07a', '#ada087'], '#a59475', 20, 6);
      blotches(g, n, [['120,112,98', 9, 0.2, 0.28], ['196,164,112', 9, 0.2, 0.3], ['92,84,72', 8, 0.08, 0.2]]);
    },
  ],
  worngreystone: [
    3.6,
    3.6,
    (g, n) => {
      rubble(g, n, ['#928b7e', '#8c8579', '#979082', '#8a8377', '#948d80', '#99907a'], '#7f786c', 16, 5);
      blotches(g, n, [['84,80,72', 9, 0.18, 0.26], ['160,146,114', 6, 0.16, 0.22]]);
    },
  ],
  palegravel: [2, 2, (g, n) => plain(g, n, '#b9a98c', ['#cdbfa4', '#9d8d72', '#aa9c84'], 6000)],
  greenslate: [4, 4, (g, n) => slates(g, n, '#8b948a', 18, 13)],
  darkbronze: [2, 2, (g, n) => plain(g, n, '#47454c', ['#57555e', '#37353b'])],
  gravel: [2, 2, (g, n) => plain(g, n, '#978c7c', ['#aba08f', '#7f7567', '#8f877b'], 6000)],
  brownrubble: [3.2, 3.2, (g, n) => rubble(g, n, ['#7d675b', '#8a7265', '#705c52', '#927a6b', '#85705f'], '#b0a190', 18, 7)],
  verdigris: [2, 2, (g, n) => plain(g, n, '#6f9484', ['#8fb3a2', '#4e6a5e'])],
  turquoise: [2, 2, (g, n) => plain(g, n, '#4f9c94', ['#63b0a6', '#3f857f'])],
  goldenstone: [3.2, 3.2, (g, n) => ashlar(g, n, '#a8875f', 9, 4, 0.85)],
  sootystone: [3.2, 3.2, (g, n) => ashlar(g, n, '#5a554c', 9, 4, 0.8)],
  pinkgranite: [2.4, 2.4, (g, n) => plain(g, n, '#a77f74', ['#c39c8f', '#7d5e57', '#8f6d64'], 5000)],
  oldwin: [
    'bay',
    0,
    (g, n) => {
      ashlar(g, n, '#cbbfa5', 9, 4);
      sash(g, n * 0.33, n * 0.22, n * 0.34, n * 0.52, '#e9e4d6', 2, 4, '#dcd0b4');
    },
  ],
  render: [
    3,
    3,
    (g, n) => {
      g.fillStyle = '#d9cfba';
      g.fillRect(0, 0, n, n);
    },
  ],
  balustrade: [
    'bay',
    0,
    (g, n) => {
      g.clearRect(0, 0, n, n);
      g.fillStyle = '#cfc4a8';
      g.fillRect(0, 0, n, n * 0.17);
      g.fillRect(0, n * 0.86, n, n * 0.14);
      for (let i = 0; i < 4; i++) {
        const x = ((i + 0.5) * n) / 4;
        g.beginPath();
        g.moveTo(x - 17, n * 0.16);
        g.quadraticCurveTo(x - 12, n * 0.36, x - 34, n * 0.58);
        g.quadraticCurveTo(x - 38, n * 0.74, x - 14, n * 0.87);
        g.lineTo(x + 14, n * 0.87);
        g.quadraticCurveTo(x + 38, n * 0.74, x + 34, n * 0.58);
        g.quadraticCurveTo(x + 12, n * 0.36, x + 17, n * 0.16);
        g.fill();
      }
    },
  ],
  looseleaves: [
    1.6,
    1.6,
    (g, n) => {
      g.clearRect(0, 0, n, n);
      for (let i = 0; i < 1300; i++) {
        g.fillStyle = shade('#5f7d42', 0.6 + rnd() * 0.75);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 9, 5.5, rnd() * 3, 0, 7);
        g.fill();
      }
    },
  ],
  laburnum: [
    1.6,
    1.6,
    (g, n) => {
      g.clearRect(0, 0, n, n);
      for (let i = 0; i < 750; i++) {
        g.fillStyle = shade('#b7c94e', 0.9 + rnd() * 0.5);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 9, 5, rnd() * 3, 0, 7);
        g.fill();
      }
      // the flowers hang in long bunches
      for (let i = 0; i < 200; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          long = n * (0.08 + rnd() * 0.1);
        for (let k = 0; k < 26; k++) {
          g.fillStyle = shade('#ffe838', 0.95 + rnd() * 0.3);
          g.beginPath();
          g.arc(x + (rnd() - 0.5) * 14 * (1 - k / 26), (y + (long * k) / 26) % n, 4, 0, 7);
          g.fill();
        }
      }
    },
  ],
  hedgetop: [
    3.2,
    3.2,
    (g, n) => {
      g.fillStyle = '#4a5830';
      g.fillRect(0, 0, n, n);
      // patches where the clippers went deep and the old wood shows
      for (let i = 0; i < 9; i++) {
        const x = rnd() * n,
          y = rnd() * n;
        for (let k = 0; k < 90; k++) {
          g.fillStyle = shade('#8a6a40', 0.8 + rnd() * 0.4);
          g.fillRect((x + (rnd() + rnd() - 1) * 90 + n) % n, (y + (rnd() + rnd() - 1) * 50 + n) % n, 6, 4);
        }
      }
      for (let i = 0; i < 7000; i++) {
        g.fillStyle = shade('#80904a', 0.65 + rnd() * 0.65);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 4, 2, rnd() * 3, 0, 7);
        g.fill();
      }
    },
  ],
  // box has small leaves, bright where they are new, and yew is nearly black between its needles
  boxhedge: [
    1.2,
    1.2,
    (g, n) => {
      g.fillStyle = '#2f4020';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 9000; i++) {
        g.fillStyle = shade(rnd() < 0.2 ? '#8a9f4c' : '#5f7a36', 0.6 + rnd() * 0.65);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 4, 2.6, rnd() * 3, 0, 7);
        g.fill();
      }
    },
  ],
  yewhedge: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#23331e';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 8000; i++) {
        g.fillStyle = shade('#4a673b', 0.55 + rnd() * 0.75);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 6, 1.4, rnd() * 3, 0, 7);
        g.fill();
      }
    },
  ],
  hedge: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#2c3d22';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 5200; i++) {
        g.fillStyle = shade('#4c6636', 0.6 + rnd() * 0.75);
        g.beginPath();
        g.ellipse(rnd() * n, rnd() * n, 5, 2.6, rnd() * 3, 0, 7);
        g.fill();
      }
    },
  ],
  grass: [
    4,
    4,
    (g, n) => {
      g.fillStyle = '#8b9862';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 14000; i++) {
        g.fillStyle = shade(rnd() < 0.3 ? '#a8a474' : '#84945a', 0.84 + rnd() * 0.32);
        const long = 2 + rnd() * 3; // both ways round, or from afar the blades join up into stripes
        g.fillRect(rnd() * n, rnd() * n, i % 2 ? 2 : long, i % 2 ? long : 2);
      }
    },
  ],
  shortgrass: [
    4,
    4,
    (g, n) => {
      g.fillStyle = '#6d7e4b';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 14000; i++) {
        g.fillStyle = shade(rnd() < 0.3 ? '#868c59' : '#677a48', 0.86 + rnd() * 0.28);
        const long = 2 + rnd() * 3;
        g.fillRect(rnd() * n, rnd() * n, i % 2 ? 2 : long, i % 2 ? long : 2);
      }
    },
  ],
  longgrass: [
    'bay',
    0,
    (g, n) => tuft(g, n, ['#5d7536', '#6f8840', '#83994f', '#4c622b', '#94a35f'], 0.12),
  ],
  drygrass: ['bay', 0, (g, n) => tuft(g, n, ['#a5a05f', '#b9ad78', '#8f8c50', '#7b8545', '#c9bf8e'], 0.7)],
  // Small round clumps of stonecrop, green with rust-red patches
  sedum: [
    3,
    3,
    (g, n) => {
      g.fillStyle = '#5c5a36';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 90; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          red = rnd() < 0.45;
        for (let k = 0; k < 90; k++) {
          const a = rnd() * 6.3,
            r = Math.sqrt(rnd()) * n * 0.09;
          g.fillStyle = shade(
            (red ? ['#7d4a33', '#8c5a3e', '#6f4a32'] : ['#62703a', '#748046', '#545f31'])[(rnd() * 3) | 0],
            0.8 + rnd() * 0.35,
          );
          g.beginPath();
          g.arc((x + Math.cos(a) * r + n) % n, (y + Math.sin(a) * r + n) % n, 2 + rnd() * 4, 0, 6.3);
          g.fill();
        }
      }
    },
  ],
  roughturf: [
    1.5,
    1.5,
    (g, n) => {
      g.fillStyle = '#4b5b29';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 9000; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          a = rnd() * 6.3,
          l = 8 + rnd() * 16;
        g.strokeStyle = shade(['#5f7238', '#6f8142', '#48562a', '#8b8a50'][(rnd() * 4) | 0], 0.8 + rnd() * 0.35);
        g.lineWidth = 1 + rnd() * 1.6;
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
        g.stroke();
      }
    },
  ],
  seaturf: [
    1.5,
    1.5,
    (g, n) => {
      g.fillStyle = '#5b5a36';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 9000; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          a = rnd() * 6.3,
          l = 8 + rnd() * 16;
        g.strokeStyle = shade(['#6a693d', '#7c7746', '#4f5230', '#958a5c'][(rnd() * 4) | 0], 0.8 + rnd() * 0.35);
        g.lineWidth = 1 + rnd() * 1.6;
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
        g.stroke();
      }
    },
  ],
  greybronze: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#5c6262';
      g.fillRect(0, 0, n, n);
    },
  ],
  blackiron: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#232627';
      g.fillRect(0, 0, n, n);
    },
  ],
  weathered: [
    1.6,
    1.6,
    (g, n) =>
      rock(g, n, '#aca188', [
        ['#a08a70', 80, 0.06, 0.2],
        ['#c4b898', 70, 0.05, 0.35],
        ['#7a6c54', 600, 0.005, 0.45],
        ['#80814e', 110, 0.03, 0.4], // moss
      ]),
  ],
  greyboards: [
    4,
    4,
    (g, n) => {
      for (let i = 0; i < 26; i++) {
        const x = (i * n) / 26,
          cut = rnd() * n; // where one board ends and the next begins
        g.fillStyle = shade('#a39b8e', 0.75 + rnd() * 0.42);
        g.fillRect(x, 0, n / 26, cut);
        g.fillStyle = shade('#a39b8e', 0.75 + rnd() * 0.42);
        g.fillRect(x, cut, n / 26, n - cut);
        g.fillStyle = 'rgba(20,18,16,.55)';
        g.fillRect(x, 0, n / 420, n);
        g.fillRect(x, cut, n / 26, n / 500);
      }
      speckle(g, n, 0, 0.08);
    },
  ],
  sarsen: [3.6, 3.6, (g, n) => crusted(g, n, ['#cdc7b6', '#b5ae9b'], '#756c54', '#dedecd', 0.38)],
  rippledsandstone: [2.4, 2.4, (g, n) => crusted(g, n, ['#a58c6c', '#7f6a50'], '#6a6746', '#bba684', 0.2)],
  baresarsen: [3.6, 3.6, (g, n) => crusted(g, n, ['#c2beb3', '#a39e92'], '#7d776a', '#d8d6cc', 0.05)],
  lichenedsarsen: [3.6, 3.6, (g, n) => crusted(g, n, ['#b9b29f', '#9c9582'], '#5f5743', '#cccab6', 0.62)],
  weatheredlog: [1.8, 1.8, (g, n) => crusted(g, n, ['#b39c7c', '#8f7a60'], '#5f4f3e', '#c4b496', 0.1)],
  brownrender: [
    3,
    3,
    (g, n) => {
      rock(g, n, '#a58c73', [
        ['#9a7e68', 60, 0.08, 0.1],
        ['#b59a84', 60, 0.07, 0.1],
        ['#7a6250', 1300, 0.0042, 0.6],
        ['#574536', 420, 0.006, 0.6],
        ['#cdb9a5', 260, 0.003, 0.5],
      ]);
      speckle(g, n, 0, 0.12);
    },
  ],
  stainedconcrete: [2.4, 2.4, (g, n) => crusted(g, n, ['#a48d77', '#8f7a67'], '#7a6552', '#c08a4a', 0.2)],
  louvre: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#ebe7db';
      g.fillRect(0, 0, n, n);
      g.fillStyle = '#33312d';
      g.beginPath();
      g.moveTo(n * 0.26, n * 0.86);
      g.lineTo(n * 0.26, n * 0.42);
      g.arc(n * 0.5, n * 0.42, n * 0.24, Math.PI, 0);
      g.lineTo(n * 0.74, n * 0.86);
      g.fill();
    },
  ],
  iron: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#4d5a50';
      g.fillRect(0, 0, n, n);
    },
  ],
  rose: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#d8697f';
      g.fillRect(0, 0, n, n);
    },
  ],
  // openings: real holes in the walls, these are what sits at the back of them
  sash: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#f1eee4';
      g.fillRect(0, 0, n, n);
      const m = n * 0.055,
        mid = n * 0.5;
      for (const [y0, y1] of [
        [m, mid - n * 0.018],
        [mid + n * 0.018, n - m * 1.3],
      ])
        for (let i = 0; i < 3; i++)
          for (let j = 0; j < 2; j++) {
            const w = (n - 2 * m) / 3,
              h = (y1 - y0) / 2,
              x = m + i * w,
              y = y0 + j * h,
              k = 0.8 + rnd() * 0.45,
              q = g.createLinearGradient(x, y, x + w, y + h);
            q.addColorStop(0, `rgb(${(62 * k) | 0},${(76 * k) | 0},${(88 * k) | 0})`);
            q.addColorStop(1, `rgb(${(30 * k) | 0},${(37 * k) | 0},${(43 * k) | 0})`);
            g.fillStyle = q;
            g.fillRect(x + 5, y + 4, w - 10, h - 8);
          }
      g.fillStyle = 'rgba(0,0,0,.28)';
      g.fillRect(0, 0, n, 9);
      g.fillRect(0, mid + n * 0.016, n, 4);
    },
  ],
  door: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#2f4a3c';
      g.fillRect(0, 0, n, n);
      for (const [x, y, w, h] of [
        [0.12, 0.06, 0.32, 0.22],
        [0.56, 0.06, 0.32, 0.22],
        [0.12, 0.34, 0.32, 0.3],
        [0.56, 0.34, 0.32, 0.3],
        [0.12, 0.7, 0.32, 0.22],
        [0.56, 0.7, 0.32, 0.22],
      ]) {
        g.fillStyle = y < 0.1 ? '#3c464a' : '#263d32';
        g.fillRect(x * n, y * n, w * n, h * n);
        g.strokeStyle = 'rgba(255,255,255,.16)';
        g.lineWidth = 4;
        g.strokeRect(x * n, y * n, w * n, h * n);
      }
      g.fillStyle = '#c9b46a';
      g.beginPath();
      g.arc(n * 0.9, n * 0.55, 9, 0, 7);
      g.fill();
    },
  ],
  brickarch: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#b9a48e';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 15; i++) {
        g.fillStyle = shade(['#b2583a', '#a94f34', '#bb6341'][(rnd() * 3) | 0], 0.92 + rnd() * 0.16);
        const a = (i / 15) * n,
          lean = (i / 14 - 0.5) * n * 0.22;
        g.beginPath();
        g.moveTo(a - lean * 0.5 + 2, 0);
        g.lineTo(a + n / 15 - lean * 0.5 - 1, 0);
        g.lineTo(a + n / 15 + lean * 0.5 - 1, n);
        g.lineTo(a + lean * 0.5 + 2, n);
        g.fill();
      }
    },
  ],
  pot: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#c07a52';
      g.fillRect(0, 0, n, n);
    },
  ],
  cream: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#e9e4d5';
      g.fillRect(0, 0, n, n);
    },
  ],
  darkwood: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#21170f'; // between the boards
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 10; i++) {
        g.fillStyle = shade('#4a3524', 0.8 + rnd() * 0.4);
        g.fillRect((i * n) / 10, 0, n / 10 - 3, n);
      }
    },
  ],
  gilding: [
    1,
    1,
    (g, n) => {
      g.fillStyle = '#c9a040';
      g.fillRect(0, 0, n, n);
      speckle(g, n, 1, 0.08);
    },
  ],
  lattice: [
    0.6,
    0.9,
    (g, n) => {
      const w = n / 5,
        h = n / 6;
      g.fillStyle = '#39434a';
      g.fillRect(0, 0, n, n);
      for (let r = -1; r <= 12; r++)
        for (let c = -1; c <= 5; c++) {
          const x = (c + (r % 2 ? 0.5 : 0)) * w,
            y = (r * h) / 2;
          g.fillStyle = ['#414d54', '#353e45', '#4b5860', '#2f383e'][(((c + 5) % 5) + ((r + 12) % 12) * 3) % 4];
          g.beginPath();
          g.moveTo(x + w / 2, y);
          g.lineTo(x + w, y + h / 2);
          g.lineTo(x + w / 2, y + h);
          g.lineTo(x, y + h / 2);
          g.fill();
        }
      g.strokeStyle = '#8d9396';
      g.lineWidth = 4;
      for (let i = -12; i <= 12; i++)
        for (const way of [-1, 1]) {
          g.beginPath();
          g.moveTo(i * w, way < 0 ? 0 : n);
          g.lineTo((i + 6) * w, way < 0 ? n : 0);
          g.stroke();
        }
      g.fillStyle = '#23282b';
      for (let y = n / 6; y < n; y += n / 3) g.fillRect(0, y - 5, n, 10);
    },
  ],
  blackwood: [
    2,
    2,
    (g, n) => {
      g.fillStyle = '#1b1a19';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 14; i++) {
        g.fillStyle = shade('#33302d', 0.75 + rnd() * 0.5);
        g.fillRect((i * n) / 14, 0, n / 14 - 5, n);
      }
      speckle(g, n, 0, 0.06);
    },
  ],
  leaded: [
    'bay',
    0,
    (g, n) => {
      tracery(g, n, 2);
    },
  ],
  xx: [
    'bay',
    0,
    (g, n) => {
      // two lights and a quatrefoil in stone tracery, with leaded glass
      g.fillStyle = '#cdbf9f';
      g.fillRect(0, 0, n, n);
      const pane = (path) => {
        g.save();
        path();
        g.clip();
        g.fillStyle = '#39444d';
        g.fillRect(0, 0, n, n);
        for (let i = 0; i < 260; i++) {
          g.fillStyle = ['#46606c', '#5b4a4c', '#3b5148', '#6a6550', '#33414e', '#574057'][(rnd() * 6) | 0];
          g.globalAlpha = 0.55;
          g.fillRect(rnd() * n, rnd() * n, 22, 16);
        }
        g.globalAlpha = 1;
        g.strokeStyle = 'rgba(16,18,20,.75)';
        g.lineWidth = 2;
        for (let y = 0; y < n; y += 26) {
          g.beginPath();
          g.moveTo(0, y);
          g.lineTo(n, y);
          g.stroke();
        }
        for (let x = 0; x < n; x += 38) {
          g.beginPath();
          g.moveTo(x, 0);
          g.lineTo(x, n);
          g.stroke();
        }
        g.strokeStyle = '#2a2a28';
        g.lineWidth = 5;
        for (let y = 90; y < n; y += 92) {
          g.beginPath();
          g.moveTo(0, y);
          g.lineTo(n, y);
          g.stroke();
        }
        g.restore();
      };
      for (const x of [0.27, 0.73])
        pane(() => {
          const c = x * n,
            w = n * 0.185,
            t = n * 0.27;
          g.beginPath();
          g.moveTo(c - w, n * 0.985);
          g.lineTo(c - w, t + 60);
          g.quadraticCurveTo(c - w * 0.9, t + 14, c, t - 14);
          g.quadraticCurveTo(c + w * 0.9, t + 14, c + w, t + 60);
          g.lineTo(c + w, n * 0.985);
          g.closePath();
        });
      for (const [a, b] of [
        [0, -1],
        [0, 1],
        [-1, 0],
        [1, 0],
      ])
        pane(() => {
          g.beginPath();
          g.arc(n * 0.5 + a * n * 0.062, n * 0.16 + b * n * 0.042, n * 0.052, 0, 7);
        });
    },
  ],
  limewashed: [2.7, 1.8, (g, n) => bricks(g, n, ['#a08070', '#957363', '#ad9484', '#8d6859', '#b5a192'], '#a99a8b', 24, 12)],
  silvered: [
    2,
    2,
    (g, n) => {
      for (let i = 0; i < 10; i++) {
        g.fillStyle = shade('#958b7b', 0.78 + rnd() * 0.38);
        g.fillRect((i * n) / 10, 0, n / 10 + 1, n);
        g.strokeStyle = 'rgba(60,52,42,.3)';
        g.lineWidth = Math.max(1, n * 0.002);
        for (let k = 0; k < 4; k++) {
          const x = ((i + rnd()) * n) / 10;
          g.beginPath();
          g.moveTo(x, 0);
          g.lineTo(x + (rnd() - 0.5) * n * 0.01, n);
          g.stroke();
        }
        g.fillStyle = 'rgba(45,38,30,.55)';
        g.fillRect((i * n) / 10, 0, n * 0.006, n);
      }
    },
  ],
  stoneslate: [3.6, 3.6, (g, n) => slates(g, n, '#6c675f', 10, 7)],
  darkenedstone: [2.8, 2.8, (g, n) => blocks(g, n, ['#8d8370', '#7e7565', '#978b75', '#6f685b', '#8a7d69'], 8, 4)],
  casement: ['bay', 0, (g, n) => panes(g, n, [[0.06, 0.06, 0.4, 0.88], [0.54, 0.06, 0.4, 0.88]])],
  widewindow: ['bay', 0, (g, n) => panes(g, n, [[0.04, 0.06, 0.58, 0.88], [0.68, 0.36, 0.28, 0.58], [0.68, 0.06, 0.28, 0.24]])],
  reddoor: ['bay', 0, (g, n) => panelled(g, n, '#7a2322', '#651b1b', '#3c464a')],
  whitedoor: ['bay', 0, (g, n) => panelled(g, n, '#e4e1d8', '#d6d2c7', '#4d5a62')],
  navydoor: [
    'bay',
    0,
    (g, n) => {
      g.fillStyle = '#26384a';
      g.fillRect(0, 0, n, n);
      for (const [x, y, w, h] of [
        [0.12, 0.06, 0.32, 0.22],
        [0.56, 0.06, 0.32, 0.22],
        [0.12, 0.34, 0.32, 0.3],
        [0.56, 0.34, 0.32, 0.3],
        [0.12, 0.7, 0.32, 0.22],
        [0.56, 0.7, 0.32, 0.22],
      ]) {
        g.fillStyle = '#1f2f3f';
        g.fillRect(x * n, y * n, w * n, h * n);
        g.strokeStyle = 'rgba(255,255,255,.16)';
        g.lineWidth = 4;
        g.strokeRect(x * n, y * n, w * n, h * n);
      }
      g.fillStyle = '#c9b46a';
      g.beginPath();
      g.arc(n * 0.9, n * 0.55, 9, 0, 7);
      g.fill();
    },
  ],
  blackclockdial: ['bay', 0, blackDial], // for hands that turn
  blackclock: [
    'bay',
    0,
    (g, n) => {
      blackDial(g, n);
      dialHands(g, n, '#d9b64a', [
        [-1.05, 0.22, 0.03 * n],
        [0.55, 0.36, 0.022 * n],
      ]);
    },
  ],
  ballast: [
    1.6,
    1.6,
    (g, n) => {
      g.fillStyle = '#5b4c45';
      g.fillRect(0, 0, n, n);
      const cols = ['#92796e', '#a08a80', '#7b6a64', '#8b8580', '#a98876', '#6d5f5a'];
      for (let i = 0; i < 2600; i++) {
        const x = rnd() * n,
          y = rnd() * n,
          r = 4 + rnd() * 7,
          turn = rnd() * 6;
        g.fillStyle = shade(cols[(rnd() * cols.length) | 0], 0.75 + rnd() * 0.4);
        for (const a of [-n, 0, n])
          for (const b of [-n, 0, n]) {
            g.beginPath();
            for (let k = 0; k < 5; k++) g.lineTo(x + a + r * Math.cos(turn + k * 1.26), y + b + r * 0.8 * Math.sin(turn + k * 1.26));
            g.fill();
          }
      }
    },
  ],
  roundrubble: [
    4,
    4,
    (g, n) => {
      // flat stones of all sizes laid roughly level, grey, buff and rusty, with pale joints and a shadow under each stone
      g.fillStyle = '#8d8678';
      g.fillRect(0, 0, n, n);
      speckle(g, n, 1, 0.2);
      const cols = ['#a29b8d', '#b1aa9c', '#8f887b', '#a3947e', '#857f76', '#bcb6a8', '#96846c', '#9d978c', '#777269'];
      const lay = (x, y, w, h) => {
        const fill = cols[(rnd() * cols.length) | 0],
          k = 0.86 + rnd() * 0.22,
          corners = [];
        for (const [u, v] of [[0, 0.22], [0.12, 0], [0.5, 0], [0.88, 0], [1, 0.25], [1, 0.75], [0.86, 1], [0.45, 1], [0.12, 1], [0, 0.75]])
          corners.push([x + u * w + (rnd() - 0.5) * h * 0.3, y + v * h + (rnd() - 0.5) * h * 0.26]);
        const seed = [0, 1, 2, 3, 4, 5].map(() => rnd());
        for (const a of [-n, 0, n])
          for (const b of [-n, 0, n]) {
            const path = (dx, dy) => {
              g.beginPath();
              corners.forEach(([p, q], i) => g[i ? 'lineTo' : 'moveTo'](p + a + dx, q + b + dy));
              g.closePath();
            };
            path(0.6, 2.2);
            g.fillStyle = 'rgba(42,38,32,.85)';
            g.fill();
            path(0, 0);
            g.fillStyle = shade(fill, k);
            g.fill();
            g.save();
            g.clip();
            g.fillStyle = 'rgba(255,250,235,.16)';
            g.fillRect(x + a - 4, y + b - 3, w + 8, h * 0.3 + 3);
            for (let i = 0; i < 6; i += 2) {
              g.fillStyle = `rgba(${seed[i] < 0.4 ? '58,52,44' : seed[i] < 0.8 ? '205,202,190' : '170,126,72'},.17)`;
              g.beginPath();
              g.ellipse(x + a + seed[i] * w, y + b + seed[i + 1] * h, w * 0.22, h * 0.25, 0, 0, 7);
              g.fill();
            }
            g.restore();
          }
      };
      let y = 0;
      while (y < n) {
        let h = 9 + rnd() * rnd() * 34;
        if (n - y - h < 9) h = n - y; // so that no row is too thin to draw a stone in
        let x = rnd() * 40;
        const end = x + n;
        while (x < end) {
          let w = Math.min(h * (1 + rnd() * 2.6), end - x);
          if (end - x - w < 10) w = end - x;
          if (h > 24 && rnd() < 0.45) {
            const cut = h * (0.35 + rnd() * 0.3);
            lay(x + 1.5, y + 1, w - 3, cut - 2.5);
            lay(x + 1.5, y + cut + 1, w - 3, h - cut - 3);
          } else lay(x + 1.5, y + 1, w - 3, h - 3);
          x += w;
        }
        y += h;
      }
      for (let i = 0; i < 34; i++) {
        const w = 34 + rnd() * 44;
        lay(rnd() * n, rnd() * n, w, w * (0.45 + rnd() * 0.3));
      }
      speckle(g, n, 1, 0.1);
    },
  ],
  darksandstone: [
    1.6,
    1.6,
    (g, n) =>
      rock(g, n, '#7a6f61', [
        ['#655b50', 80, 0.06, 0.4],
        ['#8f8371', 70, 0.05, 0.4],
        ['#4d4740', 400, 0.006, 0.4],
        ['#7c7a52', 40, 0.02, 0.35], // moss
      ]),
  ],
  oldconcrete: [
    8,
    8,
    (g, n) => {
      // the fine level marks of the boards it was cast in, soft dark stains, and lime that has run down from the joints
      g.fillStyle = '#9a968c';
      g.fillRect(0, 0, n, n);
      const boards = 44,
        high = n / boards;
      const soft = (x, y, w, h, colour, strong) => {
        for (const a of [-n, 0, n])
          for (const b of [-n, 0, n]) {
            g.save();
            g.translate(x + a, y + b);
            g.scale(w, h);
            const fade = g.createRadialGradient(0, 0, 0, 0, 0, 1);
            fade.addColorStop(0, `rgba(${colour},${strong})`);
            fade.addColorStop(1, `rgba(${colour},0)`);
            g.fillStyle = fade;
            g.fillRect(-1, -1, 2, 2);
            g.restore();
          }
      };
      for (let i = 0; i < 26; i++) soft(rnd() * n, rnd() * n, n * (0.05 + rnd() * 0.12), n * (0.12 + rnd() * 0.25), '50,47,42', 0.06 + rnd() * 0.13);
      for (let i = 0; i < 14; i++) soft(rnd() * n, rnd() * n, n * (0.04 + rnd() * 0.1), n * (0.1 + rnd() * 0.2), '196,190,176', 0.1 + rnd() * 0.15);
      for (let i = 0; i < 9; i++) soft(rnd() * n, rnd() * n, n * 0.02, n * (0.05 + rnd() * 0.12), '150,104,60', 0.3);
      for (let i = 0; i < boards; i++) {
        g.fillStyle = `rgba(${rnd() < 0.5 ? '40,38,34' : '190,186,176'},${rnd() * 0.13})`;
        g.fillRect(0, i * high, n, high);
        for (let x = 0; x < n; x += n / 8) {
          g.fillStyle = `rgba(30,28,25,${0.12 + rnd() * 0.4})`;
          g.fillRect(x, i * high, n / 8, 1);
        }
      }
      for (let i = 0; i < 12; i++) soft(rnd() * n, rnd() * n, n * (0.01 + rnd() * 0.03), n * (0.08 + rnd() * 0.2), '34,31,28', 0.15 + rnd() * 0.25);
      for (let i = 0; i < 60; i++) {
        const x = rnd() * n,
          y = Math.floor(rnd() * boards) * high,
          long = n * (0.03 + rnd() * rnd() * 0.3);
        soft(x, y + long * 0.5, 1.5 + rnd() * rnd() * 9, long * 0.5, '232,230,222', 0.35 + rnd() * 0.5);
        if (rnd() < 0.4) soft(x + 6, y, 6 + rnd() * 16, 2.5, '232,230,222', 0.6);
      }
      speckle(g, n, 1, 0.1);
    },
  ],
  paving: [3, 3, (g, n) => ashlar(g, n, '#a8a294', 5, 4, 0.9)],
  palesetts: [2.4, 2.4, (g, n) => coursed(g, n, ['#bcae9e', '#b0a294', '#c6b7a5', '#b5a290', '#aaa095'], '#93887b', 24, 1.25)],
  glasswall: [
    3,
    3.6,
    (g, n) => {
      const sky = g.createLinearGradient(0, 0, 0, n);
      sky.addColorStop(0, '#8fa9b3');
      sky.addColorStop(1, '#5f7d89');
      g.fillStyle = sky;
      g.fillRect(0, 0, n, n);
      g.fillStyle = 'rgba(30,48,56,.32)';
      g.fillRect(n * 0.5, 0, n * 0.5, n);
      g.fillStyle = '#c3cac8';
      g.fillRect(0, n * 0.84, n, n * 0.16);
      for (const x of [0, 0.5]) g.fillRect(n * x, 0, n * 0.03, n);
    },
  ],
  brownconcrete: [
    4,
    4,
    (g, n) => {
      g.fillStyle = '#a89a85';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 26; i++) {
        g.fillStyle = `rgba(${i % 2 ? '70,60,46' : '214,200,176'},${0.05 + rnd() * 0.07})`;
        g.fillRect(rnd() * n, 0, n * (0.02 + rnd() * 0.05), n);
      }
    },
  ],
  windowbays: [
    3.3,
    2.9,
    (g, n) => {
      g.fillStyle = '#9b8d78';
      g.fillRect(0, 0, n, n);
      g.fillStyle = '#5d3a2b';
      g.fillRect(n * 0.12, n * 0.1, n * 0.76, n * 0.6);
      g.fillStyle = '#39434a';
      for (const x of [0.16, 0.52]) g.fillRect(n * x, n * 0.15, n * 0.32, n * 0.5);
      g.fillStyle = 'rgba(190,205,212,.35)';
      g.fillRect(n * 0.16, n * 0.15, n * 0.32, n * 0.2);
    },
  ],
  leadpanes: [
    0.9,
    0.9,
    (g, n) => {
      g.fillStyle = '#3a444c';
      g.fillRect(0, 0, n, n);
      for (let i = 0; i < 36; i++) {
        g.fillStyle = ['#46535c', '#2f383f', '#52616a'][i % 3];
        if (rnd() < 0.6) g.fillRect(((i % 6) * n) / 6, (((i / 6) | 0) * n) / 6, n / 6, n / 6);
      }
      g.fillStyle = '#1b1f22';
      for (let i = 0; i < 6; i++) {
        g.fillRect((i * n) / 6, 0, n * 0.022, n);
        g.fillRect(0, (i * n) / 6, n, n * 0.022);
      }
    },
  ],
  goldenrubble: [3, 3, (g, n) => coursed(g, n, ['#cfb78c', '#c2a87c', '#dac7a0', '#b39b74', '#cdb487', '#c9bb9c'], '#a08a66', 18, 1.45, 0.2)],
  darkredbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#80503a', '#714432', '#8b5942', '#653c2c', '#81523c'], '#85705f', 24, 12)],
  darkbrownbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#5f4d3c', '#524233', '#6a5643', '#493b2e', '#625040'], '#75685a', 24, 12)],
  yorkstone: [3, 3, (g, n) => bricks(g, n, ['#857466', '#8f7d6c', '#7a6d62', '#958574', '#7f766c', '#8a7463'], '#645b51', 5, 3)],
  basalt: [4, 4, (g, n) => ashlar(g, n, '#464a50', 5, 3, 0.94)],
  brownsetts: [1.6, 1.6, (g, n) => bricks(g, n, ['#857a6a', '#93866f', '#776e62', '#8b7d73'], '#4d463b', 14, 12)],
  wornflags: [
    3.2,
    3.2,
    (g, n) => {
      const rows = 5,
        h = n / rows;
      g.fillStyle = '#5b4f41';
      g.fillRect(0, 0, n, n);
      for (let r = 0; r < rows; r++)
        for (let x = 0, end; x < n; x = end) {
          end = x + n * (0.16 + rnd() * 0.17);
          if (n - end < n * 0.12) end = n;
          g.fillStyle = shade('#8f7f69', 0.86 + rnd() * 0.28);
          g.fillRect(x + 1.2, r * h + 1.2, end - x - 2.4, h - 2.4);
        }
    },
  ],
  buffgravel: [2.4, 2.4, (g, n) => grit(g, n, '#a8997f')],
  paletarmac: [2.4, 2.4, (g, n) => grit(g, n, '#8a8580')],
  aluminiumlattice: [
    2.4,
    2.4,
    (g, n) => {
      // six-sided cells pressed flat, four across and ten up
      g.clearRect(0, 0, n, n);
      const w = n / 4,
        h = n / 5;
      g.lineWidth = 7;
      for (let r = -1; r < 11; r++)
        for (let c = -1; c < 5; c++) {
          const x = (c + (r % 2 ? 0.5 : 0)) * w,
            y = (r * h) / 2;
          g.strokeStyle = shade('#c9cdcf', 0.8 + rnd() * 0.35);
          g.beginPath();
          g.moveTo(x, y + h * 0.16);
          g.lineTo(x + w / 2, y - h * 0.16);
          g.lineTo(x + w, y + h * 0.16);
          g.moveTo(x, y + h * 0.16);
          g.lineTo(x, y + h * 0.34);
          g.stroke();
        }
    },
  ],
  pebbles: [
    1.6,
    1.6,
    (g, n) => {
      const across = 26,
        w = n / across;
      g.fillStyle = '#857a68';
      g.fillRect(0, 0, n, n);
      for (let r = 0; r < across; r++)
        for (let c = 0; c < across; c++) {
          const x = (c + 0.5 + (rnd() - 0.5) * 0.7) * w,
            y = (r + 0.5 + (rnd() - 0.5) * 0.7) * w,
            colour = shade(['#cfc4ae', '#b8ab94', '#ded5c3', '#a89a84'][(rnd() * 4) | 0], 0.9 + rnd() * 0.2),
            long = w * (0.42 + rnd() * 0.12),
            turn = rnd() * 3;
          for (const dx of [-n, 0, n])
            for (const dy of [-n, 0, n]) {
              if (Math.abs(x + dx - n / 2) > n / 2 + w || Math.abs(y + dy - n / 2) > n / 2 + w) continue;
              g.fillStyle = colour;
              g.beginPath();
              g.ellipse(x + dx, y + dy, long, long * 0.72, turn, 0, 7);
              g.fill();
            }
        }
    },
  ],
  yellowbrick: [2.7, 1.8, (g, n) => bricks(g, n, ['#bd9560', '#ae8653', '#c8a06a', '#a27c4c', '#b98f5a'], '#b3a489', 24, 12)],
};
function painted(list, n, draw) {
  const data = new Uint8Array(n * n * 4 * list.length),
    c = new OffscreenCanvas(n, n),
    g = c.getContext('2d', { willReadFrequently: true });
  list.forEach((k, i) => {
    g.resetTransform();
    g.clearRect(0, 0, n, n);
    g.scale(n / 512, n / 512);
    draw(k, g, 512);
    g.resetTransform();
    if (k !== 'balustrade') {
      reseed(i + 9);
    }
    const d = g.getImageData(0, 0, n, n).data;
    for (let y = 0; y < n; y++) data.set(d.subarray((n - 1 - y) * n * 4, (n - y) * n * 4), (i * n + y) * n * 4);
  });
  return data;
}
function stack(list, n, draw) {
  return stacked(painted(list, n, draw), n);
}
export function stacked(data, n) {
  const t = new THREE.DataArrayTexture(data, n, n, data.length / (n * n * 4));
  t.format = THREE.RGBAFormat;
  t.type = THREE.UnsignedByteType;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.magFilter = THREE.LinearFilter;
  t.generateMipmaps = true;
  t.anisotropy = 8;
  t.needsUpdate = true;
  return t;
}
// A material without a pattern comes as its colour, such as #4d8fb8. A name that isn't known is grey, because a place's files can
// be newer than this page, and one strange material shouldn't stop the whole map.
const pattern = (name) =>
  P[name] ?? [
    1,
    1,
    (g, n) => {
      g.fillStyle = name[0] === '#' ? name : '#8c8c8c';
      g.fillRect(0, 0, n, n);
      speckle(g, n, 1, 0.05);
    },
  ];
// How often each one repeats in a metre, across and up
export const repeats = (names) => names.map(pattern).map(([w, h]) => (w === 'bay' ? [1, 1] : [1 / w, 1 / h]));
export const surfaces = (names, n) => ({ map: stacked(patterns(names, n), n) });
// Their pictures alone, which a worker can paint too
export function patterns(names, n) {
  reseed(77);
  return painted(names, n, (k, g, s) => {
    pattern(k)[2](g, s);
  });
}
// ---- leaves, flowers and twigs: white-ish shapes with alpha, coloured later by the plant library
const leaf = (g, x, y, l, w, a, k) => {
  g.save();
  g.translate(x, y);
  g.rotate(a);
  g.fillStyle = `rgb(${k},${k},${k})`;
  g.beginPath();
  g.moveTo(0, 0);
  g.quadraticCurveTo(w, -l * 0.45, 0, -l);
  g.quadraticCurveTo(-w, -l * 0.45, 0, 0);
  g.fill();
  g.strokeStyle = `rgba(255,255,255,.18)`;
  g.lineWidth = 1.5;
  g.beginPath();
  g.moveTo(0, 0);
  g.lineTo(0, -l * 0.9);
  g.stroke();
  g.restore();
};
const tone = () => (128 + rnd() * 120) | 0;
const disc = (n, r) => {
  const a = rnd() * 6.283,
    q = Math.sqrt(rnd()) * r;
  return [n / 2 + Math.cos(a) * q, n / 2 + Math.sin(a) * q, a, q / r];
};
// Bare branches, for winter. `twigs` splits a branch again and again, each time shorter and thinner.
// It stops where `inside` says that the crown ends.
const twigs = (g, x, y, a, l, w, up, inside) => {
  if (l < 9 || !inside(x, y)) return;
  const q = (150 + rnd() * 70) | 0,
    X = x + Math.cos(a) * l,
    Y = y + Math.sin(a) * l,
    b = a + (rnd() - 0.5) * 0.3;
  g.strokeStyle = `rgb(${q},${q},${q})`;
  g.lineWidth = Math.max(w, 1.5);
  g.beginPath();
  g.moveTo(x, y);
  g.quadraticCurveTo(x + Math.cos(b) * l * 0.5, y + Math.sin(b) * l * 0.5, X, Y);
  g.stroke();
  const lift = (t) => t + (-Math.PI / 2 - t) * up; // twigs turn towards the light
  twigs(g, X, Y, lift(a + (rnd() - 0.5) * 0.35), l * 0.83, w * 0.74, up, inside);
  twigs(g, X, Y, lift(a + (rnd() < 0.5 ? -1 : 1) * (0.4 + rnd() * 0.45)), l * 0.7, w * 0.6, up, inside);
  if (rnd() < 0.45)
    twigs(g, x + (X - x) * 0.55, y + (Y - y) * 0.55, lift(a + (rnd() - 0.5) * 1.7), l * 0.55, w * 0.45, up, inside);
};
// A whole bare tree seen from the side, filling the square: how high the first limbs are, how far up the trunk
// goes before it divides, how steeply limbs rise, and how wide the crown is at each height from 0 to 1.
const bareTree = (first, leader, rise, limbs, wide) => (g, n) => {
  const inside = (x, y) => y > n * 0.02 && Math.abs(x - n / 2) < n * 0.48 * wide(1 - y / n);
  g.fillStyle = '#b4b4b4';
  g.beginPath();
  g.moveTo(n * 0.462, n);
  g.lineTo(n * 0.482, n * (1 - first));
  g.lineTo(n * 0.497, n * (1 - leader));
  g.lineTo(n * 0.503, n * (1 - leader));
  g.lineTo(n * 0.518, n * (1 - first));
  g.lineTo(n * 0.538, n);
  g.fill();
  for (let i = 0; i < limbs; i++) {
    const t = i / (limbs - 1),
      z = first + (leader - first) * t,
      side = i % 2 ? 1 : -1,
      steep = rise + (1.35 - rise) * t * t + (rnd() - 0.5) * 0.2,
      reach = n * 0.5 * wide(Math.min(1, z + 0.12)) * (0.75 + rnd() * 0.25);
    twigs(g, n / 2, n * (1 - z), side > 0 ? -steep : -Math.PI + steep, reach * 0.3, 11 * (1 - t * 0.6), 0.1, inside);
  }
};
const clump = (g, n, many, long, wide) => {
  for (let i = 0; i < many; i++) {
    const t = i / many, // from the back to the front
      a = rnd() * 6.283,
      q = Math.sqrt(rnd()) * n * (0.4 - 0.1 * t) * (1 + 0.12 * Math.sin(a * 5 + 1)),
      x = n / 2 + Math.cos(a) * q,
      y = n / 2 + Math.sin(a) * q * 0.94,
      light = 78 + 95 * t + 70 * (0.5 - y / n) + rnd() * 22,
      along = Math.atan2(y - n * 0.62, x - n / 2) + (rnd() - 0.5) * 1.6; // the way that the spray grows
    for (let k = 0; k < 11; k++) {
      const u = (k / 10 - 0.35) * long * 1.7,
        side = k % 2 ? 1 : -1;
      leaf(
        g,
        x + Math.cos(along) * u,
        y + Math.sin(along) * u,
        long * (0.75 + rnd() * 0.45),
        wide * (0.8 + rnd() * 0.4),
        along + Math.PI / 2 + side * (0.5 + rnd() * 0.6),
        Math.max(40, Math.min(250, light + rnd() * 34 - 17)) | 0,
      );
    }
  }
};
const LEAVES = [
  (g, n) => {
    for (let i = 0; i < 210; i++) {
      const [x, y, a] = disc(n, n * 0.41);
      leaf(g, x, y, 62, 25, a + rnd() * 2, tone());
    }
  },
  (g, n) => {
    for (let i = 0; i < 340; i++) {
      const [x, y, a] = disc(n, n * 0.43);
      leaf(g, x, y, 34, 15, a + rnd() * 3, tone());
    }
  },
  (g, n) => {
    for (let k = 0; k < 26; k++) {
      const [x, y] = disc(n, n * 0.36);
      for (let i = 0; i < 46; i++) {
        const a = rnd() * 6.283,
          l = 34 + rnd() * 34,
          q = tone();
        g.strokeStyle = `rgb(${q},${q},${q})`;
        g.lineWidth = 4.5;
        g.beginPath();
        g.moveTo(x, y);
        g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
        g.stroke();
      }
    }
  },
  (g, n) => {
    for (let s = 0; s < 13; s++) {
      const x0 = n / 2 + (s - 6) * 8,
        tx = n / 2 + (s - 6) * 40,
        ty = 26 + Math.abs(s - 6) * 22;
      for (let t = 0; t < 1; t += 0.022) {
        const x = x0 + (tx - x0) * t,
          y = n - 14 + (ty - n + 14) * t,
          q = tone(),
          l = 34 * (1 - t * 0.45),
          a = Math.atan2(ty - n, tx - x0);
        g.strokeStyle = `rgb(${q},${q},${q})`;
        g.lineWidth = 6;
        for (const d of [-1, 1]) {
          g.beginPath();
          g.moveTo(x, y);
          g.lineTo(x + Math.cos(a + d * 0.85) * l, y + Math.sin(a + d * 0.85) * l);
          g.stroke();
        }
      }
    }
  },
  (g, n) => {
    const br = (x, y, a, l, w) => {
      if (w < 0.9 || l < 9) return;
      const q = (150 + rnd() * 80) | 0;
      g.strokeStyle = `rgb(${q},${q},${q})`;
      g.lineWidth = w;
      g.lineCap = 'round';
      const X = x + Math.cos(a) * l,
        Y = y + Math.sin(a) * l;
      g.beginPath();
      g.moveTo(x, y);
      g.lineTo(X, Y);
      g.stroke();
      br(X, Y, a + 0.1 + rnd() * 0.5, l * 0.8, w * 0.72);
      br(X, Y, a - 0.1 - rnd() * 0.5, l * 0.8, w * 0.72);
      if (rnd() < 0.5) br(X, Y, a + (rnd() - 0.5) * 2, l * 0.6, w * 0.55);
    };
    for (let i = 0; i < 7; i++) br(n / 2 + (rnd() - 0.5) * 60, n / 2 + (rnd() - 0.5) * 60, i * 0.9 + rnd() * 0.4, 62, 9);
  },
  (g, n) => {
    g.fillStyle = '#b0b0b0';
    g.fillRect(0, 0, n, n);
    for (let i = 0; i < 420; i++) {
      const q = (100 + rnd() * 140) | 0;
      g.fillStyle = `rgba(${q},${q},${q},.5)`;
      g.fillRect(rnd() * n, rnd() * n - 30, 3 + rnd() * 7, 30 + rnd() * 90);
    }
  },
  (g, n) => {
    for (let i = 0; i < 70; i++) {
      const [x, y] = disc(n, n * 0.4);
      for (let p = 0; p < 5; p++) {
        const q = (215 + rnd() * 40) | 0;
        g.fillStyle = `rgb(${q},${q},${q})`;
        g.beginPath();
        g.ellipse(x + Math.cos(p * 1.257) * 13, y + Math.sin(p * 1.257) * 13, 13, 9, p * 1.257, 0, 7);
        g.fill();
      }
    }
  },
  (g, n) => {
    g.fillStyle = '#c4c4c4';
    g.beginPath();
    g.moveTo(n / 2, n);
    for (let i = 0; i <= 40; i++) {
      const t = i / 40,
        a = Math.PI * (1 - t),
        r = n * (0.4 + 0.03 * Math.sin(i * 1.9));
      g.lineTo(
        n / 2 + Math.cos(a) * r * (1 - 0.1 * Math.sin(a)),
        n * 0.56 - Math.sin(a) * r * 1.25 + (Math.sin(a) < 0.3 ? 50 * (0.3 - Math.sin(a)) : 0),
      );
    }
    g.fill();
    g.strokeStyle = '#efefef';
    g.lineWidth = 7;
    for (const a of [-1, -0.55, 0, 0.55, 1]) {
      g.beginPath();
      g.moveTo(n / 2, n * 0.95);
      g.quadraticCurveTo(n / 2 + a * 110, n * 0.5, n / 2 + a * 190, n * (0.16 + 0.22 * Math.abs(a)));
      g.stroke();
    }
  },
  (g, n) => {
    for (let i = 0; i < 34; i++) {
      const [x, y] = disc(n, n * 0.42),
        r = 28 + rnd() * 10;
      for (let p = 0; p < 9; p++) {
        const q = (205 + rnd() * 50) | 0;
        g.fillStyle = `rgb(${q},${q},${q})`;
        g.beginPath();
        g.ellipse(x + Math.cos(p * 0.698) * r * 0.62, y + Math.sin(p * 0.698) * r * 0.62, r * 0.5, r * 0.24, p * 0.698, 0, 7);
        g.fill();
      }
      g.fillStyle = '#8a8a8a';
      g.beginPath();
      g.arc(x, y, r * 0.27, 0, 7);
      g.fill();
    }
  },
  (g, n) => {
    for (let s = 0; s < 7; s++) {
      const x = n * (0.14 + s * 0.12) + rnd() * 10,
        h = n * (0.7 + rnd() * 0.25);
      for (let t = 0; t < 1; t += 0.025) {
        const w = 24 * (1 - t * 0.75),
          q = (175 + rnd() * 80) | 0;
        g.fillStyle = `rgb(${q},${q},${q})`;
        g.beginPath();
        g.arc(x + (rnd() - 0.5) * w, n - 40 - h * t * 0.92 + 20, 5 + w * 0.34, 0, 7);
        g.fill();
      }
    }
  },
  (g, n) => {
    for (let i = 0; i < 60; i++) {
      const x = n / 2 + (rnd() - 0.5) * n * 0.34,
        a = (rnd() - 0.5) * 1.05,
        l = n * (0.6 + rnd() * 0.36),
        q = tone();
      g.strokeStyle = `rgb(${q},${q},${q})`;
      g.lineWidth = 5 + rnd() * 6;
      g.beginPath();
      g.moveTo(x, n);
      g.quadraticCurveTo(x + a * l * 0.3, n - l * 0.7, x + a * l, n - l);
      g.stroke();
    }
  },
  (g, n) => {
    for (let i = 0; i < 3; i++) leaf(g, n / 2, n - 6, n * (0.92 - i * 0.06), n * 0.33, (i - 1) * 0.42, 150 + i * 40);
  },
  (g, n) => {
    // a spray of twigs, growing up from the bottom
    const inside = (x, y) => Math.hypot((x - n / 2) / 0.47, (y - n * 0.52) / 0.5) < n || y > n * 0.9;
    for (const a of [-0.45, 0, 0.45]) twigs(g, n / 2, n, -Math.PI / 2 + a + (rnd() - 0.5) * 0.15, n * 0.2, 8, 0.03, inside);
  },
  bareTree(0.2, 0.95, 0.75, 17, (z) => Math.min(1, 2.4 * (1 - z) + 0.1)), // tall, with one trunk most of the way up
  bareTree(0.24, 0.72, 0.5, 13, (z) => Math.sqrt(Math.max(0.05, 1 - ((z - 0.58) / 0.46) ** 2))), // round
  (g, n) => {
    // a shrub, with many stems from the ground
    const inside = (x, y) => Math.hypot((x - n / 2) / 0.48, (y - n * 0.55) / 0.53) < n || y > n * 0.8;
    for (let i = 0; i < 7; i++) twigs(g, n * (0.44 + rnd() * 0.12), n, -Math.PI / 2 + (i - 3) * 0.3, n * 0.2, 7, 0.02, inside);
  },
  (g, n) => {
    // rough grass: thin blades that lean out from the bottom
    const greys = ['#8c8c8c', '#a8a8a8', '#c4c4c4', '#7c7c7c', '#dadada'];
    tuft(g, n, greys, 0.3);
  },
  // One tuft of a tree's crown, seen from the side: many small sprays of leaves, dark inside and below, and light on top.
  (g, n) => clump(g, n, 150, 21, 10),
  (g, n) => clump(g, n, 170, 17, 6.5),
  (g, n) => {
    // the branch of a monkey puzzle, growing up from the bottom: ropes covered in scales, thick as an arm
    const rope = (x, y, a, long, bend, thick, light) => {
      for (let t = 0; t < 1; t += 5 / long) {
        x += Math.cos(a) * 5;
        y += Math.sin(a) * 5;
        a += (bend * 5) / long;
        const q = light + rnd() * 90 - 30,
          r = thick * (1 - 0.35 * t);
        for (const side of [-1, 1]) leaf(g, x, y, r * 1.7, r * 0.85, a + Math.PI / 2 + side * 0.75, q | 0);
      }
    };
    for (let i = 0; i < 9; i++) {
      const side = i % 2 ? 1 : -1,
        up = n * (0.9 - i * 0.075);
      rope(n / 2, up, -Math.PI / 2 + side * 1.15, n * (0.5 - Math.abs(i - 3) * 0.035), -side * 0.75, 17, 125 + rnd() * 30);
    }
    rope(n / 2, n, -Math.PI / 2, n * 0.93, 0.1, 21, 160);
  },
  (g, n) => {
    // one candle of a horse chestnut: a cone of small flowers
    for (let i = 0; i < 260; i++) {
      const t = Math.sqrt(rnd()), // 0 at the tip
        q = (185 + rnd() * 70) | 0;
      g.fillStyle = `rgb(${q},${q},${q})`;
      g.beginPath();
      g.ellipse(n / 2 + (rnd() - 0.5) * n * 0.62 * t, n * (0.05 + 0.88 * t), n * 0.035, n * 0.028, rnd() * 3, 0, 7);
      g.fill();
    }
  },
  (g, n) => {
    // bamboo: long thin leaves that hang outwards from their twigs in fans, dark inside and below, and light on top
    for (let i = 0; i < 62; i++) {
      const [x, y, , far] = disc(n, n * 0.36),
        light = 88 + 62 * far + 74 * (1 - y / n),
        out = Math.atan2(x - n / 2, n / 2 - y); // 0 is up, as in `leaf`
      for (let k = -2; k <= 2; k++) {
        const a = out * 0.6 + Math.sign(out || 1) * 0.75 + k * 0.34 + (rnd() - 0.5) * 0.3;
        leaf(g, x, y, n * (0.13 + rnd() * 0.07), n * 0.021, a, Math.min(250, light + rnd() * 50) | 0);
      }
    }
  },
];
export const leaves = (n) => {
  reseed(5);
  return stack(
    LEAVES.map((_, i) => i),
    n,
    (k, g, s) => {
      g.lineCap = 'round';
      LEAVES[k](g, s);
    },
  );
};
