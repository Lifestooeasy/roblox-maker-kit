# Languages, and where players come from

**Good for:** deciding whether to translate, into what, and doing it without embarrassing mistakes.

## Is it worth it?

- In one of our small games, with ads open to the whole world, **more than half came from outside the US** (a small sample: a glimpse, not a rule).
- Roblox tried automatic translation on many games: new players stayed **about 1% longer**, Japanese and Korean speakers **4%** ([results, August 2025](https://devforum.roblox.com/t/automatic-translation-experiment-results-and-next-steps/3878129)).

So translation is no rescue for a weak first minute. But if your ads reach the world, half of the people you pay for read another language. Look at your own numbers first: Creator Hub → Analytics, by country and language. Begin with the two or three that are really there.

## What Roblox does by itself

[Localisation](https://create.roblox.com/docs/production/localization): Roblox translates texts, name and description for players who have it switched on, but **only where you have no translation of your own**. Your own rows always win. Objects with `AutoLocalize` off are left alone: use that for names of players and for signs that are part of the picture.

## Order of work

1. **All a newcomer meets in the first ten minutes**: the guide's lines, buttons, first pages, prices.
2. The labels everybody forgets: Free, Tap, Ready, Won, Open 3, 1 left, Level 5.
3. The rest, as far as it goes. Then name and description of the game's page.

To find what is missing, walk through all pages in the new language by script and list every text shown that has no row. Do not trust a list kept by hand: in one of our games about a hundred labels had stayed English in six languages.

## Rules for the rows

| Rule | Why |
|---|---|
| Whole sentences with places for values: `{Pet} needs level {n}` | glued pieces ("needs" + "level" + 5) cannot be put into another order |
| The guide says the word that stands **on the button** | "Tap [Gratis]!" beside a button that says FREE helps nobody. Check it by script, in every language |
| One English word with two meanings gets two rows | "On" (worn) and "On" (switched on); "Go" once became "to sail" |
| Short words, as children say them | long rows break buttons; plan for half as long again |
| Numbers in the way of the language | 12,500 / 12.500 / 12 500 |
| Prices and chances say exactly the same | "Odds" had become "Luck" above a price in one draft |
| Never translate what players type | names, town names |
| Cyrillic and others need a font that has them | a playful Latin font falls back to a thin one. Choose a bold one for that language and measure widths anew |

## A second reader

Let one write and **another** check, person or AI. The second reader of about 1,100 rows in three languages made **285 corrections**. Among them a Spanish word that is harmless in Spain and vulgar in Latin America, and a warning about lost progress that was missing. Tell the reader which country, which age, and where each text stands.

Then look at pictures: the first page, the shop and the longest card, on 667 x 375, in the longest language and in one with other letters.

Put all of it behind a switch you can turn off without a new release.
