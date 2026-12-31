# A tutorial that suggests and never forces

**Good for:** teaching a new player without losing the ones who do not do as they are told. Many will not: they walk off, press another button, or wait.

## What the sources say

- Long, fixed tutorials bore players and take their choice away. Hints that come **when a thing is first met**, and timed hints **only for whoever is stuck**, work better ([Roblox on onboarding](https://create.roblox.com/docs/production/game-design/onboarding-techniques)).
- A study with over 45,000 players of three web games ([Andersen and others, CHI 2012](https://grail.cs.washington.edu/projects/game-abtesting/chi2012/chi2012.pdf)): the authors found **no evidence** that locking everything but the right button helps, in any of the three. Tutorials as a whole helped only in the most complex game (up to 29% more play time); in the two simple ones players learned by trying.

## What happened to us

One of our games turned the screen grey and lit up the one right button. The grey also took the taps. We saw a live player struggle with a crate, and leave. There was no error in any log. The most likely reason, found later by replaying it: the grey.

We then let made-up players loose who press whatever they like:

| Measured in one of our games | |
|---|---|
| Taps lost by players who do not obey | 17 to 35 of 100 |
| Taps on "Open" lost at the first crate that was not part of the tutorial | 4 of 5, for 7 to 8 seconds |

All our earlier play tests did what the guide said. That is why none of them saw it.

## Eight rules

1. **Ask first if the screen can say it by itself**: a dot, a number, a price, a button that breathes. Then you need no step.
2. **The grey never takes a tap.** Whoever presses something else gets it at once, and the grey is gone for that step. In Roblox: no invisible button over the screen, and `Active = false` on what is only for looking.
3. **Grey only for the core, once each.** Two or three moments, such as the first egg, the first round, the second round.
4. **Everything else is a glow and one short line**, for about 12 seconds, at most twice a visit, with a pause of at least 45 seconds between two hints. (Our own values.)
5. **Any way counts.** The step is done when the thing has happened, however it happened. What a player did earlier is done already.
6. **A step somebody walks past goes away** after about 40 seconds, and may come back once.
7. **Be quiet on pages the player opened.** Never say "Back". Never pull anybody out of building or a menu.
8. **Never set a goal that cannot be reached yet**, and say the word that stands on the button: "Tap Open" needs a button that says Open, in every language.

If a figure does the talking: it stands beside the button and never on it, and it leaves when the lesson is over. A pointing hand on the screen felt like being pushed, so we took it out.

## Help that grows slowly

| After about | Help |
|---|---|
| at once | one line of at most eight words, a glow on the thing |
| 8 s | the figure hops, or the glow gets stronger |
| 15 s | the same thing in other words |
| 10 s, if it is a walk | a few marks on the ground near the player |
| 30 s | an offer: "Show me". The camera looks there and comes back |

Starting values, not a law. Roblox suggests testing the delay itself, for example 5 against 10 seconds.

## Test with players who do not obey

Write four of them, for a run without Studio if you can ([simulated players](simulated-players.md)):

- one presses any button but the lit one
- one only walks about
- one opens every page and goes back
- one does nothing for 30 seconds in between

Run each on the smallest phone size. It fails when a tap is eaten, when a button that looks alive does nothing for 2 seconds, or when for more than 4 seconds nothing works at all.

And in the live game: log one event "stuck" with page and button when somebody taps the same spot four times in six seconds and nothing happens. At most three a visit.

Lines for the guide to say: [tutorial-lines.md](../dialogue/tutorial-lines.md).
