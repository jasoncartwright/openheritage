use <openheritage-1.scad>

// All Saints, Leicester. x runs east along the nave and y north, and zero is 58.0 m above sea level, the height of the street
// in front. Roofs, ridges and the tower are fitted to the laser points of 2018 and 2022. Doors, windows and bands were read
// from Commons 159582268 (west), 38353460 (south) and 39898984 (east), whose cameras were worked out from the survey.

STONE = "pink-rubble";            // thin courses of pinkish buff, as on the west front
OLD = "worn-grey-stone";          // the tower, which is greyer and in thinner courses
TRIM = "smooth-buff-stone";       // window tracery, rings and copings
DARK = "sooty-stone";             // parapet of the tower
COPING = "dark-stone";            // gables, ledges and the tops of walls
SLATE = "slate";
BRICK = "brick";                  // chancel of 1829
GLASS = "diamond-leads";

// Each roof: south wall, north wall, ridge, height of the south eaves, north eaves and ridge. All from the survey
NAVE = [-6.65, 0.45, -3.1, 11.0, 11.08, 13.41];
NORTH = [0.2, 6.65, 2.88, 7.35, 6.8, 9.18];
SOUTH = [-13.35, -6.4, -9.39, 6.8, 7.3, 9.07];
CHANCEL = [-6.6, 0.05, -3.29, 7.05, 7.15, 9.22];
EAST = 5.2;                       // east wall of nave and aisles, survey
CHANCEL_EAST = 18.75;             // survey
function west(y) = -19.7 - 0.095 * (y + 3.1);  // the street front isn't square to the nave, survey

BAY = 4.1;                        // from one window of the clerestory to the next, photograph of the south side
BAY_S = 3.93;                     // from one buttress of the south aisle to the next: six bays, as the official list says
PARAPET = 7.7;                    // top of the aisle walls, survey

UPPER = [[-1.8, 5.9], [4.6, 12.3]];   // the tower above its slope, survey
LOWER = [[-2.4, 5.4], [5.3, 13]];     // and below it
SLOPE = [8.0, 9.3];                   // foot and top of the slope, survey
ROOF = 17.9;
CRENEL = 18.6;
TOP = 19.1;
VANE = 25.75;                         // photograph from the west

// ---------- pieces ----------

// A block with a pitched roof whose west end follows the street. `in` draws it in from both ends.
module hall(r, from, to, base, lift = 0, skew = true, over = 0) {
  w = function(y) skew ? west(y) + from : from;
  s = r[0] - over; n = r[1] + over;
  zs = r[3] + lift - over * (r[5] - r[3]) / (r[2] - r[0]);
  zn = r[4] + lift - over * (r[5] - r[4]) / (r[1] - r[2]);
  polyhedron([[w(s), s, base], [to, s, base], [to, n, base], [w(n), n, base], [w(s), s, zs], [to, s, zs], [to, n, zn], [w(n), n, zn],
      [w(r[2]), r[2], r[5] + lift], [to, r[2], r[5] + lift]],
    [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 9, 6, 2], [2, 6, 7, 3], [3, 7, 8, 4, 0], [4, 8, 9, 5], [6, 9, 8, 7]]);
}

// The slates over a hall, as a layer on its roof
module slates(r, from, to, skew = true, over = 0) material(SLATE) difference() {
  hall(r, from, to, min(r[3], r[4]) - 0.3, 0.1, skew, over);
  hall([r[0] - 1, r[1] + 1, r[2], r[3] - (r[5] - r[3]) / (r[2] - r[0]), r[4] - (r[5] - r[4]) / (r[1] - r[2]), r[5]], from - 1, to + 1, 0, -0.03, skew);
}

// A gable that stands above its roof, in `stand()`. `line` is its top, each [distance along, height]
module coped(line, walls, coping = COPING, thick = 0.45, foot = 6, out = 0.08) {
  n = len(line) - 1;
  material(walls) slab(thick, 0) polygon(concat([[line[n][0], foot], [line[0][0], foot]], line));
  material(coping) slab(thick + 0.06, out) polygon(concat(line, [for (i = [n : -1 : 0]) line[i] - [0, 0.28]]));
}

module string(from, to, z, high = 0.16, out = 0.1, stone = COPING) material(stone) stand(from, to) slab(0.05, out) translate([0, z]) square([norm(to - from), high]);

// A buttress with weathered tops of paler stone
CAP = "stone-slate";              // big grey brown slabs, for the slabs on the buttresses
SOUTH_STONE = "mixed-stone";     // the wall with the clock has bigger, browner blocks than the west front
module pier(width, stages, stone = STONE, base = -0.5, slope = 2.4) {
  material(stone) buttress(width, stages, slope, base);
  // long caps of dark slabs on the slopes, each course lapping over the one below
  if (stone != BRICK) material(CAP) for (i = [0 : len(stages) - 1]) let (a = stages[i], in = i + 1 < len(stages) ? stages[i + 1][0] : 0.0, rise = slope * (a[0] - in), n = max(1, round(rise / 0.45)))
    for (k = [0 : n - 1]) let (d = (a[0] - in) / n, y = -a[0] + k * d, z = a[1] + k * rise / n)
      translate([-width / 2 - 0.02, 0, 0]) rotate([90, 0, 90]) linear_extrude(width + 0.04) polygon([[y - 0.06, z - 0.02], [y + d + 0.02, z + rise / n], [y + d + 0.02, z + rise / n + 0.05], [y - 0.06, z + 0.04]]);
}

module roof_cross(high = 1) material(TRIM) {
  translate([0, 0, -0.3]) cylinder(r1 = 0.2, r2 = 0.07, h = 0.3 + high * 0.45, $fn = 8);
  translate([0, 0, high * 0.68]) rotate([90, 0, 0]) difference() { cylinder(r = high * 0.28, h = 0.12, center = true, $fn = 20); cylinder(r = high * 0.17, h = 1, center = true, $fn = 20); }
  translate([0, 0, high * 0.68]) { cube([high * 0.72, 0.12, 0.11], center = true); cube([0.11, 0.12, high * 0.72], center = true); }
}
module spike(high) material(TRIM) { translate([0, 0, -0.3]) cylinder(r = 0.2, h = 0.45, $fn = 8); translate([0, 0, 0.1]) cylinder(r1 = 0.24, r2 = 0.03, h = high, $fn = 8); }

