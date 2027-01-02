// What the pages that a chat can show have in common (site/worker/mcp/views.js has the pages). A page talks to the chat that it is in with
// messages, as https://github.com/modelcontextprotocol/ext-apps says: it says hello, is told how to look, and then gets the answer to show.
const host = window.parent;
const waiting = new Map();
let asked = 0;
export let context = {};

const post = (message) => host.postMessage({ jsonrpc: '2.0', ...message }, '*'); // there is nothing secret in any of it
function ask(method, params) {
  const id = ++asked;
  post({ id, method, params });
  return new Promise((resolve, reject) => waiting.set(id, { resolve, reject }));
}

// `show` gets the answer of the tool, and `changed` is called when the chat changes how it looks.
export function begin(name, show, changed = () => {}) {
  const adopt = (more) => {
    context = { ...context, ...more };
    const dark = context.theme ? context.theme === 'dark' : matchMedia('(prefers-color-scheme: dark)').matches;
    document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    document.body.classList.toggle('full', context.displayMode === 'fullscreen');
  };
  adopt({});
  addEventListener('message', ({ source, data }) => {
    if (source !== host || data?.jsonrpc !== '2.0') return;
    const { id, method, params, result, error } = data;
    if (!method) {
      const one = waiting.get(id);
      waiting.delete(id);
      if (error) one?.reject(new Error(error.message));
      else one?.resolve(result);
    } else if (method === 'ui/notifications/tool-result') {
      const words = params.content?.find(({ type }) => type === 'text')?.text;
      // An older chat passes on only the words, which are the same answer as JSON
      Promise.resolve(params.isError ? say(words || 'There is nothing to show.') : (async () => show(params.structuredContent || JSON.parse(words)))()).catch(() =>
        say("This can't be drawn here. The answer above has links to it."),
      );
    } else if (method === 'ui/notifications/tool-cancelled') say('This was stopped.');
    else if (method === 'ui/notifications/host-context-changed') {
      adopt(params);
      changed();
    } else if (id !== undefined)
      post(['ui/resource-teardown', 'ping'].includes(method) ? { id, result: {} } : { id, error: { code: -32601, message: 'Method not found' } });
  });
  ask('ui/initialize', {
    protocolVersion: '2026-01-26',
    appInfo: { name, version: '1.0.0' },
    appCapabilities: { availableDisplayModes: ['inline', 'fullscreen'] },
  }).then(
    (answer) => {
      adopt(answer?.hostContext);
      changed();
      post({ method: 'ui/notifications/initialized' });
      const size = () => {
        document.documentElement.style.setProperty('--under', `${document.getElementById('words').offsetHeight}px`);
        if (context.displayMode !== 'fullscreen') post({ method: 'ui/notifications/size-changed', params: { height: document.body.offsetHeight } });
      };
      new ResizeObserver(size).observe(document.body);
      size();
    },
    () => say("This chat can't show it. The answer above has links to it."),
  );
}

const status = document.getElementById('status');
export function say(words) {
  status.hidden = !words;
  status.textContent = words;
}

// Words are always put in as words, never as HTML, because other people wrote them.
export function el(tag, props = {}, ...inside) {
  const made = Object.assign(document.createElement(tag), props);
  made.append(...inside.filter((one) => one !== null && one !== undefined && one !== false));
  return made;
}
// A frame can't open a page by itself, so the chat is asked to.
export function link(url, words) {
  const made = el('a', { href: url, target: '_blank', rel: 'noopener', textContent: words });
  made.addEventListener('click', (event) => {
    event.preventDefault();
    ask('ui/open-link', { url }).catch(() => window.open(url, '_blank', 'noopener'));
  });
  return made;
}
export const button = (words, label, act) => {
  const made = el('button', { type: 'button', textContent: words, title: label, ariaLabel: label });
  made.addEventListener('click', act);
  return made;
};
// A button that makes it fill the window, if the chat can do that.
export const bigger = () =>
  context.availableDisplayModes?.includes('fullscreen') &&
  button('⤢', 'Fill the window', async () => {
    const mode = context.displayMode === 'fullscreen' ? 'inline' : 'fullscreen';
    await ask('ui/request-display-mode', { mode }).catch(() => {});
  });
