# read-funnel: where do new players stop?

Your funnel as plain text: how many reach each step, before which step most are lost, who is still there after some minutes, where people tap and nothing happens. An agent can read it too. It only reads, and needs no packages.

```
python3 read_funnel.py --selftest                                  # made-up numbers: see what you get
python3 read_funnel.py game.json --universe YOUR_UNIVERSE_ID       # asks Roblox, the last 24 hours
python3 read_funnel.py game.json numbers.json                      # numbers from a file
python3 -m unittest tests.test_read_funnel
```

```
  in order                                      lost here       at all
  first round begun             90 of 100 (180) -20, 10 %        90 of 100 (180)
  first reward opened           45 of 100 (90)  -90, 50 %        46 of 100 (92)
  first house stands            40 of 100 (80)  -10, 11 %        65 of 100 (130)
  MOST ARE LOST BEFORE: first reward opened (90 players)
```

## Files
- `read_funnel.py`: everything. Start here.
- `game.example.json`: your funnel's name, its steps in order with words for them, and your events. Copy and change it.
- `numbers.example.json`: what a file with numbers looks like (`--save numbers.json` writes one).

## How
1. **Send the steps** from the server: [code/funnel](../../code/funnel/README.md). That gives "in order" and "at all" (the event `Did`).
2. **Send more, if you want more.** Each is a [custom event](https://create.roblox.com/docs/production/analytics/custom-events) with fields; leave out of `game.json` what you do not send.

   | Event | Fields | When |
   |---|---|---|
   | `Still` | minute, page | after 1, 3, 5, 10, 20 minutes of a first visit |
   | `Until` | step, minutes as `"3-5"` | when a step is done the first time |
   | `Left` | page | at the end of a visit |
   | `Stuck` | page, button | several taps on one button and nothing changed ([how to notice](../../code/asking/README.md)); at most 3 a visit |
3. **A key:** in the Creator Hub make an Open Cloud key for this one experience with `universe.analytics:read` and nothing else. Put it into the variable `ROBLOX_API_KEY`, never into a file of your project. [Roblox's page](https://create.roblox.com/docs/cloud/guides/analytics)

## Reading it
- **A big gap between "in order" and "at all"** (above: 40 and 65): players do the step, but not at that point. The order is wrong, not the step.
- **Fix one step**, the one that loses most. Then give the funnel a new name, or old and new players are mixed.
- Under 100 new players a difference is mostly chance (a rule of thumb). Then only a step that loses half says something.
- Numbers come some hours late, custom events sometimes a day or two.
- "Could not be read" is not zero. The tool keeps the two apart.
- What to do about it: [where new players leave](../../design/where-new-players-leave.md).

The same questions were asked through Studio's connection to Open Cloud. Asking with a key, as this file does it, follows Roblox's page and is tested against a made-up server; it has **not been tried against the real one**.