// A pair of old oak doors with blind panelling, for an arch. Each leaf has `panels` tall panels with ogee heads at `heads` and two
// tiers of little lights above them, a rail at `rail`, a carved square below it, short panels, and plain boards up to `kick`.
// The paint and bronze are only for their colour, the olive brown of the old oak: a grain would hide the carving. `edge` is the width of the
// carved strip next to the stone
module oak_doors(kind, width, height, depth, rise, panels, rail, heads, kick = 0, boards = "dark-olive-paint", ribs = "bronze", edge = 0.09) {
  opening(kind, width, height, depth = depth, fill = boards, sides = TRIM, rise = rise);
  if (!$hole) {
    one = (width / 2 - edge - 0.05) / panels;
    at = [for (side = [-1, 1], i = [0 : panels - 1]) side * (0.05 + (i + 0.5) * one)];
    tier = (height - heads - one * 0.3) * 0.42;
    square_ = min(one, 0.34);
    material(ribs) {
      slab(depth, 0.1 - depth) difference() { arch(kind, width, height, rise); offset(delta = -edge * 0.55) arch(kind, width, height, rise); }
      slab(depth, 0.075 - depth) difference() { arch(kind, width, height, rise); offset(delta = -edge) arch(kind, width, height, rise); }
      // knobs along the carved strip
      slab(depth, 0.12 - depth) for (x = [-1, 1], z = [0.15 : 0.17 : height - rise_of(width, rise)]) translate([x * (width / 2 - edge * 0.72), z]) circle(edge * 0.3, $fn = 6);
      slab(depth, 0.11 - depth) intersection() { arch(kind, width, height, rise); union() { translate([-0.05, 0]) square([0.1, height]); translate([-width / 2, rail - 0.05]) square([width, 0.1]); } }
      slab(depth, 0.085 - depth) intersection() {
        arch(kind, width, height, rise);
        union() {
          for (side = [-1, 1], i = [1 : panels - 1]) translate([side * (0.05 + i * one) - 0.022, kick]) square([0.044, height]);
          translate([-width / 2, rail - 0.05 - square_ - 0.04]) square([width, 0.035]);
          if (kick > 0) translate([-width / 2, 0]) square([width, kick]);
        }
      }
      slab(depth, 0.06 - depth) intersection() {
        arch(kind, width, height, rise);
        for (x = at) translate([x, 0]) {
          translate([0, heads]) ogee(one, one * 0.62);
          for (t = [0, 1]) translate([0, heads + one * 0.66 + t * tier]) {
            translate([-one / 2, 0]) square([one, 0.03]);
            for (k = [-1, 0, 1]) translate([k * one / 3, 0]) { translate([one / 6 - 0.008, 0]) square([0.016, tier]); translate([0, tier - one * 0.22]) ogee(one / 3, one * 0.2); }
          }
          // the square with a cross of leaves
          translate([0, rail - 0.05 - square_ / 2]) {
            cusped(square_ * 0.4, 4, 0.028);
            for (r = [45 : 90 : 315]) rotate(r) { translate([square_ * 0.36, 0]) square([square_ * 0.4, 0.024], center = true); translate([square_ * 0.24, 0]) scale([1.6, 1]) circle(square_ * 0.075, $fn = 8); }
            circle(square_ * 0.07, $fn = 8);
          }
        }
      }
    }
    material("shadow") slab(depth, 0.113 - depth) intersection() { arch(kind, width, height, rise); translate([-0.007, 0]) square([0.014, height]); }
  }
}
function rise_of(width, rise) = is_undef(rise) ? width / 2 : rise;
// The corners above an ogee arch, `wide` and `high`
module ogee(wide, high) difference() {
  translate([-wide / 2, 0]) square([wide, high * 1.12]);
  polygon([for (i = [0 : 12]) let (t = i / 6 - 1, a = 1 - 2 * abs(t)) [t * wide * 0.46, high * (0.5 + 0.5 * a * a * a)], [wide * 0.46, -0.01], [-wide * 0.46, -0.01]]);
}

// Rings of moulded stone round a door, each standing a little further out
module rings(kind, width, height, rise, steps, stone = TRIM) material(stone) for (s = steps) slab(0.02, s[2]) difference() {
  intersection() { offset(delta = s[1]) arch(kind, width, height, rise); translate([-width * 2, 0]) square([width * 4, height * 2]); }
  translate([0, -0.01]) offset(delta = s[0]) arch(kind, width, height + 0.01, rise);
}

// A window with geometrical tracery: two smaller arches, a big cusped circle over them and glass between all the bars. `lights`
// is 4, or 5 with a taller light in the middle. `spring` is where the head begins. `big` is the circle, [height, radius]
module geometric(width, height, lights, spring, big, sub, bar = 0.11, ring_width = 0.3) {
  rise = height - spring; half = sub[0]; at = width / 2 - half / 2; one = width / lights;
  opening("pointed", width, height, depth = 0.42, fill = GLASS, sides = TRIM, ring = TRIM, ring_width = ring_width, sill = TRIM, rise = rise);
  if (!$hole) material(TRIM) slab(0.37, -0.17) intersection() {
    arch("pointed", width, height, rise, $fn = 20);
    union() {
      difference() { arch("pointed", width, height, rise, $fn = 20); offset(delta = -bar) arch("pointed", width, height, rise, $fn = 20); }
      for (i = [1 : lights - 1]) let (x = -width / 2 + i * one, mid = lights == 4 && i == 2)
        translate([x - bar / 2, 0]) square([bar, lights == 4 && !mid ? sub[1] + 0.2 : sub[1] + 0.05]);
      for (side = [-1, 1]) translate([side * at, 0]) {
        intersection() {
          translate([-half, sub[1]]) square([2 * half, 9]);
          difference() { offset(delta = bar / 2) arch("pointed", half, sub[1] + sub[2], sub[2], $fn = 16); offset(delta = -bar / 2) arch("pointed", half, sub[1] + sub[2], sub[2], $fn = 16); }
        }
        difference() { for (k = [-1, 1]) translate([k * one / 2, 0]) light_head(one, sub[1] - 0.12, bar); translate([0, sub[1] + sub[2] * 0.58]) circle(half * 0.24, $fn = 24); }
        translate([0, sub[1] + sub[2] * 0.58]) cusped(half * 0.25, 3, bar * 0.5);
      }
      if (lights == 5) light_head(one, big[0] - big[1] - 0.62, bar);
      if (lights == 5) for (x = [-1, 1]) translate([x * one / 2 - bar / 2, 0]) square([bar, big[0] - big[1] - 0.2]);
      translate([0, big[0]]) if (lights == 4) cusped(big[1], 6, bar); else {  // a ring of six small circles round a seventh
        difference() { circle(big[1] + bar / 2, $fn = 32); circle(big[1] - bar / 2, $fn = 32); }
        for (i = [0 : 6]) rotate(60 * i + 30) translate([i == 6 ? 0 : big[1] * 0.64, 0]) cusped(big[1] * 0.32, 5, bar * 0.6);
      }
    }
  }
}
module light_head(one, spring, bar) intersection() {
  translate([-one / 2, spring - 0.1]) square([one, one]);
  difference() { translate([-one / 2, spring - 0.1]) square([one, one * 0.75]); arch("pointed", one - bar, spring + one * 0.62, one * 0.62, $fn = 10); }
}
// A round bar with points inside it
module cusped(radius, count, bar) difference() {
  circle(radius + bar / 2, $fn = 32);
  let (r = radius - bar / 2, lobe = r * sin(180 / count) / (1 + sin(180 / count)) * 1.08) union() {
    for (i = [0 : count - 1]) rotate(90 + 360 * i / count) translate([r - lobe, 0]) circle(lobe, $fn = 14);
    circle(r - lobe, $fn = 2 * count);
  }
}

// ---------- single blocks ----------

