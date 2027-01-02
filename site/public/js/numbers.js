// The shader knows a material by its number in the place's own list, which is -1 for one that the place doesn't have.
const NAMES = {
  GLASS: 'glass',
  SASH: 'sash',
  CASEMENT: 'casement',
  WIDE: 'widewindow',
  GRASS: 'grass',
  LONG: 'longgrass',
  DRY: 'drygrass',
  LEADED: 'leaded',
  TRACERY: 'tracery',
  WATER: 'still-water',
  POND: 'pale-water',
  METAL: 'polishedmetal',
  TARMAC: '#525256', // its colour in the library of materials, where it has no picture
  WORNTAR: 'worntarmac',
};

// The number goes in brackets, because a shader can't read `vMat--1.`, and then nothing at all is drawn.
export const numbered = (shader, mats) =>
  shader.replace(new RegExp(`\\b(${Object.keys(NAMES).join('|')})\\b`, 'g'), (name) => `(${mats.indexOf(NAMES[name])}.)`);
