// Looks for broadleaved trees whose kind nobody has recorded. At most places they are three trees in four, and with one look
// a wood is the same tree a thousand times. Each look is a guess from the tree's own height and spread, how close its
// neighbours stand, and what grows round it. A click on the tree still says that its kind isn't recorded.
const look = (form, leaf, bark, spring, summer, autumn) => ({ group: 'tree', form, leaf, bark, colours: { spring, summer, autumn, winter: null } }),
  OAK = ['fine', '#645748', '#98984a', '#5b7131', '#a5783a'],
  BEECH = ['broad', '#7d776c', '#8daa48', '#4d6d33', '#ad6c38'],
  ASH = ['fine', '#77705f', '#8f9c55', '#70883f', '#bfae4c'],
  LIME = ['broad', '#665c4e', '#9fb457', '#688838', '#c9a440'],
  GREY = ['fine', '#6f6a5c', '#95a558', '#70884b', '#b8a955']; // as willows, poplars and whitebeams are
export const LOOKS = [
  look('spreading', ...OAK),
  look('dome', ...BEECH),
  look('airy', ...ASH),
  look('lime', ...LIME),
  look('airy', ...GREY),
  look('round', 'fine', '#5d5344', '#8fa24c', '#546f30', '#b0793a'), // small, as a hawthorn or a field maple
  look('wood', ...OAK),
  look('wood', ...BEECH),
  look('wood', ...ASH),
  look('wood', ...LIME),
];
const [oak, beech, ash, lime, grey, small, inWood] = LOOKS.keys(),
  SQUARE = 8, // metres, for counting neighbours
  PATCH = 45; // metres. Trees of a kind stand together
// A number from 0 to 1 that is always the same for the same place.
export const part = (a, b, c) => {
  const v = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453;
  return v - Math.floor(v);
};
// Gives each such tree a look in each.look, from `first` on, and splits the runs of plants so that each still has one form.
export function varied(J, each, runs, first) {
  const { kind, h, r, x, y, look } = each,
    unknown = J.kinds.indexOf('broadleaf'),
    round = J.forms.indexOf('round');
  look.set(kind);
  if (unknown < 0 || round < 0) return runs;
  const step = J.step || 0.1,
    at = (k) => Math.floor((x[k] * step) / SQUARE) * 65536 + Math.floor((y[k] * step) / SQUARE),
    trees = new Map();
  for (let k = 0; k < J.n; k++) if (h[k] > 7 * 20) trees.set(at(k), (trees.get(at(k)) || 0) + 1);
  const choose = (k) => {
    const high = h[k] / 20,
      slim = high / (r[k] / 40),
      X = x[k] * step,
      Y = y[k] * step,
      own = part(x[k], y[k], 1),
      here = own < 0.62 ? part(Math.floor(X / PATCH), Math.floor(Y / PATCH), 2) : part(x[k], y[k], 3);
    if (high < 7.5) return here < 0.75 ? small : here < 0.88 ? ash : grey;
    let near = 0;
    for (const across of [-65536, 0, 65536]) for (const up of [-1, 0, 1]) near += trees.get(at(k) + across + up) || 0;
    if (near > 7 || slim > 4.6) return inWood + (here < 0.36 ? oak : here < 0.62 ? beech : here < 0.86 ? ash : lime);
    if (slim > 3.3) return here < 0.36 ? lime : here < 0.72 ? ash : here < 0.78 ? grey : beech;
    return here < 0.46 ? oak : here < 0.8 ? beech : here < 0.95 ? ash : grey;
  };
  const forms = LOOKS.map(({ form }) => {
      const i = J.forms.indexOf(form);
      return i < 0 ? J.forms.push(form) - 1 : i;
    }),
    out = [];
  for (let i = 0; i < runs.length; i += 4) {
    const [cell, shape, from, many] = runs.subarray(i, i + 4);
    if (Math.floor(shape / 3) !== round) {
      out.push(cell, shape, from, many);
      continue;
    }
    const groups = new Map();
    for (let k = from; k < from + many; k++) {
      let form = round;
      if (kind[k] === unknown) {
        const chosen = choose(k);
        look[k] = first + chosen;
        form = forms[chosen];
      }
      if (!groups.has(form)) groups.set(form, []);
      groups.get(form).push(k);
    }
    const order = [...groups.values()].flat();
    for (const a of Object.values(each))
      a.set(
        order.map((k) => a[k]),
        from,
      );
    let start = from;
    for (const [form, { length }] of groups) {
      out.push(cell, form * 3 + (shape % 3), start, length);
      start += length;
    }
  }
  return Int32Array.from(out);
}