// Blocks that soot has blackened, and paler ones, laid one by one over the pattern of the stone, which has neither. They lie in
// courses 0.1 to 0.2 m high and gather in patches, as on Commons 38353460 and 159582268, but where each one is isn't from a photograph.
// `up` is where they begin, `line` the top of the wall as [along, height], and `holes` what they keep clear of:
// [middle, foot, half the width, where its head begins, top]. `dark` is the share of blackened ones [low down, high up] and `pale` of pale ones
function rows(z, top, seed, i = 0) = z > top ? [] : concat([z], rows(z + 0.115 + 0.09 * rands(0, 1, 1, seed + i)[0], top, seed, i + 1));
function patch(x, z, seed) = 0.5 + 0.25 * sin(95 * x + 60 * sin(70 * z + 13 * seed) + 40 * seed) + 0.25 * sin(120 * z + 50 * sin(64 * x + 29 * seed) + 77 * seed);
function half_at(h, z) = z < h[1] || z > h[4] ? -1 : z < h[3] ? h[2] : h[2] * sqrt(max(0, 1 - pow((z - h[3]) / (h[4] - h[3]), 2)));
function clear(a, b, z, top, holes) = len([for (h = holes) let (w = max(half_at(h, z), half_at(h, top))) if (w > 0 && b > h[0] - w && a < h[0] + w) 1]) == 0;
function courses(long, up, line, holes, seed, dark, pale, warm) = let (high = max([for (p = line) p[1]]), zs = rows(up, high, seed), wide = 0.42) [
  for (j = [0 : len(zs) - 2]) let (n = ceil(long / wide) + 1, r = rands(0, 1, 4 * n + 4, seed * 31 + j), t = [for (i = [0 : n]) wide * (i - 0.5 * (j % 2) + 0.62 * r[i])])
    for (i = [0 : n - 1]) let (a = max(0.02, t[i] + 0.012), b = min(long - 0.02, t[i + 1] - 0.012), z = zs[j] + 0.008, h = zs[j + 1] - 0.008, q = r[n + 1 + i], share = dark[0] + (dark[1] - dark[0]) * (z - up) / (high - up), k = patch((a + b) / 2, z, seed))
      if (b - a > 0.1 && h < min(lookup(a, line), lookup(b, line)) && clear(a, b, z, h, holes))
        let (kind = q < share * (k > 0.56 ? 1.7 : 0.6) ? (r[2 * n + i] < 0.18 ? 0 : r[2 * n + i] < 0.55 ? 5 : 1) : q > 1 - pale * (k < 0.5 ? 1.5 : 0.6) ? let (v = r[2 * n + i] * (1 - warm) + warm * (0.3 + 0.7 * r[2 * n + i])) (v < 0.25 ? 2 : v < 0.4 ? 3 : v < 0.6 ? 4 : v < 0.8 - 0.06 * warm ? 6 : v < 1 - 0.13 * warm ? 7 : 8) : -1)
          if (kind >= 0) [kind, a, b, z + 0.02 * r[3 * n + i], h - 0.02 * r[2 * n + i], 0.05 * (r[3 * n + i] - 0.5)]];
TONES = ["sooty-stone", "dark-sandstone", "lichened-sandstone", "worn-flagstone", "weathered-sandstone", "blackened-stone", "rippled-sandstone", "carved-red-sandstone", "warm-rubble"];
module blocks(from, to, up, line, holes, seed, dark = [0.2, 0.35], pale = 0.2, warm = 0) stand(from, to) let (all = courses(norm(to - from), up, line, holes, seed, dark, pale, warm))
  for (k = [0 : 8]) let (mine = [for (c = all) if (c[0] == k) c]) if (len(mine) > 0) material(TONES[k]) polyhedron(
    points = [for (c = mine) let (e = c[5], q = [[c[1] + 0.2 * abs(e), c[3] + 0.3 * e], [c[2] - e, c[3] - 0.2 * e], [c[2] - 0.3 * abs(e), c[4] - 0.25 * abs(e)], [c[1] + e, c[4] + 0.2 * e], [(c[1] + c[2]) / 2, (c[3] + c[4]) / 2]]) for (k = [0 : 4]) [q[k][0], k < 4 ? -0.007 : 0.04, q[k][1]]],
    faces = [for (i = [0 : len(mine) - 1], f = concat([[0, 1, 2, 3]], [for (k = [0 : 3]) [(k + 1) % 4, k, 4]])) [for (v = f) 5 * i + v]]);

// ---------- nave and aisles ----------

S0 = [west(-13.35), -13.35]; S1 = [EAST, -13.35];
N0 = [west(6.65), 6.65];
W_NAVE = [[west(0.45), 0.45], [west(-6.65), -6.65]];
W_NORTH = [N0, [west(0.45), 0.45]];
W_SOUTH = [[west(-6.65), -6.65], S0];
DOOR_S = -16.2 - S0[0];
WEST = [1.7, 2.9];                // the two doorways, measured on photographs laid flat on the wall
SOUTH_DOOR = [1.48, 3.35, 0.86];

SILL = 2.45;                      // foot of the aisle windows: level with the ledge, which meets the middle rail of the south door on Commons 38353460
module aisle_window() tracery_window(1.85, 3.8, 3, "intersecting", rise = 1.9, depth = 0.4, stone = TRIM, glass = GLASS, bar = 0.11, ring = TRIM, ring_width = 0.26, sill = TRIM);

// The one next to the south door, which has pointed lights and two circles among the same crossing bars
module circled_window() {
  W = 1.85; H = 3.8; RISE = 1.9; r = (W * W / 4 + RISE * RISE) / W;
  opening("pointed", W, H, depth = 0.4, fill = GLASS, sides = TRIM, ring = TRIM, ring_width = 0.26, sill = TRIM, rise = RISE);
  if (!$hole) material(TRIM) slab(0.35, -0.17) intersection() {
    arch("pointed", W, H, RISE, $fn = 20);
    union() {
      difference() { arch("pointed", W, H, RISE, $fn = 20); offset(delta = -0.08) arch("pointed", W, H, RISE, $fn = 20); }
      for (x = [-1, 1]) translate([x * W / 6 - 0.05, 0]) square([0.1, H - RISE]);
      for (x = [-1, 0, 1]) translate([x * W / 3, 0]) light_head(W / 3, 1.9, 0.1);
      difference() {
        intersection() { translate([-W, H - RISE]) square([2 * W, RISE]); for (x = [-1, 1], side = [-1, 1]) translate([x * W / 6 + side * r, H - RISE]) difference() { circle(r + 0.045, $fn = 60); circle(r - 0.045, $fn = 60); } }
        for (x = [-1, 1]) translate([x * 0.3, 2.95]) circle(0.24, $fn = 24);
      }
      for (x = [-1, 1]) translate([x * 0.3, 2.95]) difference() { circle(0.28, $fn = 28); circle(0.215, $fn = 28); }
    }
  }
}

