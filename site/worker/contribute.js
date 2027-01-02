// /contribute: how to add a place or correct one. What a contribution needs is only in the repository's guides, which this links to.
import { searchPlaces } from './search.js';
import { versioned } from './files.js';
import { REPOSITORY as GIT, SITE, about, block, escaped, layout, link } from './layout.js';

const guide = (path) => `${GIT}/blob/main/${path}`;
export const GUIDE = guide('AGENTS.md'); // the one address that people give to their agents
const MAKING = `${GIT}/issues?q=is%3Aissue+state%3Aopen+label%3Amaking`; // the only list of what is being made
const OFFERED = 10; // places to choose from, when several fit

// What to paste into an agent. Every agent gets the same.
export const prompt = (place) => {
  const page = place && `${SITE}/place/${place.id}`;
  const within = place?.model_in ? `, drawn as ${place.model_in.thing} in ${place.model_in.place}` : '';
  const task = !place
    ? 'Help me to make my first contribution to OpenHeritage.'
    : place.modelled
      ? `Help me to improve the 3D model of ${place.name} (${page}${within}) in OpenHeritage.`
      : `Help me to make a 3D model of ${place.name} (${page}) for OpenHeritage.`;
  return `${task} Follow the guide at ${GUIDE}`;
};

// `?place=` is an id, from a link on that place's page, or whatever somebody typed in the box.
export function contribute(all, bar, url) {
  const asked = (url.searchParams.get('place') || '').trim().slice(0, 200);
  const found = !asked ? [] : all.byId.has(asked) ? [all.byId.get(asked)] : searchPlaces(all, asked);
  const exact = found.filter((p) => p.name.toLowerCase() === asked.toLowerCase());
  const place = found.length === 1 ? found[0] : exact.length === 1 ? exact[0] : null;
  const choice = (p) =>
    `<li><a href="/contribute?place=${p.id}">${escaped(p.name)}</a> <span class="muted">${escaped(p.council || p.country)}</span></li>`;
  let said = '';
  if (place)
    said = `<p>${link(`/place/${place.id}`, place.name)} ${place.modelled ? 'has a 3D model already, so your agent will help you to improve it.' : 'has no 3D model yet.'} <a href="/contribute">Choose another</a></p>`;
  else if (found.length)
    said = `<p>${found.length > OFFERED ? `${found.length.toLocaleString('en-GB')} places match. These are the first ${OFFERED}` : 'Which one'}:</p>
<ul class="offered">${found.slice(0, OFFERED).map(choice).join('')}</ul>`;
  else if (asked) said = '<p>No places match. Try fewer words, or part of a name.</p>';

  // The form on GitHub, with the place filled in if one was chosen
  const form = `${GIT}/issues/new?${new URLSearchParams({
    template: 'making.yml',
    ...(place && { title: `Making ${place.name}`, place: `${SITE}/place/${place.id}` }),
  })}`;

  const title = 'Contribute';
  const description = 'Help put the UK\'s heritage places on the map in 3D. You choose a place, and your AI agent does the drawing. All the data is openly licensed.';
  const main = `<h1>${title}</h1>
<p class="lede">Help put the UK's heritage places on the map in 3D. You choose a place and say what looks wrong, and your AI agent does the drawing. All the data you create is ${link(guide('data/LICENSE.md'), 'openly licensed')}, so anyone can use and build on it.</p>
<div class="reference contribute">
<h2 id="agent">Make something with your agent</h2>
<ol class="steps">
<li>
<h3>Choose a place</h3>
<p>Pick one that you know, and a small one if it's your first. No idea? Skip this, and your agent will suggest something, or see <a href="#issues">what needs doing</a>.</p>
<form action="/contribute" class="search" role="search" aria-label="Choose a place">
  <input type="search" name="place" value="${escaped(place?.name || asked)}" placeholder="Which place?" aria-label="Which place?" autocomplete="off" />
  <button type="submit">Choose</button>
</form>
${said}
</li>
<li>
<h3>Give this to your agent</h3>
${place || !asked ? block(prompt(place), 'wrap') : '<p>Choose a place first, or <a href="/contribute">let your agent suggest something</a>.</p>'}
<p>Our guide tells it what to do from there. It will ask you when it needs a decision.</p>
</li>
<li>
<h3>Say what looks wrong</h3>
<p>Your agent will show you its model beside photographs. Tell it what you see, in your own words, such as “the roof is too steep” or “there's a railing round it”. Go on until you're happy with it.</p>
</li>
<li>
<h3>Send the pull request</h3>
<p>Your agent opens it from your GitHub account, with pictures and sources. We review it and may ask for changes. Once it's merged, it's on the map in about 15 minutes, and you're on the <a href="/contributors">list of contributors</a>.</p>
</li>
</ol>

<h3>What you need</h3>
<ul>
<li><b>An AI agent that can run programs</b>, such as ${link('https://claude.com/product/claude-code', 'Claude Code')} or ${link('https://openai.com/codex/', 'Codex')}. A chat alone can't do this.</li>
<li><b>A GitHub account.</b></li>
<li><b>Some time.</b> A very small place took an agent an hour and a half, mostly waiting. A castle takes far longer.</li>
</ul>

<h3>Worth asking your agent</h3>
<ul>
<li>“What did you guess, and what is still wrong?”</li>
<li>“Which photograph shows that?”</li>
<li>“Get a fresh agent to compare it with the photographs.”</li>
<li>“Read the review on my pull request and put it right.”</li>
</ul>

<h2 id="issues">Help with what needs doing</h2>
<p>Our ${link(`${GIT}/issues?q=is%3Aissue+state%3Aopen`, 'open issues on GitHub')} list what still looks wrong or is missing, place by place.</p>
<ul>
<li><b>Fix one thing.</b> Pick a line from an issue, and give your agent the prompt above with a link to the issue. One line makes a good first pull request.</li>
<li><b>Ask an assistant.</b> With <a href="/data#mcp">our MCP server</a>, it can find places near you that nobody has drawn.</li>
<li><b>Tell us what you know.</b> If you've been to the place, comment on its issue with what you saw.</li>
<li><b>Add a photograph.</b> Many faults are guesses that one good photograph would settle. Put it on ${link('https://commons.wikimedia.org/wiki/Special:UploadWizard', 'Wikimedia Commons')} and link to it from the issue.</li>
</ul>

<h2 id="making">Say what you're making</h2>
<p>See ${link(MAKING, 'what others are making now')} first. Then ${link(form, 'say on GitHub which place is yours')}, so that nobody else starts the same one. Your agent can do both for you. It keeps the place for you until two weeks after your last news.</p>

<h2 id="correct">Tell us about a mistake</h2>
<p>Fill in ${link(`${GIT}/issues/new?template=fix.yml`, 'a short form on GitHub')}, and say how you know. You can also ${link(guide('CONTRIBUTING.md#change-some-words-or-facts'), 'change the words or facts yourself')}.</p>

<h2 id="without">Help without an agent</h2>
<ul>
<li><b>Take photographs</b> and put them on ${link('https://commons.wikimedia.org/wiki/Special:UploadWizard', 'Wikimedia Commons')}. Models are drawn from them, and the plain back of a building is what we lack most.</li>
<li><b>Correct the map</b> on ${link('https://www.openstreetmap.org', 'OpenStreetMap')}, where our outlines, paths and trees come from. You can leave a note there without an account.</li>
</ul>
</div>
<script type="module" src="${versioned('/js/data.js')}"></script>
<script type="module" src="${versioned('/js/suggest.js')}"></script>`;
  return layout({ title: `${title} - OpenHeritage`, description, head: about('/contribute', title, description), bar, main });
}
