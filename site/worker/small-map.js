// The small maps on the front page and beside the list of a nation, a county or an organisation: places as dots on the coast, as one light picture.
import { NEARBY, UK } from './land.js';

const WEST = -8.9,
  NORTH = 61,
  SCALE = 100 / 3; // units to a degree of longitude
const WIDTH = 362,
  HEIGHT = 700,
  SHORTEST = 430, // tall enough to tell which part of the UK it is
  AROUND = 40; // units above and below the places
const MANY = 300; // more dots than this have to be small
const MODEL = 10; // across the dot of a place with a 3D model
const down = (latitude) => (Math.log(Math.tan(Math.PI / 4 + (latitude * Math.PI) / 360)) * 180) / Math.PI;
const at = ([longitude, latitude]) =>
  [(longitude - WEST) * SCALE, (down(NORTH) - down(latitude)) * SCALE].map((n) => Math.round(n)).join(' ');

// One dot for places so close together that theirs would overlap.
function apart(spots) {
  const kept = [];
  for (const [x, y] of spots.map((spot) => spot.split(' ').map(Number)))
    if (kept.every(([a, b]) => Math.hypot(a - x, b - y) >= MODEL)) kept.push([x, y]);
  return kept.map((spot) => spot.join(' '));
}

// Where the map of only some places begins and how tall it is, without the empty sea and land to the north and south of them.
export function cropped(places) {
  const heights = places.map((p) => +at(p.at).split(' ')[1]);
  const first = Math.min(...heights) - AROUND,
    last = Math.max(...heights) + AROUND;
  const height = Math.min(HEIGHT, Math.max(SHORTEST, last - first));
  const top = Math.min(HEIGHT - height, Math.max(0, Math.round((first + last - height) / 2)));
  return { top, width: WIDTH, height };
}

export function smallMap(places, { top, height } = { top: 0, height: HEIGHT }) {
  const spots = new Set(places.filter((p) => !p.modelled).map((p) => at(p.at))); // many are too close to tell apart
  const modelled = apart(places.filter((p) => p.modelled).map((p) => at(p.at)));
  const dots = (all) => all.map((spot) => `M${spot}h0`).join(''); // a line with no length and round ends is a dot
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 ${top} ${WIDTH} ${height}" fill="none" stroke-linecap="round">
<rect width="${WIDTH}" height="${HEIGHT}" fill="#dfe9f1"/>
<path fill="#eceff1" d="${NEARBY}"/>
<path fill="#fff" d="${UK}"/>
<path stroke="#1a5fb4" stroke-opacity=".75" stroke-width="${places.length > MANY ? 4.5 : 9}" d="${dots([...spots])}"/>
<path stroke="#fff" stroke-width="${MODEL + 4}" d="${dots(modelled)}"/>
<path stroke="#d9480f" stroke-width="${MODEL}" d="${dots(modelled)}"/>
</svg>
`;
}