part("nave") {
  openings() {
    material(STONE) hall(NAVE, 0, EAST, -0.5);
    // west window of five lights, and the Norman doorway below it
    stand(W_NAVE[0], W_NAVE[1]) translate([3.7, 0, 4.15]) geometric(3.9, 6.35, 5, 3.5, [5.0, 1.13], [1.56, 3.1, 1.3], 0.12, 0.34);
    stand(W_NAVE[0], W_NAVE[1]) translate([3.65, 0, 0.1]) oak_doors("round", WEST[0], WEST[1], 0.45, undef, 3, 1.25, 2.02, 0.4);
    for (i = [0 : 5]) stand([-20, -6.65], [6, -6.65]) translate([3.1 + i * BAY, 0, 8.75]) clerestory();
    for (i = [0 : 5]) if (i < 5) stand([6, 0.45], [-20, 0.45]) translate([22.9 - i * BAY, 0, 8.75]) clerestory();
  }
  stand(W_NAVE[0], W_NAVE[1]) translate([3.65, 0, 0.1]) {
    rings("round", WEST[0], WEST[1], undef, [[0, 0.1, 0.04], [0.1, 0.34, 0.1], [0.34, 0.42, 0.04], [0.42, 0.7, 0.16], [0.7, 0.8, 0.3]], stone = "tawny-stone", $fn = 32);
    // the zigzags carved in the two arches, as raised bands, then the shafts and their scalloped capitals
    for (ring = [[1.07, 0.18, 11], [1.41, 0.25, 13]]) material("tawny-stone") slab(0.0, ring[1]) translate([0, 2.05]) {
      n = 2 * ring[2];
      for (k = [0 : n - 1]) let (a = 180 * k / n, b = 180 * (k + 1) / n, d = 0.085, r1 = ring[0] + (k % 2 == 0 ? -d : d), r2 = ring[0] + (k % 2 == 0 ? d : -d))
        polygon([r1 * [cos(a), sin(a)], (r1 + 0.075) * [cos(a), sin(a)], (r2 + 0.075) * [cos(b), sin(b)], r2 * [cos(b), sin(b)]]);
    }
    material("tawny-stone") for (side = [-1, 1]) {
      translate([side * 1.02, 0, 0]) box([-0.14, -0.16, -0.3], [0.14, 0.02, 2.0]);
      translate([side * 1.36, -0.2, 0]) {
        cylinder(r = 0.075, h = 1.85, $fn = 20);
        translate([0, 0, 1.72]) cylinder(r1 = 0.08, r2 = 0.15, h = 0.24, $fn = 12);
        translate([-0.13, -0.12, -0.3]) cube([0.26, 0.26, 0.5]);
      }
      box([min(side * 0.87, side * 1.55), -0.34, 1.95], [max(side * 0.87, side * 1.55), 0.02, 2.06]);
    }
  }
  string(W_NAVE[0], W_NAVE[1], 3.92, 0.18, 0.16);
  front_plinth(W_NAVE[0], W_NAVE[1], 0, 2.1); front_plinth(W_NAVE[0], W_NAVE[1], 5.2, norm(W_NAVE[1] - W_NAVE[0]));
  slates(NAVE, 0.4, EAST - 0.4, over = 0.12);
  // the plain band below the eaves that shows over the aisles
  for (y = [-6.65, 0.45]) string(y < 0 ? [-19.2, y] : [EAST, y], y < 0 ? [EAST, y] : [-19.9, y], 10.72, 0.2, 0.12);
  stand(W_NAVE[0], W_NAVE[1]) { coped([[-0.1, 11.45], [0.35, 11.75], [3.55, 14.1], [6.8, 11.75], [7.25, 11.45]], STONE, foot = 10.5); translate([3.55, 0.2, 14.1]) spike(0.9); }
  stand([EAST, -6.65], [EAST, 0.45]) { coped([[-0.15, 11.45], [0.3, 11.75], [3.55, 14.1], [6.8, 11.75], [7.25, 11.45]], STONE, TRIM, foot = 10.5); translate([3.55, 0.2, 14.1]) roof_cross(1.15); }
}
module clerestory() tracery_window(1.7, 1.75, 3, "plain", rise = 0.75, depth = 0.25, stone = TRIM, glass = GLASS, bar = 0.1, ring = TRIM, ring_width = 0.14);

