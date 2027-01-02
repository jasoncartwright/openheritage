"""Opens finished places in a real browser, with the site's code from here, to see that a change to it broke none of them.

The site's code goes live as soon as it is merged, before any place is made again. So it has to work with the files that are
on the public map now, and with models that were just built here, which name every material that there is. A graphics card that turns down some code says so only in the
browser's log, and the map opens without those buildings. So this reads the log, and looks whether buildings are drawn.
"""

import base64
import html
import http.server
import json
import re
import threading
import urllib.error
from urllib.parse import urlsplit

from .build import BUILD
from .camera import COUNTS, FILES, PUBLIC, from_the_web, showing
from .serve import SITE, Handler
from .shapes import Problem

WINDOW = 900, 600
WAIT = 600  # seconds for a place. A computer without a graphics card is slow
AFTER = 45  # seconds that a map gets to finish after something in it went wrong
DRAWN = 0.01  # how much of the picture has to be different without the buildings, when it looks at the largest
THIN = 0.02  # less than that is enough for a long hedge or wall: this times its surface, as a share of a square as wide as it is long
SAYS = """<script>
  // First on the page, so that nothing goes wrong before it listens
  const TELL = (what, about) => fetch(`/tell/${what}`, { method: 'POST', body: JSON.stringify(about) });
  // A picture that has an `onerror` may be missing, because the site says itself what happens then. An organisation without an icon is one
  const expected = ({ target }) => target?.tagName === 'IMG' && target.onerror;
  addEventListener('error', (e) => expected(e) || TELL('wrong', e.message ? `${e.message} (${e.filename}:${e.lineno})` : `${e.target?.src || e.target?.href} didn't load`), true);
  addEventListener('unhandledrejection', (e) => TELL('wrong', String(e.reason?.stack || e.reason)));
  const { error } = console;
  console.error = (...words) => {
    TELL('wrong', words.map((word) => word?.stack || String(word)).join(' '));
    error.apply(console, words);
  };
</script>"""
LOOKS = """<script type="module">
  import { flatToLngLat } from '/js/flat.js';
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  while (!window.heritage) await wait(200);
  await wait(1000); // for it to go to its opening view
  const { map, W: { built }, D } = window.heritage;
  const settled = async () => {
    for (let ready = 0, tries = 0; ready < 4 && tries < 240; tries++) {
      await wait(250);
      ready = map.areTilesLoaded() ? ready + 1 : 0;
    }
  };
  const canvas = document.createElement('canvas');
  const pixels = canvas.getContext('2d', { willReadFrequently: true });
  // What has been drawn can only be read before the browser shows it
  const drawn = () =>
    new Promise((r) => {
      map.once('render', () => {
        const from = map.getCanvas();
        [canvas.width, canvas.height] = [from.width, from.height];
        pixels.drawImage(from, 0, 0);
        r({ data: pixels.getImageData(0, 0, canvas.width, canvas.height).data, picture: canvas.toDataURL('image/jpeg', 0.85) });
      });
      map.triggerRepaint();
    });
  const different = (a, b) => {
    let count = 0;
    for (let i = 0; i < a.length; i += 4)
      if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 24) count++;
    return count / (a.length / 4);
  };
  map.stop();
  map.jumpTo({ ...D.view, padding: { left: 0, top: 0, right: 0, bottom: 0 } });
  await settled();
  const opening = (await drawn()).picture;
  // Its largest building that stands now, from the south and near enough to fill a good part of the picture. The largest
  // has the most surface for how long it is, because a wall can cross a whole mountain and hardly show
  const stands = new Map();
  const { array } = built.solid.geometry.index;
  const corner = (i) => built.pos.subarray(array[i] * 3, array[i] * 3 + 3);
  for (let i = 0; i < array.length; i += 3) {
    const [a, b, c] = [corner(i), corner(i + 1), corner(i + 2)];
    const [p, q] = [b, c].map((to) => [to[0] - a[0], to[1] - a[1], to[2] - a[2]]);
    const area = Math.hypot(p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]) / 2;
    const k = built.feature[array[i]];
    stands.set(k, (stands.get(k) || 0) + area);
  }
  const long = (k) => Math.max(built.box[k][3] - built.box[k][0], built.box[k][4] - built.box[k][1], built.box[k][5] - built.box[k][2], 2);
  const [largest] = [...stands.keys()].sort((a, b) => stands.get(b) / long(b) - stands.get(a) / long(a));
  if (largest === undefined) await TELL('done', { opening, stands: 0 });
  else {
    const [w, s, , e, n] = built.box[largest];
    const center = flatToLngLat((w + e) / 2, (s + n) / 2);
    const metres = (40075016 * Math.cos((center[1] * Math.PI) / 180)) / 512; // in a pixel, zoomed right out
    map.jumpTo({ center, bearing: 0, pitch: 50, zoom: Math.min(Math.log2((metres * innerHeight * 0.5) / long(largest)), map.getMaxZoom()) });
    await settled();
    const withThem = await drawn();
    built.group.visible = false;
    const without = await drawn();
    built.group.visible = true;
    built.showPast(true); // the former ones are drawn too, for the log
    await drawn();
    await TELL('done', {
      opening,
      closer: withThem.picture,
      stands: stands.size,
      name: built.ids[largest],
      share: different(withThem.data, without.data),
      surface: stands.get(largest) / long(largest) ** 2,
    });
  }
</script>
</body>"""


