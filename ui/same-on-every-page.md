# The same on every page

**Good for:** a game whose pages are all fine and which still feels unfinished.

We measured the screens of three of our games and looked at some of the best mobile games. In one sentence: each page was well made by itself, but no two followed the same rules, and everything shouted at once.

| What was wrong | What we saw | Rule |
|---|---|---|
| Everything is loud | nine tiles in seven colours, with three red dots, three "New" and a number at the same time | one large button, always in the same place; the rest calm; at most **one** mark: the best next step |
| Each page closes differently | four or five ways out in one game | "Back" on full pages, X on windows, always in the same corner |
| Money looks different | three pictures for one coin, and one of them was also on a button | one picture, one meaning, everywhere |
| "No" is silent | tapping something too dear did nothing | a small shake, "40 more", and the way to get it |
| Things vanish | windows sprang in and were gone in one frame | the same short move both ways: about 0.22 s in, 0.14 s out |
| Too many letters, all heavy | 20 to 24 text sizes, down to 7 points; nearly all in the heaviest weight | five sizes, none under 13; heavy only for what counts |
| Winning does not travel | the number of coins just changes | coins fly to the counter, the counter counts up |

## Why nobody noticed

Every check asked "does it overlap, is it large enough to tap?" None asked "**is it the same as on the other pages?**"

So let a script walk over all pages and count: text sizes, font weights, colours of main buttons, ways to close, pictures for money, marks shown at once. Print one line per page. The page that differs is the fault, or the one that is right.

## Keep it that way

- Build pages from shared parts ([components.md](components.md), [ui-kit](../code/ui-kit/README.md)), never by copying a page.
- One table with sizes, colours and times. A number typed into a page is a fault.
- Change the rule in one place, or not at all.