part("aisles") {
  // south aisle
  openings() {
    union() {
      stand(W_SOUTH[0], W_SOUTH[1]) { coped([[0, 7.95], [2.75, 9.75], [6.1, 7.9], [6.75, 7.85]], STONE); }
      stand([EAST, -13.35], [EAST, -6.65]) { coped([[-0.05, 7.85], [0.6, 7.9], [3.95, 9.75], [6.7, 7.95]], STONE); translate([3.95, 0.2, 9.75]) spike(0.6); }
      material(STONE) difference() { hall(SOUTH, 0, EAST, -0.5); translate([-60, -20, -5]) cube([120, 7.05, 30]); } material(SOUTH_STONE) intersection() { hall(SOUTH, 0, EAST, -0.5); translate([-60, -20, -5]) cube([120, 7.05, 30]); } material(SOUTH_STONE) box([S0[0], -13.38, 6.7], [EAST, -12.85, PARAPET - 0.2]); plinth(S0, S1);
    }
    stand(S0, S1) translate([DOOR_S, 0, 0.5]) oak_doors("pointed", SOUTH_DOOR[0], SOUTH_DOOR[1], 0.45, SOUTH_DOOR[2], 2, 1.55, 2.5, 0, "tarmac", "black-iron", 0.07);
    for (i = [0 : 4]) stand(S0, S1) translate([-12.45 - S0[0] + i * BAY_S, 0, SILL]) if (i == 0) circled_window(); else aisle_window();
    stand(W_SOUTH[0], W_SOUTH[1]) translate([2.75, 0, 2.5]) end_window();
    stand([EAST, -13.35], [EAST, -6.65]) translate([3.3, 0, 2.9]) end_window();
  }
  // the arch of many rolls and hollows, which ends on a block at each side, and the jambs below it
  stand(S0, S1) translate([DOOR_S, 0, 0.5]) difference() {
    rings("pointed", SOUTH_DOOR[0], SOUTH_DOOR[1], SOUTH_DOOR[2], [for (i = [0 : 10]) [0.05 * i, 0.05 * i + 0.052, [0.03, 0.08, 0.1, 0.06, 0.12, 0.15, 0.11, 0.17, 0.2, 0.17, 0.27][i]]], $fn = 32);
    translate([-2, -1, -0.1]) cube([4, 2, 2.5]);
  }
  stand(S0, S1) translate([DOOR_S, 0, 0.5]) material("tawny-stone") for (x = [[0, 0.1, 0.04], [0.1, 0.22, 0.08], [0.22, 0.52, 0.03]], side = [-1, 1]) slab(0.02, x[2]) translate([side > 0 ? SOUTH_DOOR[0] / 2 + x[0] : -SOUTH_DOOR[0] / 2 - x[1], 0]) square([x[1] - x[0], 2.45]);
  stand(S0, S1) translate([DOOR_S, 0, 0.5]) material(TRIM) for (x = [-1.33, 0.74]) slab(0.02, 0.3) translate([x, 2.4]) square([0.59, 0.1]);
  // the ledge at the foot of the clock, which stops at each window
  for (r = [[-18.7, -13.75], [-11.15, -9.82], [-7.22, -5.89], [-3.29, -1.96], [0.64, 1.97]]) string([r[0], -13.35], [r[1], -13.35], 4.36, 0.13, 0.11);
  ledge(S0 + [4.1, 0], S1); string(S0, S1, 7.0); coping([S0[0], -13.35], [EAST, -13.35]);
  slates(SOUTH, 0.4, EAST - 0.4);
  string(W_SOUTH[0], W_SOUTH[1], 2.28, 0.18, 0.16); front_plinth(W_SOUTH[0], W_SOUTH[1], 0, norm(W_SOUTH[1] - W_SOUTH[0]));
  for (i = [1 : 5]) stand(S0, S1) translate([-14.3 - S0[0] + (i - 1) * BAY_S, 0, 0]) side_pier(SOUTH_STONE);
  for (x = [0.35, 23.5]) stand(S0, S1) translate([x, 0, 0]) side_pier(SOUTH_STONE);
  for (along = [0.35, 6.3]) stand(W_SOUTH[0], W_SOUTH[1]) translate([along, 0, 0]) front_pier();
  stand([EAST, -13.35], [EAST, -6.65]) translate([0.4, 0, 0]) front_pier();

  // north aisle, which the tower stands in
  openings() {
    union() {
      stand(W_NORTH[0], W_NORTH[1]) { coped([[-0.05, 7.85], [0.6, 7.9], [3.77, 9.9], [6.2, 8.15]], STONE); }
      stand([EAST, 0.45], [EAST, 6.65]) { coped([[0, 8.15], [2.43, 9.9], [5.2, 8.15]], STONE); translate([2.43, 0.2, 9.9]) roof_cross(0.75); }
      material(STONE) hall(NORTH, 0, EAST, -0.6); material(STONE) box([N0[0], 6.15, 6.7], [-2, 6.68, PARAPET - 0.2]); plinth([-2.2, 6.65], N0);
    }
    stand([-2, 6.65], N0) translate([15.5, 0, -0.1]) oak_doors("pointed", 1.45, 3.1, 0.45, 1.05, 2, 1.45, 2.25);
    stand([-2, 6.65], N0) translate([15.5, 0, 3.95]) rose();
    for (i = [0 : 2]) stand([-2, 6.65], N0) translate([3.05 + i * BAY, 0, SILL]) aisle_window();
    stand(W_NORTH[0], W_NORTH[1]) translate([3.75, 0, 2.45]) end_window();
    stand([EAST, 0.45], [EAST, 6.65]) translate([2.47, 0, 2.9]) end_window();
  }
  stand([-2, 6.65], N0) translate([15.5, 0, -0.1]) rings("pointed", 1.45, 3.1, 1.05, [[0, 0.17, 0.05], [0.17, 0.33, 0.1], [0.33, 0.47, 0.17]]);
  ledge([-2.2, 6.65], [-15.6, 6.65]); string([-2.2, 6.65], N0, 7.0); coping([-2, 6.65], N0);
  slates(NORTH, 0.4, EAST - 0.4);
  string(W_NORTH[0], W_NORTH[1], 2.28, 0.18, 0.16); front_plinth(W_NORTH[0], W_NORTH[1], 0, norm(W_NORTH[1] - W_NORTH[0]));
  for (i = [0 : 2]) stand([-2, 6.65], N0) translate([5.1 + i * BAY, 0, 0]) side_pier();
  stand([-2, 6.65], N0) translate([norm(N0 - [-2, 6.65]) - 0.35, 0, 0]) side_pier();
  for (along = [0.35, 5.95]) stand(W_NORTH[0], W_NORTH[1]) translate([along, 0, 0]) front_pier();

  // rainwater pipes
  for (x = [-17.85, -9.95, -3.0]) material("dark-slate") { translate([x, -13.45, 0]) cylinder(r = 0.06, h = 6.8, $fn = 8); box([x - 0.16, -13.65, 6.7], [x + 0.16, -13.35, 7.0]); }
  for (y = [0.1, -6.3]) material("dark-slate") { translate([west(y) - 0.12, y, 0]) cylinder(r = 0.06, h = 7.2, $fn = 8); box([west(y) - 0.3, y - 0.16, 7.1], [west(y), y + 0.16, 7.4]); }
}
// the deep ledge below the aisle windows, which slopes up to their sills
module ledge(from, to) { string(from, to, 2.0); material(COPING) stand(from, to) rotate([90, 0, 90]) linear_extrude(norm(to - from)) polygon([[0.05, 2.1], [-0.17, 2.1], [-0.17, 2.16], [0, SILL - 0.1], [0.05, SILL - 0.1]]); }
// part of a plinth, between two distances along a wall
module front_plinth(from, to, a, b) let (d = (to - from) / norm(to - from)) plinth(from + d * a, from + d * b);
module plinth(from, to) stand(from, to) let (w = norm(to - from)) {
  material("tawny-stone") { slab(0.1, 0.3) translate([0, -0.6]) square([w, 1.15]); slab(0.1, 0.17) translate([0, -0.6]) square([w, 1.85]); }
  material(COPING) { slab(0.1, 0.36) translate([0, 0.5]) square([w, 0.12]); slab(0.1, 0.24) translate([0, 1.2]) square([w, 0.12]); }
}
module coping(from, to) material(COPING) stand(from, to) slab(0.55, 0.08) translate([0, PARAPET - 0.22]) square([norm(to - from), 0.22]);
module side_pier(stone = STONE) pier(0.62, [[0.95, 0.95], [0.72, 1.9], [0.62, 4.3], [0.42, 5.6]], stone);
module front_pier() pier(0.62, [[0.75, 1.1], [0.55, 2.3], [0.42, 5.1], [0.2, 6.6]]);
module end_window() geometric(2.85, 5.8, 4, 3.45, [4.83, 0.78], [1.42, 3.0, 1.2]);
module rose() round_window(1.35, bars = "petals", count = 4, depth = 0.25, frame = TRIM, glass = GLASS, sides = TRIM, ring = TRIM, ring_width = 0.16);

// ---------- chancel ----------

