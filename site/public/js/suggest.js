// Suggests places under a search box as somebody types their names: on the front page, on the map, and on the page about contributing. Without
// this, the button lists what matches.
//
// `choose` is called with the place that was chosen, as { id, name, where, has_model }.
export function suggestIn(box, choose) {
  const list = document.createElement('ul');
  list.id = 'suggestions';
  list.setAttribute('role', 'listbox');
  list.setAttribute('aria-label', 'Places');
  list.hidden = true;
  box.after(list);
  for (const [name, value] of Object.entries({
    role: 'combobox',
    'aria-autocomplete': 'list',
    'aria-controls': list.id,
    'aria-expanded': 'false',
  }))
    box.setAttribute(name, value);

  let places = [],
    at = -1, // which suggestion the arrow keys are on
    timer,
    asking;

  function show(some) {
    places = some;
    at = -1;
    box.removeAttribute('aria-activedescendant');
    list.replaceChildren(
      ...places.map((place, i) => {
        const line = document.createElement('li');
        line.id = `suggestion-${i}`;
        line.setAttribute('role', 'option');
        line.setAttribute('aria-selected', 'false');
        const where = document.createElement('span');
        where.textContent = [place.where, place.has_model && 'has a 3D model'].filter(Boolean).join(', ');
        line.append(place.name, ' ', where);
        return line;
      }),
    );
    list.hidden = !places.length;
    box.setAttribute('aria-expanded', String(!list.hidden));
  }

  function move(to) {
    list.children[at]?.setAttribute('aria-selected', 'false');
    at = (to + list.children.length) % list.children.length;
    const line = list.children[at];
    line.setAttribute('aria-selected', 'true');
    line.scrollIntoView({ block: 'nearest' });
    box.setAttribute('aria-activedescendant', line.id);
  }

  function stop() {
    clearTimeout(timer);
    asking?.abort();
    show([]);
  }
  function take(i) {
    const place = places[i];
    stop();
    choose(place);
  }

  async function suggest() {
    const typed = box.value.trim();
    if (typed.length < 2) return show([]);
    asking = new AbortController();
    try {
      const answer = await fetch(`/suggestions.json?${new URLSearchParams({ q: typed.toLowerCase() })}`, { signal: asking.signal });
      if (answer.ok) show(await answer.json());
    } catch {
      // Something else has been typed since, or there is no connection. The button still works.
    }
  }

  box.addEventListener('input', () => {
    clearTimeout(timer);
    asking?.abort(); // so that a slow answer never replaces a newer one
    timer = setTimeout(suggest, 120);
  });
  box.addEventListener('keydown', (e) => {
    if (list.hidden || e.isComposing) return;
    if (e.key === 'ArrowDown') move(at + 1);
    else if (e.key === 'ArrowUp') move(at < 0 ? -1 : at - 1);
    else if (e.key === 'Enter' && at >= 0) take(at);
    else if (e.key === 'Escape') {
      stop();
      e.stopPropagation(); // on the map it would close something else too
    } else return;
    e.preventDefault();
  });
  box.addEventListener('blur', stop);
  box.form?.addEventListener('submit', stop);
  list.addEventListener('pointerdown', (e) => e.preventDefault()); // or the box would lose its place, and the list would go before the click
  list.addEventListener('click', (e) => {
    const line = e.target.closest('li');
    if (line) take([...list.children].indexOf(line));
  });
}

// The map starts its own, in places.js.
const contributing = document.querySelector('.contribute input[name="place"]'),
  front = document.querySelector('.index-layout input[name="q"]');
if (contributing) suggestIn(contributing, ({ id }) => location.assign(`/contribute?place=${id}`));
else if (front) suggestIn(front, ({ id }) => location.assign(`/place/${id}`));
