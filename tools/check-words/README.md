# check-words: is your table of translations whole?

You cannot read the Turkish column. This check cannot either, but it finds what goes wrong without anybody noticing: a missing `{1}`, a text too long for its button, "60 gems" that became 80. Plain Python, no packages.

```
python3 check_words.py Words.csv                     # every row for itself
python3 check_words.py Words.csv --source src        # also: rows whose text is no longer in your code
python3 check_words.py Words.csv --shown texts.txt   # also: texts that players saw in English
python3 -m unittest tests.test_check_words
```

The table is Roblox's own: `Key,Context,Example,Source,es,pt,...`. How a game uses it: [code/languages](../../code/languages/README.md).

## What it finds
| Fault | Why it matters |
|---|---|
| a language is missing, a row has too many cells | a comma in a text needs quotes round the text |
| other parameters (`{1}`, `{name}`) | the player reads "You need {1}" |
| **other numbers than the English** | in a shop that is a wrong promise. "Twice" may become 2x, 12,500 may be 12 500 |
| too long | it may have 1.5 times the letters of the English, 12 always. That is a rule of thumb: write `room 14` into Context where you know the room |
| a space at the end, a Latin letter in a Cyrillic word | nobody sees it, and the game does not find the text |
| the same text twice; a row that also takes the text of another one | `Hatch {1}` also fits "Hatch a giant pet"; which row wins is not sure |
| no longer in the code (`--source`) | you pay for translating a text nobody reads, or the English was changed and the row was forgotten |
| no row (`--shown`) | what is still English on the screen |

Exit 0: fine. 1: something found. 2: it could not look, which is not the same as fine.

## Texts that your code puts together
The check knows `Need {n}`, `"Need " .. n` and names from a list (`"Climb"` and `{what} {n}`). What it cannot follow: write `keep` into Context, or print all of them into a file with a small script and give it with `--also made.txt`.

## Which texts are still English?
Run this in the command bar while you play, on many pages, and collect the lines in `texts.txt`:
```lua
for _, label in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
	if (label:IsA("TextLabel") or label:IsA("TextButton")) and label.Text ~= "" then
		print(label.Text)
	end
end
```
Play in English for this: the labels then show the source texts. Names of players land in the list too; do not publish it.

## Limits
- It does not know whether a translation is **good**. Let somebody who speaks the language read the first minutes and the shop.
- Letters are counted, not measured. An `m` is wider than an `i`.
- We tried it on the tables of two of our games: about 100 rows needed a second look, and most of the rows "no longer in the code" were texts put together at run time.
- The lines for the command bar have not been tried in Studio.

## Files
- `check_words.py`: the check. Start here.
- `tests/test_check_words.py`: plants every fault once and proves that it is found, and only it.