CB = 3.27;
part("chancel") {
  openings() {
    material(BRICK) hall(CHANCEL, EAST - 0.3, CHANCEL_EAST, 0, skew = false);
    stand([CHANCEL_EAST, -6.6], [CHANCEL_EAST, 0.05]) translate([3.3, 0, 2.25]) tracery_window(2.4, 4.15, 3, "intersecting", rise = 1.5, depth = 0.3, stone = "brown-sandstone", glass = GLASS, bar = 0.1, ring = "dark-red-brick", ring_width = 0.24);
    for (side = [0, 1], i = [0 : 3]) chancel_side(side) translate([1.9 + i * CB, 0, 2.3]) {
      if (i == 1 || i == 2) tracery_window(1.35, 3.3, 2, "Y", rise = 1.1, depth = 0.25, stone = "brown-sandstone", glass = GLASS, bar = 0.09, ring = BRICK, ring_width = 0.16);
      else opening("pointed", 1.9, 3.6, depth = 0.14, fill = BRICK, sides = BRICK, ring = BRICK, ring_width = 0.16, rise = 1.5);
    }
  }
  // Y-tracery in brick across the blind windows
  for (side = [0, 1], i = [0, 3]) chancel_side(side) translate([1.9 + i * CB, 0, 2.3]) material(BRICK) slab(0.14, -0.04) intersection() {
    arch("pointed", 1.9, 3.6, 1.5);
    union() {
      translate([-0.07, 0]) square([0.14, 2.1]);
      for (m = [-1, 1]) translate([m * 1.67, 2.1]) difference() { circle(1.74, $fn = 40); circle(1.6, $fn = 40); }
    }
  }
  slates(CHANCEL, EAST, CHANCEL_EAST - 0.35, skew = false, over = 0.15);
  stand([CHANCEL_EAST, -6.6], [CHANCEL_EAST, 0.05]) coped([[0, 7.7], [3.3, 9.85], [6.65, 7.7]], BRICK, coping = "dark-red-brick", foot = 6.5);
  // the brick band that follows the gable
  stand([CHANCEL_EAST, -6.6], [CHANCEL_EAST, 0.05]) material(BRICK) slab(0.05, 0.1) difference() { polygon([[0, 6.3], [3.3, 8.45], [6.65, 6.3], [6.65, 7.7], [3.3, 9.85], [0, 7.7]]); polygon([[-1, 5.9], [3.3, 8.72], [7.6, 5.9], [7.6, 5], [-1, 5]]); }
  // diagonal buttresses with small gables on their tops
  for (c = [[-6.6, 45], [0.05, 135]]) translate([CHANCEL_EAST, c[0], 0]) rotate(c[1]) {
    translate([0, 0.3, 0]) pier(0.8, [[1.1, 3.0], [0.55, 7.2]], BRICK, 0, 1.5);
    material(BRICK) box([-0.4, -0.5, 6], [0.4, 0.3, 8.0]);
    material("dark-red-brick") translate([0, 0.33, 8.0]) rotate([90, 0, 0]) linear_extrude(0.88) polygon([[-0.44, 0], [0.44, 0], [0, 0.24]]);
  }
}
// ivy on the south corner, from Commons 136094695
part("chancel") {
  stand([CHANCEL_EAST, -6.6], [CHANCEL_EAST, 0.05]) material("climbing-leaves") slab(0, 0.16) polygon([[-0.2, 0.3], [2.0, 0.3], [1.85, 0.9], [2.1, 1.3], [1.75, 1.7], [2.0, 2.2], [1.6, 2.5], [1.85, 3.1], [1.45, 3.2], [1.6, 3.9], [1.2, 3.8], [1.3, 4.6], [0.95, 4.5], [0.95, 5.3], [0.65, 4.9], [0.45, 5.6], [0.25, 4.9], [-0.05, 5.2], [-0.2, 4.4]]);
}
module chancel_side(north) { if (north == 1) stand([CHANCEL_EAST, 0.05], [EAST, 0.05]) children(); else stand([EAST, -6.6], [CHANCEL_EAST, -6.6]) children(); }

// ---------- tower ----------

function sides(b) = [[b[0], [b[1][0], b[0][1]]], [[b[1][0], b[0][1]], b[1]], [b[1], [b[0][0], b[1][1]]], [[b[0][0], b[1][1]], b[0]]];  // south, east, north, west
module block(b, from, to, out = 0) translate([b[0][0] - out, b[0][1] - out, from]) cube([b[1][0] - b[0][0] + 2 * out, b[1][1] - b[0][1] + 2 * out, to - from]);

part("tower") {
  openings() {
    material(OLD) { block(LOWER, -0.6, SLOPE[0]); block(LOWER, -0.6, 1.4, 0.34); block(LOWER, 1.3, 2.0, 0.22); block(LOWER, 1.9, 2.95, 0.1); }
    stand([LOWER[0][0] - 0.34, 13], [LOWER[0][0] - 0.34, 5.4]) translate([5.6, 0, 0]) opening("pointed", 1.0, 2.6, depth = 0.9, fill = "dark-timber", sides = TRIM, rise = 0.9);
    stand([LOWER[0][0], 13], [LOWER[0][0], 5.4]) translate([4.4, 0, 3.3]) tracery_window(0.8, 1.95, 1, "plain", rise = 0.75, depth = 0.3, stone = TRIM, glass = GLASS, bar = 0.05, ring = TRIM, ring_width = 0.3);
    stand([5.52, 5.4], [5.52, 8.1]) translate([1.55, 0, 3.95]) opening("pointed", 0.22, 1.25, depth = 0.9, fill = "shadow", sides = TRIM, ring = TRIM, ring_width = 0.14, rise = 0.2);
  }
  stand([LOWER[0][0] - 0.34, 13], [LOWER[0][0] - 0.34, 5.4]) translate([5.6, 0, 0]) rings("pointed", 1.0, 2.6, 0.9, [[0, 0.12, 0.03], [0.12, 0.24, 0.09], [0.24, 0.32, 0.16]], $fn = 24);
  material(DARK) difference() { union() { block(LOWER, 1.38, 1.5, 0.4); block(LOWER, 1.98, 2.1, 0.28); block(LOWER, 2.93, 3.07, 0.18); } translate([-4, 6.55, 0]) cube([2.5, 1.7, 2.75]); }
  // the stair in the south-east corner
  material(OLD) difference() {
    union() { box([4.6, 5.45, 0.5], [5.5, 7.95, SLOPE[0] + 0.5]); box([4, 5.55, SLOPE[0]], [5.0, 7.85, 12.3]); }
    translate([5.3, 6.95, 3.9]) cube([1, 0.24, 1.3]);
    translate([4.8, 6.9, 10.3]) cube([1, 0.14, 0.9]);
  }
  material("shadow") translate([4.85, 6.88, 10.25]) cube([0.1, 0.18, 1]);
  material(DARK) { hull() { box([4.6, 5.4, 8.45], [5.62, 8.05, 8.6]); box([4.6, 5.5, 9.2], [4.95, 7.9, 9.3]); } hull() { box([4.5, 5.5, 12.25], [5.1, 7.9, 12.4]); box([4.5, 5.6, 12.9], [4.62, 7.8, 12.95]); } }
  // the slope between the two widths
  material(DARK) { hull() { block(LOWER, SLOPE[0], SLOPE[0] + 0.15, 0.12); block(UPPER, SLOPE[1] - 0.05, SLOPE[1], 0.02); } }
  // the half-round Norman shafts at the corners
  material(COPING) for (p = [[-2.4, 12.45], [-1.85, 13], [4.75, 13], [5.3, 12.45], [5.5, 5.75]]) translate([p[0], p[1], 2.8]) { cylinder(r = 0.33, h = 4.4, $fn = 16); translate([0, 0, 4.4]) cylinder(r1 = 0.4, r2 = 0.05, h = 0.55, $fn = 16); }
  openings() {
    material(OLD) block(UPPER, SLOPE[0], ROOF);
    for (s = sides(UPPER)) stand(s[0], s[1]) translate([3.2, 0, 13.15]) tracery_window(1.45, 3.4, 2, "geometric", rise = 1.1, depth = 0.4, stone = TRIM, glass = "dark-slate", bar = 0.12, ring = TRIM, ring_width = 0.22);
  }
  material(DARK) { block(UPPER, 12.9, 13.08, 0.1); block(UPPER, 17.65, 17.85, 0.14); }
  for (c = [[UPPER[0], -45], [[UPPER[1][0], UPPER[0][1]], 45], [UPPER[1], 135], [[UPPER[0][0], UPPER[1][1]], 225]]) translate([c[0][0], c[0][1], 0]) rotate(c[1]) translate([0, 0.3, 0]) pier(0.62, [[0.72, 12.6], [0.58, 15.7]], OLD, 8.3);
  material(DARK) difference() {
    block(UPPER, ROOF - 0.1, TOP, 0.03);
    block(UPPER, ROOF - 0.2, TOP + 1, -0.42);
    for (a = [0, 90], i = [-1 : 1]) translate([1.4, 9.1, CRENEL]) rotate(a) translate([i * 1.82 - 0.38, -5, 0]) cube([0.76, 10, 2]);
  }
  material("weathered-lead") translate([1.4, 9.1, ROOF - 0.1]) rotate(45) cylinder(r1 = 4.1, r2 = 0.3, h = 0.85, $fn = 4);
  // mast and weathercock
  material("grey-paint") translate([1.4, 9.1, ROOF]) { cylinder(r1 = 0.17, r2 = 0.08, h = 24.2 - ROOF, $fn = 10); cylinder(r = 0.025, h = VANE - 0.45 - ROOF, $fn = 6); }
  material("gold-paint") translate([1.4, 9.1, VANE - 0.45]) rotate(20) slab(0.02, 0.02) polygon([[-0.38, 0.12], [-0.42, 0.42], [-0.2, 0.25], [0.08, 0.25], [0.16, 0.46], [0.3, 0.36], [0.2, 0.1], [0, 0], [-0.2, 0.02]]);
}

