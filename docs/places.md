# Which places are in the list

[data/places.geojson](../data/places.geojson) holds every place on OpenHeritage. This page says what can go in it. How to add one is in [AGENTS.md](../AGENTS.md#start-a-place).

## Decided

1. **Every place looked after by ten heritage bodies.** They are Cadw, the Churches Conservation Trust, English Heritage, the Friends of Friendless Churches, Historic Environment Scotland, Historic Royal Palaces, the Landmark Trust, the National Trust, the National Trust for Scotland, and Northern Ireland's Department for Communities.
2. **Other places that are nationally known and regularly open to visitors**, whoever runs them: a council, a charity, a church, a university or a company.
3. **Never anybody's private home**, even one that opens to visitors, such as Chatsworth.
4. **Royal homes are the exception.** They can go in if they open to visitors, even though members of the Royal Family live or stay there.
5. **Lighthouses can go in even if nobody can visit them**, such as the Eddystone, but never one that is somebody's home.

The last four rules are for places that none of the ten bodies looks after.

## Proposed

These fill the gaps in the rules above. They were used to choose the first places from outside the ten bodies, and can still change.

- **Nationally known** means that people from other parts of the country would have heard of it or would travel to see it. A Wikipedia article in several languages is a good sign, not a test.
- **Open to visitors** means that anyone can go in at advertised times, on a tour, or by walking up to it. A place that shuts for the winter is fine. One that is closed for years, or with no date to reopen, waits until it opens.
- **A private home** is one where an owner or their family lives, or keeps rooms to stay in. A place where people live as part of what it is for, such as a monastery, an almshouse, a school or a college, isn't one.
- **When it isn't clear whether somebody lives there, leave it out**, unless it is a royal home.
- **Ships and open-air museums can go in**, if they are kept as heritage and stay in one place.
- **Part of a place can go in on its own**, if visitors know it by its own name.
- **The Isle of Man and the Channel Islands** aren't part of the UK, but their places can go in by the same rules. There, nationally known means known across the island and to its visitors. They have no `council`.

### How the borderline ones were judged

| Place | In? | Why |
| --- | --- | --- |
| St George's Chapel, Windsor | Yes | A church that visitors know by its own name, though it is inside Windsor Castle |
| Blair Castle | Yes | A charitable trust runs it, and the Duke of Atholl lives abroad |
| Durham Castle, Stowe House, Herstmonceux Castle | Yes | A university, a school and a college, open to visitors |
| The Charterhouse, the Royal Hospital Chelsea, the Lord Leycester | Yes | Almshouses, open to visitors |
| Eilean Donan | No | The family who own it still stay there |
| Mount Stuart | No | Still the seat of the Marquess of Bute |
| Windsor Castle, Buckingham Palace, Holyrood Palace, Balmoral, Sandringham, the Castle of Mey | Yes | Royal homes that open to visitors for all or part of the year |
| Downing Street | Yes | Government offices as well as the home of the Prime Minister. Visitors see it through its gates |
| Lighthouses that nobody can visit, such as the Eddystone, Bell Rock and Beachy Head | Yes | Lighthouses don't have to be open to visitors |
| A lighthouse with a home near it, such as Girdle Ness | Yes | The tower itself is nobody's home, and its page is only about the tower |
| A lighthouse that is a home, or is joined to one, such as Point Lynas, Lowestoft and Rua Reidh | No | It is, or may be, somebody's private home |
| Langness Lighthouse, Sark Lighthouse | No | One has private homes, and the other is joined to the keepers' house |
| La Seigneurie, Sark | No | The home of the Seigneur, though its gardens open |
| Small modern lights on posts and frames, and lightships | No | The list is for lighthouse buildings |
| Leeds Town Hall, Auchindrain, Newport Transporter Bridge | Not yet | Closed to visitors when checked in December 2026 |

## Writing its description

The `description` is one sentence about the place, shown on its page and in lists. **Keep it to facts.** Friendly and interesting is good, and opinion isn't.

- **Leave out praise**, such as superb, fine, grand, beautiful, dramatic, impressive or "one of the finest". People can judge that for themselves from the photographs.
- **Say what is interesting instead**: who built it and why, how old or how big it is, what happened there, or what is odd about it.
- **Look up anything you add**, as for any other fact. If you can't find it, leave it out.
- **A superlative is fine if it can be checked**, such as the tallest, the oldest or the only one.

| Instead of | Write |
| --- | --- |
| Superb castle with eight great towers, built for Edward I between 1283 and 1287. | Castle with eight huge towers, built for Edward I in just four years, between 1283 and 1287. |
| Spectacular 60-metre waterfall in the hills near Moffat. | Waterfall that drops 60 metres in the hills near Moffat. |

## Before adding one

Check each of these on the website of whoever runs the place, not from memory:

- who runs it now, for `organisations`. If they aren't in `data/organisations.json`, add them with a `description`: one or two short sentences on what they are and do, in your own words. Add `founded`, the year that they began, if a source that can be checked says so
- that visitors can go, and that it hasn't closed, unless it is a lighthouse
- that nobody has it as their home
