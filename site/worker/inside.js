// The words of a 3D place that are in its page before the map starts: what is there, with a link to each. They are for search
// engines, agents and anyone whose map doesn't load. site/public/js/main.js then draws the same list again, with pictures.
import { addresses, chosen, hasContents, howFar, inShort, onMapOf, parts, size } from '../public/js/guide.js';
import { REPOSITORY, escaped, jsonLink, link } from './layout.js';

const row = (to, name, words) =>
  `<li><a class="row" href="${escaped(to)}"><span class="no"></span><span><b>${escaped(name)}</b><small>${escaped(words)}</small></span></a></li>`;
const tile = (home, p) =>
  `<a href="${home}?list=${p.id}"><span class="no"></span><span><b>${p.name}</b> <small>${size(p)}</small></span></a>`;

// `asked` is the part whose list the address asks for. The others are in the page too, but hidden. `to` gives the address of a thing.
export function inside(home, name, page, routes, asked, to) {
  const all = parts(page, addresses(routes, page.walks)),
    now = chosen(all, asked),
    contents = hasContents(all);
  const words = (p) => {
    if (p.things) return `<ul>${p.things.map((t) => row(to(t.id), t.name, inShort(t))).join('')}</ul>`;
    if (p.walks) return `<ul>${p.walks.map((w) => row(`${home}/${w.address}`, w.name, howFar(w))).join('')}</ul>`;
    return `<p>${link(`${home}/sources`, 'Who took them, and their licences')}</p>`;
  };
  const heading = (p) => (p === now ? `<h1>${escaped(p.title)}</h1>` : `<h2>${escaped(p.title)}</h2>`);
  return (
    (now ? `<a class="back" href="${home}">Back to ${escaped(name)}</a>` : '') +
    (contents && !now ? `<nav class="tiles" aria-label="What is here">${all.map((p) => tile(home, p)).join('')}</nav>` : '') +
    all
      .map(
        (p) =>
          `<section${contents && p !== now ? ' hidden' : ''}>${heading(p)}${p.under ? `<p class="under">${p.under}</p>` : ''}${words(p)}</section>`,
      )
      .join('')
  );
}
// What is under the lists, about the model itself.
export const aboutModel = (home, history) =>
  `<h2>About this model</h2><ul class="plist"><li>${link(`${home}/sources`, 'Sources, credits and licence')}</li>` +
  `${history ? `<li>${link(`${home}/history`, 'How this model has changed')}</li>` : ''}` +
  `<li>${link(`${REPOSITORY}/tree/main/data/models/places/${home.split('/').pop()}`, 'The files of this model, on GitHub')}</li></ul>` +
  jsonLink(`${home}.json`);

// One thing or walk in the place.
export const alone = (home, place, { name, description }) =>
  `<a class="back" href="${home}">Back to ${escaped(place)}</a><div class="in"><h1>${escaped(name)}</h1><p>${escaped(description)}</p></div>`;

// The same for something that is a place in the list itself. `facts` are what the list says about it, from pages.js.
export const itself = (home, place, { description }, { name, names, facts }) => {
  const [before, its, after] = onMapOf(place);
  return `<a class="back" href="${home}">Back to ${escaped(place)}</a><div class="in"><h1>${escaped(name)}</h1>` +
    `${names && `<p class="names">${names}</p>`}<p class="part-of">${before}${link(home, its)}${after}</p><p>${escaped(description)}</p>${facts}</div>`;
};