// ---------- the clock over the south door ----------

// Zero is the middle of the dial, on the face of the wall. Sizes from Commons 139485743 and 57855742, with the dial 0.78 m across
// A Roman numeral `high` with its foot on zero, made of thick and thin strokes with serifs
NUMERALS = ["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"];
function wide_of(c) = c == "I" ? 0.036 : 0.066;
function before(text, n) = n == 0 ? 0 : before(text, n - 1) + wide_of(text[n - 1]);
module stroke(a, b, thick) polygon([[a[0] - thick / 2, a[1]], [a[0] + thick / 2, a[1]], [b[0] + thick / 2, b[1]], [b[0] - thick / 2, b[1]]]);
module numeral(text, high) translate([-before(text, len(text)) / 2, 0]) for (i = [0 : len(text) - 1]) let (c = text[i], w = wide_of(c)) translate([before(text, i) + w / 2, 0]) {
  serif = 0.007;
  if (c == "I") { stroke([0, 0], [0, high], 0.016); for (z = [0, high - serif]) translate([-0.0165, z]) square([0.033, serif]); }
  if (c == "V") { stroke([0, 0], [-0.021, high], 0.018); stroke([0.002, 0], [0.023, high], 0.008); for (x = [-0.021, 0.023]) translate([x - 0.014, high - serif]) square([0.028, serif]); }
  if (c == "X") { stroke([0.021, 0], [-0.021, high], 0.018); stroke([-0.021, 0], [0.021, high], 0.008); for (x = [-0.021, 0.021], z = [0, high - serif]) translate([x - 0.014, z]) square([0.028, serif]); }
}
module stroke_line(path, wide) for (i = [0 : len(path) - 2]) hull() for (p = [path[i], path[i + 1]]) translate(p) circle(wide / 2, $fn = 6);
part("clock") translate([-16.2, -13.35, 5.0]) {
  CASE = 0.37;  // half the width of the case
  FLOOR = 1.36; // where the figures stand
  EAVES = 1.98;
  // the case. Father Time, painted on its board, and the two men above him are in clock-figures.glb
  material("black-boards") { box([-CASE, -0.24, 0.1], [CASE, 0.05, FLOOR]); box([-CASE - 0.04, -0.46, FLOOR - 0.05], [CASE + 0.04, 0.05, FLOOR]); for (x = [-CASE, CASE - 0.07]) box([x, -0.28, 0.1], [x + 0.07, -0.2, FLOOR]); }
  material("weathered-lead") slab(0, 0.25) translate([0, 0.4]) arch("round", 0.5, 0.86);
  material("black-boards") slab(0, 0.265) for (i = [0 : 8]) let (a = 180 * i / 8) translate([0.25 * cos(a), 1.01 + 0.25 * sin(a)]) circle(0.022, $fn = 8);
  // the open stage where the two figures strike the bells
  material("shadow") box([-CASE + 0.03, -0.04, FLOOR], [CASE - 0.03, 0.04, EAVES]);
  material("black-boards") {
    for (x = [-CASE, -0.018, CASE - 0.045], y = [-0.44, -0.08]) if (x != -0.018 || y < -0.2) box([x, y, FLOOR], [x + (x == -0.018 ? 0.036 : 0.045), y + 0.045, EAVES]);
    for (x = [-CASE, CASE - 0.03], z = [0.14, 0.28, 0.42]) box([x, -0.42, FLOOR + z], [x + 0.03, -0.06, FLOOR + z + 0.02]);
    box([-CASE, -0.44, EAVES - 0.03], [CASE, 0.05, EAVES + 0.02]);
  }
  // painted boards above two ogee arches with a cusped edge: a moon, a golden head with wings, and a star
  material("weathered-lead") slab(-0.415, 0.43) for (x = [-0.172, 0.172]) translate([x, EAVES - 0.175]) ogee(0.33, 0.145);
  material("black-boards") slab(-0.415, 0.445) for (x = [-0.172, 0.172]) translate([x, EAVES - 0.175]) {
    edge = [for (i = [0 : 12]) let (t = i / 6 - 1, k = 1 - 2 * abs(t)) [t * 0.152, 0.145 * (0.5 + 0.5 * k * k * k)]];
    stroke_line(edge, 0.016); for (i = [1 : 11]) translate(edge[i] + [0, 0.013]) circle(0.006, $fn = 6);
  }
  material("weathered-stone") slab(-0.43, 0.436) {
    translate([-0.29, EAVES - 0.07]) difference() { circle(0.04, $fn = 20); translate([0.02, 0.01]) circle(0.034, $fn = 20); }
    translate([0.29, EAVES - 0.07]) for (r = [0, 60]) rotate(r + 30) circle(0.04, $fn = 3);
    for (x = [-1, 1]) scale([x, 1]) polygon([[0.02, EAVES - 0.1], [0.06, EAVES - 0.085], [0.11, EAVES - 0.035], [0.075, EAVES - 0.035], [0.025, EAVES - 0.065]]);
  }
  material("bright-gold-paint") slab(-0.43, 0.442) translate([0, EAVES - 0.078]) scale([0.85, 1]) circle(0.034, $fn = 16);
  // the bells: one for each man, and the big one behind
  material("dark-bronze") { for (side = [-1, 1]) translate([side * 0.3, -0.3, FLOOR + 0.3]) { cylinder(r1 = 0.062, r2 = 0.045, h = 0.03, $fn = 16); translate([0, 0, 0.03]) cylinder(r1 = 0.045, r2 = 0.01, h = 0.03, $fn = 16); } translate([0.07, -0.1, FLOOR + 0.3]) rotate([90, 0, 0]) cylinder(r1 = 0.1, r2 = 0.03, h = 0.05, $fn = 20); }
  // the gable and its lead
  material("black-boards") slab(0.05, 0.46) polygon([[-CASE, EAVES], [CASE, EAVES], [0, EAVES + 0.25]]);
  material("grey-paint") slab(0.05, 0.56) polygon([[-0.53, EAVES], [0, EAVES + 0.33], [0.53, EAVES], [0.53, EAVES + 0.03], [0, EAVES + 0.37], [-0.53, EAVES + 0.03]]);
  // a golden sun rising in the gable
  material("weathered-lead") slab(-0.45, 0.468) polygon([[-CASE + 0.1, EAVES + 0.045], [CASE - 0.1, EAVES + 0.045], [0, EAVES + 0.222]]);
  material("gold-paint") slab(-0.46, 0.474) translate([0, EAVES + 0.045]) { intersection() { circle(0.05, $fn = 20); translate([-1, 0]) square([2, 1]); } for (i = [0 : 8]) rotate(22.5 * i) polygon([[0.045, -0.01], [0.045, 0.01], [i % 2 == 0 ? 0.12 : 0.095, 0]]); }
  // the dial, on a square board set cornerwise in a moulded frame
  rotate([0, 45, 0]) { material("black-boards") { translate([0, -0.14, 0]) cube([0.9, 0.3, 0.9], center = true); for (r = [0 : 90 : 270]) rotate([0, r, 0]) translate([0, -0.17, 0.425]) cube([0.9, 0.3, 0.05], center = true); } }
  material("gilding") slab(0, 0.3) circle(0.39, $fn = 48);
  material("black-iron") slab(0, 0.305) circle(0.376, $fn = 48);
  material("bright-gold-paint") slab(-0.3, 0.309) { for (m = [0 : 59]) rotate(6 * m) translate([0, 0.362]) circle(m % 5 == 0 ? 0.007 : 0.004, $fn = 5); for (h = [1 : 12]) rotate(-30 * h) translate([0, 0.235]) numeral(NUMERALS[h - 1], 0.11); }
  translate([0, -0.305, 0]) clock_hands() {
    material("bright-gold-paint") { clock_hand(0.2, 0.022, 0.05, 0.02, out = 0.012, thick = 0.01); translate([0, -0.012, 0]) rotate([90, 0, 0]) linear_extrude(0.01) { polygon([[-0.02, 0.19], [0.02, 0.19], [0, 0.26]]); for (x = [-0.026, 0.026]) translate([x, 0.16]) circle(0.022, $fn = 8); } }
    material("bright-gold-paint") clock_hand(0.33, 0.032, 0.06, 0.016, out = 0.03, thick = 0.01);
  }
}

