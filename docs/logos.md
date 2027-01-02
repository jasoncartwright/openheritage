# The organisations' logos

[site/public/img/logos/](../site/public/img/logos) has a small square icon for 252 of the 259 organisations in [data/organisations.json](../data/organisations.json). The site puts one beside an organisation's name in lists and on its own page, and beside a link to its website, to show whose site it is.

**They aren't open.** Each is the symbol from the organisation's own logo, and belongs to the organisation. The MIT licence and the Open Database License don't cover them.

The first ten were taken from the organisations' own websites on 28 December 2026: [Cadw](https://cadw.gov.wales/), [Churches Conservation Trust](https://www.visitchurches.org.uk/), [Department for Communities](https://www.communities-ni.gov.uk/), [English Heritage](https://www.english-heritage.org.uk/), [Friends of Friendless Churches](https://friendsoffriendlesschurches.org.uk/), [Historic Environment Scotland](https://www.historicenvironment.scot/), [Historic Royal Palaces](https://www.hrp.org.uk/), [Landmark Trust](https://www.landmarktrust.org.uk/), [National Trust](https://www.nationaltrust.org.uk/) and [National Trust for Scotland](https://www.nts.org.uk/). The words beside the symbol were left out and the space around it made square. The symbols weren't redrawn. The Landmark Trust's logo is a square with its name in, so that is all there, with the letters cut out of it.

The other 177 were added on 30 December 2026. Each is the symbol from the organisation's logo, or the icon that its website gives to browsers. 47 of them came through Google's favicon service, because the website didn't answer us or had nothing larger.

- 44 are the organisation's own vector drawing, cut down to the symbol. Where the website only had it in white or black, it has the colour of the website's icon.
- 133 are traced by a program from a picture, because there was no vector drawing that we could use. A coat of arms has fewer colours and less detail than the real one. They are made to be seen at 20 to 28 pixels, so don't use them larger.

Seven more came with the lighthouses on 30 December 2026: Natural Resources Wales, Northern Lighthouse Board, Plymouth City Council, RSPB, Somerset Council, The Old Lighthouse at Dungeness and Yorkshire Wildlife Trust. All are traced from the website's icon, all but the Northern Lighthouse Board's through Google's favicon service.

Another 16 were added later that day. 13 are traced, from the organisation's own website or, for Glasgow City Council, Mull of Galloway Trust, North Tyneside Council and Sunderland City Council, through Google's favicon service. Those of Kensington and Chelsea Council, Somerset House Trust and Spitalfields Historic Buildings Trust are their own vector drawings. Gainsborough's House Society, Somerset House Trust and Spitalfields Historic Buildings Trust have no symbol, so theirs are the words of the logo. Glasgow's and Sunderland's were traced from pictures only 32 pixels wide, so they are rough.

Another 14 came with the Isle of Man and the Channel Islands, also on 30 December 2026. Those of Jersey Heritage, National Trust for Jersey, National Trust of Guernsey and Paris Musées are their own vector drawings, cut down to the symbol for the two trusts and to the square of words for Paris Musées. The other 10 are traced, from the organisation's own website or, for Chief Pleas of Sark, Isle of Man Government and Ports of Jersey, through Google's favicon service. Guernsey Museums only had its symbol in white, so it has the green of its website.

Four more were added on 31 December 2026, all traced. King's Lynn and West Norfolk's is the coat of arms from the logo on its website, in the blue of the website's icon. North Ronaldsay Trust's is the icon of its older website, [northronaldsaytrust.com](https://northronaldsaytrust.com/), which is white on black, so it was turned round. Wybunbury Tower Preservation Trust's is the drawing of the tower from its logo, without the words. Bridgnorth Town Council's came through Google's favicon service, where the top of the shield is cut off.

Avoncroft Museum's and Whittington Castle Preservation Trust's were added later that day, from logos saved by hand because their websites didn't answer us. Avoncroft's is its own vector drawing, cut down to the building beside the name. It was only in white, so it has a near-black that we chose. Whittington's is traced from the gatehouse above the name, in the gold of the logo.

Six more came with the parliament buildings on 1 January 2027. Tynwald's is its own vector drawing, cut down to the crest. Those of Scottish Courts and Tribunals Service, Scottish Parliament, Senedd Cymru, States Assembly and States of Guernsey are traced from the websites' icons, through Google's favicon service. The Scottish Parliament's and the Senedd's were white on a coloured square, so they have that colour instead.

Fifteen more came with the piers, bridges and gardens on 2 January 2027. Those of London St. Pancras Highspeed and the Royal Horticultural Society are their own vector drawings, the first without the blue square behind it, so it has that blue instead. The other 13 are traced: Bradford Council's from the coat of arms on its website, Brighton Palace Pier's, Lost Gardens of Heligan's and Trebah Garden Trust's from their websites' icons, and the rest through Google's favicon service. The ones that were white on a coloured square have that colour instead. Llandudno Pier's is the drawing of the pier, without the words, and the Humber Bridge Board's was traced from a picture only 32 pixels wide, so it is rough.

Westminster City Council's was added later that day, traced from the coat of arms beside the name, in a picture of the logo that was saved by hand.

These 7 have no icon. We found no logo that we could get for Happisburgh Lighthouse Trust, Italian Chapel Preservation Committee and The Withernsea Lighthouse CIO, and haven't made one yet for Cabinet Office, Environment Agency, Household Cavalry Museum Trust and Ministry of Defence.

To add one, save it as `<id>.svg`, with the organisation's `id` from `data/organisations.json` and a square `viewBox`. Leave the space round it transparent. Add its `id` to [site/worker/logos.js](../site/worker/logos.js) too, in alphabetical order. A link without an icon is shown without one.

## Agents and models

[site/public/img/agents/](../site/public/img/agents) has the icons on `openheritage.uk/contributors` and `openheritage.uk/contributors/agents`. They come from [Lobe Icons](https://github.com/lobehub/lobe-icons) 1.107.0, whose drawings are under the MIT licence, copyright LobeHub. The logos themselves belong to their makers. We drew `by-hand.svg` and `other.svg`, which is for any that has no icon here.

To add one, save it there with a square `viewBox`, and add the start of the name that people write to `ICONS` in [site/worker/contributors.js](../site/worker/contributors.js).
