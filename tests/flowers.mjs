// Gives plants their colours, for test_flowers.py. Prints the look that each one has afterwards.
import { coloured } from '../site/public/js/flowers.js';

const types = [{ form: 'round' }, { form: 'magnolia', flower: { colour: 'purple', also: ['white', 'pink'] } }],
  plants = Array.from({ length: 400 }, (_, i) => i),
  run = () => {
    const each = {
      x: Uint16Array.from(plants, (i) => 300 + (i % 20) * 90),
      y: Uint16Array.from(plants, (i) => 500 + Math.floor(i / 20) * 110),
      kind: Uint8Array.from(plants, (i) => +(i >= 100)),
      look: new Uint8Array(plants.length),
    };
    return [coloured(each, types, 7), [...each.look]];
  },
  [looks, first] = run();
console.log(
  JSON.stringify({
    looks: looks.map((look) => look.flower.colour),
    oaks: first.slice(0, 100),
    magnolias: first.slice(100),
    again: run()[1].slice(100),
  }),
);
