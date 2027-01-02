// Plants that come in several colours, as rhododendrons and crocuses do. Nobody has recorded which is which, so each one gets a
// colour from where it stands, and has the same one every time.
import { part } from './broadleaves.js';
// Returns the looks to add after those that are there already, and changes each.look, from `first` on, for the plants that have one.
export function coloured(each, types, first) {
  const looks = [],
    from = new Map(); // the first of a kind's other looks
  types.forEach((type, i) => {
    const others = type.flower?.also;
    if (!others) return;
    from.set(i, [first + looks.length, others.length]);
    for (const colour of others) looks.push({ ...type, flower: { ...type.flower, colour } });
  });
  if (from.size)
    each.kind.forEach((kind, k) => {
      const [start, many] = from.get(kind) || [];
      if (!many) return;
      const other = Math.floor(part(each.x[k], each.y[k], 5) * (many + 1));
      if (other) each.look[k] = start + other - 1;
    });
  return looks;
}