class NotOnline(Problem):
    """The place isn't on the public map yet."""


class Opens(Handler):
    """The site from here, and the files of one place from the public map or from build/."""

    def do_GET(self):
        path = urlsplit(self.path).path
        slug, found = self.server.slug, None
        if path == f"/place/{slug}":
            lines = (SITE / "index.html").read_text(encoding="utf-8").splitlines()
            page = "\n".join(line for line in lines if not COUNTS.search(line))
            found = page.replace("<head>", f"<head>{SAYS}", 1).replace("</body>", LOOKS, 1).encode(), "text/html; charset=utf-8"
        elif path == f"/place/{slug}/latest.json":
            found = json.dumps(self.server.latest).encode(), "application/json"
        elif path.startswith(f"/place/{slug}/built/"):  # in build/<slug>/, which is where Handler looks
            self.path = path.replace("/built/", "/", 1)
        elif path.startswith("/place/"):
            try:
                found = from_the_web(f"{FILES}{self.path}")
            except OSError as error:
                return self.send_error(getattr(error, "code", 502))
        if not found:
            return super().do_GET()
        self.send_response(200)
        self.send_header("Content-Type", found[1])
        self.send_header("Content-Length", str(len(found[0])))
        self.end_headers()
        self.wfile.write(found[0])

    def do_POST(self):
        about = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.send_response(204)
        self.end_headers()
        if self.path == "/tell/wrong":
            self.server.wrong.append(about)
            self.server.went_wrong.set()
        elif self.path == "/tell/done":
            self.server.found = about
            self.server.done.set()

    def log_error(self, *_):
        pass


def published(slug):
    """Where the public map has each kind of file of a place, which its page says."""
    try:
        page = from_the_web(f"{PUBLIC}/place/{slug}")[0].decode()
    except urllib.error.HTTPError as error:
        if error.code == 404:
            raise NotOnline(f"{slug} isn't on the public map yet") from error
        raise Problem(f"The public map answered {error.code} for {slug}") from error
    except OSError as error:
        raise Problem(f"The public map can't be reached: {error}") from error
    settings = re.search(r'<script type="application/json" id="settings">(.*?)</script>', page)
    latest = json.loads(settings[1]).get("latest") if settings else None
    if not latest and (before := re.search(r'data-latest="([^"]*)"', page)):  # how pages said it until January 2027
        latest = json.loads(html.unescape(before[1]))
    if not latest:
        raise NotOnline(f"{slug} has no map on the public site yet")
    return latest


def opens(slug, built=False):
    """What is wrong with the map of a place, in words, and the pictures that were taken of it."""
    latest = published(slug)
    if built:
        if not (BUILD / slug / "latest.json").is_file():
            raise Problem(f"Build it first with: python3 -m pipeline build {slug}")
        latest["model"] = f"/place/{slug}/built"
        latest.get("versions", {}).pop("model", None)
    maps = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Opens)
    maps.slug, maps.latest, maps.wrong, maps.found = slug, latest, [], None
    maps.went_wrong, maps.done = threading.Event(), threading.Event()
    with showing(maps, f"/place/{slug}", WINDOW):
        for _ in range(WAIT):
            if maps.done.wait(1) or maps.went_wrong.is_set():
                break
        maps.done.wait(AFTER if maps.went_wrong.is_set() else 0)
    return faults(maps.wrong, maps.found), _keep(f"{slug}-built" if built else slug, maps.found or {})


def faults(wrong, found):
    """What the browser said, once each, and whether the buildings were drawn."""
    said = [_short(words) for words in dict.fromkeys(wrong)]
    if not found:
        said.append("The map didn't finish loading")
    elif found["stands"] and found["share"] < min(DRAWN, THIN * found["surface"]):
        said.append(f"The buildings aren't drawn. It looked at {found['name']}")
    return said


def _short(words, most=600):
    """The part of a message that says what is wrong. The browser sends the whole program that didn't work with it."""
    lines = [line.strip() for line in words.splitlines() if line.strip()]
    errors = [line for line in lines if line.startswith("ERROR")]
    return "\n  ".join([lines[0], *errors] if errors else lines)[:most] if lines else "An error without words"


def _keep(called, found):
    folder = BUILD / "opens"
    folder.mkdir(parents=True, exist_ok=True)
    kept = []
    for name in ("opening", "closer"):
        path = folder / f"{called}-{name}.jpg"
        path.unlink(missing_ok=True)
        if name in found:
            path.write_bytes(base64.b64decode(found[name].partition(",")[2]))
            kept.append(path)
    return kept
