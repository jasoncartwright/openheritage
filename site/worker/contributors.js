// /contributors: who has added places or changed the site, most places first, and /contributors/agents: the AI agents and models that they
// used. pipeline/contributors.py makes the data of both.
import { about, breadcrumb, escaped, jsonLink, layout, link } from './layout.js';

const PATH = '/contributors';
const AGENTS = `${PATH}/agents`;
const NAMED = 4; // the most places to name for each person or model. Their number is beside it
const count = (n) => n.toLocaleString('en-GB');
const changes = (n) => `${count(n)} ${n === 1 ? 'change' : 'changes'}`;
const sum = (list, key) => list.reduce((total, each) => total + (each[key] || 0), 0);

export const tokens = (n) =>
  n < 1e6 ? count(n) : `${(n / 1e6).toLocaleString('en-GB', { maximumFractionDigits: 1 })} million`;

// The files in site/public/img/agents/, by the start of what people call an agent or a model. The first that fits is taken.
const ICONS = [
  [/^claude code/i, 'claude-code'],
  [/^(claude|opus|sonnet|haiku|fable)\b/i, 'claude'],
  [/^(openai )?codex/i, 'codex'],
  [/^(openai|gpt|chatgpt|o\d)/i, 'openai'],
  [/^gemini cli/i, 'gemini-cli'],
  [/^(google )?gemini/i, 'gemini'],
  [/^cursor/i, 'cursor'],
  [/^(github )?copilot/i, 'github-copilot'],
];
const image = (name, size) => `<img class="mark" src="/img/agents/${name}.svg" alt="" width="${size}" height="${size}" loading="lazy" />`;
const icon = (name, size) => image(ICONS.find(([start]) => start.test(name))?.[1] || 'other', size);
const nameOf = ({ model, version }) => [model, version].filter(Boolean).join(' ');
const HAND = 'By hand';

function named(places) {
  if (!places.length) return '';
  const names = places.slice(0, NAMED).map((p) => `<a href="/place/${p.id}" data-no-prefetch>${escaped(p.name)}</a>`);
  const more = places.length - names.length;
  return `<p class="muted">${names.join(', ')}${more ? ` and ${count(more)} more` : ''}</p>`;
}

// What somebody has used in the most changes: a model, or their own hands. Nothing if none of their changes say.
function mostUsed({ models: [model] = [], by_hand: byHand = 0 }) {
  if (byHand && byHand >= (model?.changes || 0)) return { icon: image('by-hand', 20), name: HAND, changes: byHand };
  return model && { icon: icon(model.model, 20), name: nameOf(model), changes: model.changes };
}

// A phone has no room for the columns with the model and the tokens, so both are under the name there.
function row(person) {
  const { rank, name, url, picture, places_added: places, changes: made, tokens: used, changes_with_tokens: counted } = person;
  const most = mostUsed(person);
  const model = most && `<span class="model">${most.icon}<span>${escaped(most.name)}</span></span>`;
  const unknown = '<span class="muted">Not known</span>';
  return `<tr>
<td class="num">${rank}</td>
<td><div class="who">${picture ? `<img src="${escaped(picture)}" alt="" width="48" height="48" loading="lazy" />` : '<span></span>'}<div><b>${link(url, name)}</b>${model ? `<p class="used">${model}${used ? ` <span class="muted">${tokens(used)} tokens</span>` : ''}</p>` : ''}${named(places)}</div></div></td>
<td class="wide">${model ? `${model}<p class="muted">in ${changes(most.changes)}</p>` : unknown}</td>
<td class="num">${count(places.length)}</td>
<td class="num">${count(made)}</td>
<td class="num wide">${used ? `${tokens(used)}${counted < made ? `<p class="muted">in ${changes(counted)}</p>` : ''}` : unknown}</td>
</tr>`;
}

// Who sent the 3D model of a place, for its panel on the map. Nothing if the list doesn't say.
export function maker(people, slug) {
  const who = people?.contributors.find(({ places_added: places }) => places.some(({ id }) => id === slug));
  if (!who) return '';
  const face = who.picture ? `<img src="${escaped(who.picture)}" alt="" width="24" height="24" />` : '';
  return `${face}3D model by ${link(who.url, who.name)}`;
}

const agentName = ({ agent, by_hand: byHand }) => (byHand ? HAND : agent || 'Agent not named');
const agentIcon = (agent, size) => (agent.by_hand ? image('by-hand', size) : icon(agent.agent || '', size));

const agentsBox = (agents) => `<div class="stats-panel invite">
<h2>Agents</h2>
<ul class="agents">
${agents.map((a) => `<li>${agentIcon(a, 20)}<span>${escaped(agentName(a))}</span><span class="muted">${count(a.changes)}</span></li>`).join('\n')}
</ul>
<p>${link(AGENTS, 'Agents and models used')}</p>
</div>`;

