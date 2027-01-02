// Where things are: metres on a national grid (as surveyed) <-> flat web-mercator metres (as drawn) <-> longitude/latitude.
// This has no page to look at, because tile-worker.js uses it too.
export const F = {};
export function setFrame(f) {
  Object.assign(F, f);
}
const poly = (c, a, b) => c[0] * a + c[1] * b + c[2] * a * a + c[3] * a * b + c[4] * b * b;
export const toFlat = (x, y) => [poly(F.fu, x, y), poly(F.fv, x, y)]; // local grid metres -> flat metres
export const toGrid = (u, v) => [poly(F.bx, u, v), poly(F.by, u, v)]; // and back
export function flatToLngLat(u, v) {
  const mx = F.mx + u * F.scale,
    my = F.my - v * F.scale;
  return [mx * 360 - 180, (Math.atan(Math.sinh(Math.PI * (1 - 2 * my))) * 180) / Math.PI];
}
export function lngLatToFlat(lng, lat) {
  const mx = (lng + 180) / 360,
    s = Math.sin((lat * Math.PI) / 180),
    my = 0.5 - Math.log((1 + s) / (1 - s)) / (4 * Math.PI);
  return [(mx - F.mx) / F.scale, -(my - F.my) / F.scale];
}
// Turns flat metres of another place, whose frame is `from`, into ours. They only differ in where they begin and by a hair in size.
export function moved(from, to = F) {
  const size = from.scale / to.scale,
    [east, north] = [(from.mx - to.mx) / to.scale, (to.my - from.my) / to.scale];
  return (u, v) => [u * size + east, v * size + north];
}
export const flatIn = (frame, x, y) => [poly(frame.fu, x, y), poly(frame.fv, x, y)]; // the same as toFlat, for another place
// The longitude and latitude of somewhere in another place, in its own frame
export function gridIn(frame, x, y) {
  const [u, v] = flatIn(frame, x, y),
    mx = frame.mx + u * frame.scale,
    my = frame.my - v * frame.scale;
  return [mx * 360 - 180, (Math.atan(Math.sinh(Math.PI * (1 - 2 * my))) * 180) / Math.PI];
}
export const gridToLngLat = (x, y) => flatToLngLat(...toFlat(x, y));
