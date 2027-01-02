// The two small pages that a chat can show beside an answer: places on a map, and a building in 3D. They follow MCP Apps
// (https://github.com/modelcontextprotocol/ext-apps). The chat puts them in a frame that can only reach the addresses named here, and hands
// them the answer of the tool. site/public/js/chat-map.js and chat-building.js draw them.
import { FILES, SITE } from '../layout.js';

const SHARED = 'https://opencommons.uk',
  TILES = 'https://maptiles.opencommons.uk';
export const VIEW_TYPE = 'text/html;profile=mcp-app';
export const MAP_PAGE = 'ui://openheritage/map.html';
export const BUILDING_PAGE = 'ui://openheritage/building.html';

const STYLE = `
:root { color-scheme: light dark; --ink: #26302a; --quiet: #5b655f; --paper: #fff; --line: #d5dbd7; --link: #1a5fb4; font: 14px/1.45 system-ui, sans-serif; }
:root[data-theme="dark"] { color-scheme: dark; --ink: #eef1ef; --quiet: #aab4ae; --paper: #1d2220; --line: #3b4440; --link: #8ab8f5; }
* { box-sizing: border-box; }
body { margin: 0; color: var(--ink); background: var(--paper); }
#stage { position: relative; height: 420px; overflow: hidden; background: #dfe6e4; }
:root[data-theme="dark"] #stage { background: #2b3330; }
.full #stage { height: calc(100vh - var(--under, 90px)); }
#status { position: absolute; inset: 0; display: grid; place-content: center; padding: 1rem; text-align: center; }
#words { padding: 10px 14px; }
p, h1, ul { margin: 0 0 4px; }
h1 { font-size: 1rem; }
button, a { font: inherit; }
a, .link { color: var(--link); background: none; border: 0; padding: 0; cursor: pointer; text-decoration: underline; text-align: left; }
.quiet { color: var(--quiet); font-size: 12px; }
.gone { font-weight: 600; }
.tools { position: absolute; top: 10px; right: 10px; display: flex; flex-direction: column; gap: 4px; z-index: 2; }
.tools button { width: 32px; height: 32px; border: 1px solid var(--line); border-radius: 4px; color: var(--ink); background: var(--paper); cursor: pointer; }
:focus-visible { outline: 2px solid var(--link); outline-offset: 2px; }
[hidden] { display: none !important; }`;

const page = (title, script, more = '') => `<!doctype html>
<html lang="en-GB">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${title}</title>
${more}<style>${STYLE}</style>
</head>
<body>
<div id="stage"><p id="status" role="status">Loading</p></div>
<div id="words"></div>
<script type="module" src="${SITE}/js/${script}.js"></script>
</body>
</html>
`;

export const VIEWS = [
  {
    uri: MAP_PAGE,
    name: 'map',
    title: 'Places on a map',
    description: 'What show_map shows in a chat.',
    html: page('Places on a map', 'chat-map', `<link rel="stylesheet" href="${SHARED}/shared/maplibre-gl.css" />\n`),
    csp: { connectDomains: [SITE, SHARED, TILES], resourceDomains: [SITE, SHARED, TILES] },
  },
  {
    uri: BUILDING_PAGE,
    name: 'building',
    title: 'A building in 3D',
    description: 'What show_in_3d shows in a chat.',
    html: page('A building in 3D', 'chat-building'),
    csp: { connectDomains: [SITE, FILES], resourceDomains: [SITE] },
  },
];
