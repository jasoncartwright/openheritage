// The camera in an address, after the #: zoom/latitude/longitude/bearing/pitch, as MapLibre writes it, such as
// #19.4/53.264167/-1.065278/-35/62
//
// A zoom is about pixels, so the same one shows less on a smaller screen. The one in the address is for a map with SIDE pixels of
// room, which is its shorter side. Everybody then sees as much from the same spot, whatever screen it was sent from.
//
// Above a pitch of 84 the camera looks up, and the rest says where it would be if it had stopped at 84. look-up.js does that.
const SIDE = 800;
const short = (n, digits) => String(+n.toFixed(digits)).replace(/^-0$/, '0');

export function sayView({ lng, lat, zoom, bearing, pitch }, room) {
  const z = zoom - Math.log2(room / SIDE),
    digits = Math.max(2, Math.ceil(z * Math.log10(2) + 0.5)); // well under a pixel
  return `#${[short(z, 2), short(lat, digits), short(lng, digits), short(bearing, 1), short(pitch, 1)].join('/')}`;
}
// Nothing if it isn't the address of a view. The map keeps the numbers within what it can show. `room` gives the pixels for a pitch.
export function readView(hash, room) {
  if (!/^#[\d.]+(\/-?[\d.]+){2,4}$/.test(hash)) return null;
  const [z, lat, lng, bearing = 0, pitch = 0] = hash.slice(1).split('/').map(Number);
  if (![z, lat, lng, bearing, pitch].every(Number.isFinite) || Math.abs(lat) > 90 || pitch < 0 || pitch > 180) return null;
  return { center: [lng, lat], zoom: z + Math.log2(room(pitch) / SIDE), bearing, pitch, back: 0, own: true };
}