// ---------- the blocks of each wall ----------

part("nave") {
  L = norm(W_NAVE[1] - W_NAVE[0]);
  blocks(W_NAVE[0], W_NAVE[1], 1.35, [[0, 11.3], [0.35, 11.4], [3.55, 13.75], [6.8, 11.4], [L, 11.3]], [[3.7, 3.85, 2.35, 7.65, 10.95], [3.65, 0, 1.75, 2.1, 3.95], [3.5, 3.9, 9, 9, 4.13]], 3, [0.1, 0.55], 0.14);
}
part("aisles") {
  LS = norm(W_SOUTH[1] - W_SOUTH[0]); LN = norm(W_NORTH[1] - W_NORTH[0]); FN = norm(N0 - [-2, 6.65]);
  blocks(S0, S1, 1.35, [[0, 6.95], [30, 6.95]], concat([[DOOR_S, 0, 1.38, 3.1, 4.6], [DOOR_S, 4.3, 0.6, 7.5, 7.5], [12, 1.95, 30, 2.47, 2.47], [12, 4.34, 30, 4.52, 4.52], [0.35, 0, 0.36, 9, 9], [23.5, 0, 0.36, 9, 9]],
    [for (i = [0 : 4]) [-12.45 - S0[0] + i * BAY_S, 2, 1.27, 4.35, 6.62]], [for (i = [0 : 4]) [-14.3 - S0[0] + i * BAY_S, 0, 0.36, 5.7, 5.7]]), 11, [0.16, 0.42], 0.95, 1);
  blocks(W_SOUTH[0], W_SOUTH[1], 1.35, [[0, 7.6], [2.75, 9.4], [6.1, 7.55], [LS, 7.5]], [[2.75, 2.4, 1.78, 5.95, 8.7], [3, 2.26, 9, 2.48, 2.48], [0.35, 0, 0.36, 6.7, 6.7], [6.3, 0, 0.36, 6.7, 6.7]], 23, [0.1, 0.3], 0.16);
  blocks(W_NORTH[0], W_NORTH[1], 1.35, [[0, 7.5], [0.6, 7.55], [3.77, 9.55], [LN, 7.8]], [[3.75, 2.35, 1.78, 5.9, 8.65], [3, 2.26, 9, 2.48, 2.48], [0.35, 0, 0.36, 6.7, 6.7], [5.95, 0, 0.36, 6.7, 6.7]], 37, [0.08, 0.26], 0.16);
  blocks([-2, 6.65], N0, 1.35, [[0, 6.95], [30, 6.95]], concat([[15.5, 0, 1.35, 2.1, 3.7], [15.5, 3.8, 0.95, 5.5, 5.5], [7, 1.95, 7.2, 2.47, 2.47], [FN - 0.35, 0, 0.36, 9, 9]],
    [for (i = [0 : 2]) [3.05 + i * BAY, 2, 1.27, 4.35, 6.62]], [for (i = [0 : 2]) [5.1 + i * BAY, 0, 0.36, 5.7, 5.7]]), 41, [0.14, 0.4], 0.12);
  blocks([EAST, -13.35], [EAST, -6.65], 0.9, [[0, 7.5], [0.6, 7.55], [3.95, 9.4], [6.7, 7.6]], [[3.3, 2.8, 1.78, 6.35, 9.1], [0.4, 0, 0.36, 6.7, 6.7]], 53, [0.15, 0.4], 0.2);
}
part("tower") {
  for (i = [1 : 3]) let (s = sides(UPPER)[i]) blocks(s[0], s[1], 9.45, [[0, 17.55], [9, 17.55]], [[3.2, 13.05, 1.0, 15.45, 16.85], [3, 12.86, 9, 13.1, 13.1]], 60 + i, [0.2, 0.55], 0.2);
  let (s = sides(UPPER)[0]) blocks(s[0], s[1], 11.6, [[0, 17.55], [9, 17.55]], [[3.2, 13.05, 1.0, 15.45, 16.85], [3, 12.86, 9, 13.1, 13.1]], 60, [0.2, 0.55], 0.2);
  for (i = [1 : 3]) let (s = sides(LOWER)[i]) blocks(s[0], s[1], 3.1, [[0, 7.95], [9, 7.95]], i == 3 ? [[4.4, 3.1, 0.75, 4.6, 5.65]] : i == 1 ? [[1.3, 0, 1.4, 9, 9]] : [], 70 + i, [0.2, 0.45], 0.2);
}
