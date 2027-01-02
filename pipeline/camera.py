"""Takes pictures of the finished map, in a browser on this computer that nobody sees."""

import http.server
import io
import json
import re
import subprocess
import tempfile
import threading
import urllib.request
from contextlib import contextmanager
from urllib.parse import parse_qs, urlsplit

from .preview import find_browser
from .serve import SITE, Handler, server
from .shapes import Problem

WINDOW = 1600, 900
WAIT = 240  # seconds for each picture. A computer without a graphics card is slow
PUBLIC, FILES = "https://openheritage.uk", "https://files.openheritage.uk"
COUNTS = re.compile(r"tally\.js|cloudflareinsights")  # scripts that count visitors, and this isn't one
ASK = "pictures"  # an address with this in it gets the map alone, which sends its pictures back
SENDS = """<style>
  body > *:not(#stage), #stage > *:not(#map) { display: none !important }
  #stage { position: fixed !important; inset: 0 }
</style>
<script type="module">
  const SHOTS = [];
  const EYE = 1.6; // metres from the ground to a camera, if the shot doesn't say
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  while (!window.heritage) await wait(200);
  await wait(1500); // for it to go to the thing in the address
  const { map, stand, room } = window.heritage;
  // What is laid over the ground, and the other places. The public site can still be one that hasn't got them all
  const laid = ['sel-fill', 'sel-line', 'towns', 'dots', 'kinds', 'near-kinds', 'names', 'modelled', 'modelled-names', 'pictures'];
  for (const { id, source } of map.getStyle().layers)
    if (laid.includes(id) || source === 'around') map.setLayoutProperty(id, 'visibility', 'none');
  const settled = async () => {
    // The ground gets sharper in steps, so it has to have been ready for a while
    for (let ready = 0; ready < 12; ready++) {
      await wait(250);
      if (!map.areTilesLoaded()) ready = 0;
    }
  };
  const still = { padding: { left: 0, top: 0, right: 0, bottom: 0 } };
  const usual = map.getVerticalFieldOfView();
  for (const [i, shot] of SHOTS.entries()) {
    room?.(shot.view); // the public site can still be one that has no viewpoints in rooms
    if (shot.view) {
      map.setCenterClampedToGround(true); // an eye before this one may have changed both
      map.setVerticalFieldOfView(usual);
      const to = shot.view.from ? stand(shot.view) : shot.view;
      if (to.elevation !== undefined) {
        map.setMaxPitch(179);
        map.setCenterClampedToGround(false); // it looks up, at a point in the air
      }
      map.jumpTo({ ...to, ...still });
    } else if (shot.eye) {
      map.setMaxZoom(26);
      map.setMaxPitch(179);
      map.setCenterClampedToGround(false); // or it looks at the ground below the thing
      map.setVerticalFieldOfView(shot.angle);
      const [x, y, high] = shot.at;
      map.jumpTo({ center: [x, y], zoom: 18, pitch: 0, ...still });
      await settled();
      const there = Math.max(map.queryTerrainElevation(shot.eye) ?? shot.ground, shot.sea ?? -Infinity); // where the photographer stood, or sailed
      map.jumpTo({ ...map.calculateCameraOptionsFromTo(shot.eye, shot.high ?? there + (shot.up ?? EYE), [x, y], high), ...still });
    } else map.jumpTo(still);
    await settled();
    // What has been drawn can only be read before the browser shows it
    const body = await new Promise((r) => {
      map.once('render', () => map.getCanvas().toBlob(r));
      map.triggerRepaint();
    });
    await fetch(`${location.pathname}?number=${i}`, { method: 'POST', body });
  }
</script>
</head>"""