export function contributors({ contributors: people, agents = [] }, bar) {
  const title = 'Contributors';
  const description = 'The people who have added places to OpenHeritage or changed the site, with how much each has done.';
  const main = `<div class="index-layout">
<div>
<h1>${title}</h1>
<p class="lede">The people who have added places to OpenHeritage or changed the site.</p>
<table class="contributors people">
<thead><tr><th class="num" scope="col"><abbr title="Rank">#</abbr></th><th scope="col">Name on GitHub</th><th class="wide" scope="col">Most used model</th><th class="num" scope="col">Places added</th><th class="num" scope="col">Changes</th><th class="num wide" scope="col">Tokens</th></tr></thead>
<tbody>
${people.map(row).join('\n')}
</tbody>
</table>
${jsonLink(`${PATH}.json`)}
</div>
<aside class="stats-column">
<div class="stats-panel invite">
<h2>Add your name</h2>
<p>Most places have no 3D model yet. You can make one with an AI agent, or correct what is here.</p>
<p>${link('/contribute', 'How to contribute')}</p>
</div>
${agents.length ? agentsBox(agents) : ''}
</aside>
</div>`;
  const head = about(PATH, title, description, `${PATH}.json`);
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}

const modelRow = ({ places_added: places, changes: made, ...model }) => `<tr>
<td><div class="who">${icon(model.model, 28)}<div><b>${escaped(nameOf(model))}</b>${named(places)}</div></div></td>
<td class="num">${count(places.length)}</td>
<td class="num">${count(made)}</td>
</tr>`;

function section(agent) {
  const { people, changes: made, tokens: used, changes_with_tokens: counted, changes_with_models: withModels = 0, changes_with_several_models: several, models = [] } = agent;
  const facts = [
    changes(made),
    `${count(people)} ${people === 1 ? 'person' : 'people'}`,
    used && `${tokens(used)} tokens${counted < made ? ` in ${changes(counted)}` : ''}`,
  ];
  const table = `<table class="contributors models">
<thead><tr><th scope="col">Model</th><th class="num" scope="col">Places added</th><th class="num" scope="col">Changes</th></tr></thead>
<tbody>
${models.map(modelRow).join('\n')}
</tbody>
</table>`;
  const unsaid = made - withModels;
  const notes = [
    unsaid > 0 && `${changes(unsaid)} ${unsaid === 1 ? "doesn't" : "don't"} say which model.`,
    several && `${changes(several)} had more than one model, and ${several === 1 ? 'counts' : 'count'} for each.`,
  ].filter(Boolean);
  return `<section class="agent">
<div class="agent-name">${agentIcon(agent, 40)}<div><h2>${escaped(agentName(agent))}</h2><p class="muted">${facts.filter(Boolean).join(' · ')}</p></div></div>
${models.length ? table : ''}
${models.length && notes.length ? `<p class="muted">${notes.join(' ')}</p>` : ''}
</section>`;
}

export function agents({ contributors: people, agents: used }, bar) {
  const title = 'Agents';
  const description = 'The AI agents and models that people have used to add places to OpenHeritage or change them.';
  // From the people, as a change that two agents made is in the figures of both
  const counted = sum(people, 'changes_with_tokens');
  const withModels = sum(people, 'changes_with_models');
  const all = sum(people, 'changes');
  const figures = [
    withModels && ['Changes that say which model', `${count(withModels)} of ${count(all)}`],
    counted && [counted < all ? `Tokens, in ${changes(counted)}` : 'Tokens', tokens(sum(people, 'tokens'))],
  ].filter(Boolean);
  const main = `${breadcrumb([[PATH, 'Contributors']])}
<div class="index-layout">
<div>
<h1>${title}</h1>
<p class="lede">${description}</p>
${used.map(section).join('\n')}
${jsonLink(`${PATH}.json`)}
</div>
<aside class="stats-column">
<div class="stats-panel">
<h2 class="visually-hidden">In numbers</h2>
<dl>
${figures.map(([name, figure]) => `<dt>${name}</dt><dd>${figure}</dd>`).join('\n')}
</dl>
</div>
<div class="stats-panel invite">
<h2>Used another one?</h2>
<p>Any agent can add a place. Say which under “Built using” in your pull request, and it goes here.</p>
<p>${link('/contribute', 'How to contribute')}</p>
</div>
</aside>
</div>`;
  const head = about(AGENTS, title, description, `${PATH}.json`);
  return layout({ title: `${title} - OpenHeritage`, description, head, bar, main });
}
