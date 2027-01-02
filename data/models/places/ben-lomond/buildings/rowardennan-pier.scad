use <openheritage-1.scad>

// The old steamer pier. x runs out from the shore, and zero is the water of the loch. Its line is from OpenStreetMap, and its
// shape from photographs. Lengths are judged against the gate and the people in them.
DECK = 2;                 // the head, above the water
ROAD = 1.75;              // the stone causeway
GANG = [0.2, 11];         // the gangway from the causeway to the head
HEAD = [11, 18.5];
HALF = 13.5;              // the head along the shore, from its middle
WIDE = 1.25;              // half the gangway
LOW = 0.55;               // the landing stages at each end
RAIL = 1.1;

module rail(a, b, n) let (up = [0, 0, RAIL]) material("grey-paint") {
  for (k = [1, 0.55, 0.15]) bar(a + up * k, b + up * k, 0.05);
  for (i = [0 : n]) let (p = a + (b - a) * i / n) bar(p, p + up, 0.055);
}
// the causeway: setts between two rough walls
material("setts") box([-13, -2.2, -2], [GANG[0] + 0.3, 2.2, ROAD]);
material("rubble") for (s = [-1, 1]) hull() {
  box([-12, s * 2.5 - 0.3, -2], [-11.9, s * 2.5 + 0.3, ROAD + 0.55]);
  box([GANG[0], s * 1.9 - 0.3, -2], [GANG[0] + 0.1, s * 1.9 + 0.3, ROAD + 0.75]);
}
// the gangway on its steel beams
material("timber") hull() { box([GANG[0], -WIDE, ROAD - 0.06], [GANG[0] + 0.05, WIDE, ROAD + 0.02]); box([GANG[1], -WIDE, DECK - 0.08], [GANG[1] + 0.05, WIDE, DECK]); }
material("grey-paint") for (s = [-1, 1]) hull() { box([GANG[0], s * WIDE - 0.06, ROAD - 0.5], [GANG[0] + 0.05, s * WIDE + 0.06, ROAD + 0.03]); box([GANG[1], s * WIDE - 0.06, DECK - 0.5], [GANG[1] + 0.05, s * WIDE + 0.06, DECK + 0.01]); }
for (s = [-1, 1]) rail([GANG[0], s * WIDE, ROAD], [GANG[1], s * WIDE, DECK], 6);
// the head: planks with gaps, on two beams, on rows of posts with braces
material("silvered-timber") for (x = [HEAD[0] : 0.5 : HEAD[1] - 0.3]) box([x, -HALF, DECK - 0.1], [x + 0.44, HALF, DECK]);
material("dark-timber") {
  for (x = [HEAD[0] + 0.1, (HEAD[0] + HEAD[1]) / 2, HEAD[1] - 0.45]) {
    box([x, -HALF, DECK - 0.45], [x + 0.3, HALF, DECK - 0.1]);
    box([x + 0.05, -HALF, LOW - 0.35], [x + 0.25, HALF, LOW - 0.12]);
    for (y = [-HALF + 0.15 : 2.42 : HALF]) box([x, y, -2.5], [x + 0.28, y + 0.28, DECK - 0.1]);
  }
  for (i = [0 : 2 : 10]) let (y = -HALF + 0.3 + i * 2.42) {
    bar([HEAD[0] + 0.25, y, LOW - 0.3], [HEAD[0] + 0.25, min(y + 2.42, HALF - 0.1), DECK - 0.3], 0.12);
    bar([HEAD[1] - 0.3, min(y + 2.42, HALF - 0.1), LOW - 0.3], [HEAD[1] - 0.3, y, DECK - 0.3], 0.12);
  }
  // the gate across its way in, which is kept shut
  for (s = [-1, 1]) box([HEAD[0] + 0.05, s * WIDE - 0.1, DECK], [HEAD[0] + 0.25, s * WIDE + 0.1, DECK + 1.35]);
  for (z = [0.25, 0.6, 1.1]) box([HEAD[0] + 0.1, -WIDE, DECK + z], [HEAD[0] + 0.18, WIDE, DECK + z + 0.1]);
  bar([HEAD[0] + 0.14, -WIDE, DECK + 0.2], [HEAD[0] + 0.14, WIDE, DECK + 1.15], 0.08);
  bar([HEAD[0] + 0.14, WIDE, DECK + 0.2], [HEAD[0] + 0.14, -WIDE, DECK + 1.15], 0.08);
}
// rails along the landward side and round both ends of the head
for (s = [-1, 1]) {
  rail([HEAD[0] + 0.1, s * (WIDE + 0.1), DECK], [HEAD[0] + 0.1, s * (HALF - 0.05), DECK], 7);
  rail([HEAD[0] + 0.1, s * (HALF - 0.05), DECK], [HEAD[1] - 1, s * (HALF - 0.05), DECK], 3);
}
material("iron") for (y = [-9, 0, 9]) translate([HEAD[1] - 0.5, y, DECK - 0.1]) cylinder(r = 0.15, h = 0.6, $fn = 12);
// the lower landing stage, with a flight of steps down to it
for (s = [-1, 1]) {
  material("timber") box([HEAD[0] - 1.5, min(s * 4, s * (HALF + 2.5)), LOW - 0.1], [HEAD[0] - 0.1, max(s * 4, s * (HALF + 2.5)), LOW]);
  material("timber") box([HEAD[0] - 0.2, min(s * HALF, s * (HALF + 2.5)), LOW - 0.1], [HEAD[1], max(s * HALF, s * (HALF + 2.5)), LOW]);
  material("dark-timber") for (y = [4.2, 9, HALF + 2.2]) box([HEAD[0] - 1.4, s * y - 0.12, -2.5], [HEAD[0] - 1.16, s * y + 0.12, LOW - 0.08]);
  material("dark-timber") for (x = [HEAD[0] + 2, HEAD[1] - 0.4]) box([x, s * (HALF + 2.2) - 0.12, -2.5], [x + 0.24, s * (HALF + 2.2) + 0.12, LOW - 0.08]);
  material("grey-paint") for (i = [0 : 7]) let (t = i / 8) box([HEAD[0] - 1.35, s * (1.5 + t * 2.7) - 0.17, DECK - 0.1 - t * (DECK - LOW) - 0.05], [HEAD[0] - 0.35, s * (1.5 + t * 2.7) + 0.17, DECK - 0.1 - t * (DECK - LOW)]);
  for (x = [HEAD[0] - 1.38, HEAD[0] - 0.32]) rail([x, s * 1.5, DECK - 0.1], [x, s * 4.3, LOW], 3);
}