class Sends(Handler):
    """The map alone, for an address that asks for it, and what it sends back."""

    def do_GET(self):
        if urlsplit(self.path).query != ASK:
            return super().do_GET()
        script = SENDS.replace("SHOTS = []", f"SHOTS = {json.dumps(self.server.shots)}")
        lines = self.page().splitlines()
        page = "\n".join(line for line in lines if not COUNTS.search(line)).replace("</head>", script, 1).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(page)))
        self.end_headers()
        self.wfile.write(page)

    def page(self):
        return (SITE / "index.html").read_text(encoding="utf-8")

    def do_POST(self):
        sent = self.rfile.read(int(self.headers["Content-Length"]))
        self.send_response(204)
        self.end_headers()
        if number := parse_qs(urlsplit(self.path).query).get("number"):  # the public site sends some figures of its own
            self.server.pictures[int(number[0])] = sent
            self.server.arrived[int(number[0])].set()

    def log_error(self, *_):
        pass


class Live(Sends):
    """The same, but with everything from the public site, as visitors get it now."""

    def page(self):
        # Its files are asked for here too, because their own site only lets the public one read them
        return re.sub(r'"files":"[^"]*",?', "", from_the_web(f"{PUBLIC}{urlsplit(self.path).path}")[0].decode())

    def do_GET(self):
        parts = urlsplit(self.path)
        if parts.query == ASK:
            return super().do_GET()
        stored = re.match(r"/place/[^/]+/(model|landscape|photo)/", parts.path)
        try:
            data, kind = from_the_web(f"{FILES if stored else PUBLIC}{self.path}")
        except OSError as error:
            return self.send_error(getattr(error, "code", 502))
        self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def from_the_web(address):
    """What is at an address on the public site, and which kind of file it is."""
    asked = urllib.request.Request(address, headers={"User-Agent": "openheritage-check/1.0"})
    with urllib.request.urlopen(asked, timeout=120) as answer:
        return answer.read(), answer.headers.get("Content-Type", "application/octet-stream")


def pictures(slug, shots, thing=None, live=False, window=WINDOW, wait=WAIT, built=False):
    """Pictures of the map of a place, one for each shot, as wide and high as the window or nearly.

    A shot is empty for the map as it opens, or as it opens on `thing`. It can have a `view`, as anything in the guide has, or an `eye`
    at a longitude and latitude, that looks `at` something with a height above the sea too. Then it needs the height of the
    `ground` where that stands, in case the map has none, that of the `sea` if there is one, and the `angle` in degrees that the window shows from bottom to top.
    `up` is how many metres the eye is above the ground, if it isn't a person's, or `high` is its height above the sea. `live` is for the map on the public site. Each has to
    arrive within `wait` seconds of the last. `built` is for a place that was built a moment ago.
    """
    from PIL import Image

    maps = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Live) if live else server(slug, 0, handler=Sends, built=built)
    maps.shots, maps.pictures, maps.arrived = shots, {}, [threading.Event() for _ in shots]
    with showing(maps, f"/place/{slug}{f'/{thing}' if thing else ''}?{ASK}", window):
        for number, arrived in enumerate(maps.arrived):
            if not arrived.wait(wait):
                raise Problem(f"The map of {slug} didn't finish loading. Look at it with: python3 -m pipeline map {slug}")
            yield Image.open(io.BytesIO(maps.pictures[number])).convert("RGB")


@contextmanager
def showing(maps, path, window=WINDOW):
    """Run a server, with a browser that has one of its pages open."""
    browser = find_browser()
    if not browser:
        raise Problem("Install Chrome or Chromium first, or set the CHROME variable to where it is")
    threading.Thread(target=maps.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        command = [browser, "--headless", "--no-sandbox", "--force-prefers-reduced-motion", "--remote-debugging-port=0"]
        command += ["--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", f"--user-data-dir={folder}"]
        command += [f"--window-size={window[0]},{window[1]}", f"http://127.0.0.1:{maps.server_port}{path}"]
        running = subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            yield
        finally:
            running.terminate()
            running.wait(20)
            maps.shutdown()
            maps.server_close()


def cut(picture, wide, high):
    """The middle of a picture, in the shape that is wide by high. The window can be a little less high than was asked for."""
    width, height = min(picture.width, picture.height * wide // high), min(picture.height, picture.width * high // wide)
    left, top = (picture.width - width) // 2, (picture.height - height) // 2
    return picture.crop((left, top, left + width, top + height))
