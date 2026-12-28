# review-page: ask the owner a few good questions

One page, on your own computer, where the person who owns the game looks at pictures and moving clips, taps answers,
writes notes and pastes screenshots. It saves while they type. The agent reads the answers from files and goes on.

```
python3 check.py                      # from this folder: is the page fit to show?
python3 serve.py                      # http://localhost:8792/
python3 -m unittest tests.test_review
```

Copy `page/` into your project, change `questions.json`, and run `serve.py YOUR_FOLDER`. Answers land in
`YOUR_FOLDER/answers/answers-*.json` (keep them out of a public repository). `by` says whether the owner tapped an
answer themselves (`owner`) or took the recommendation (`pick`).

| File | What it is |
|---|---|
| `serve.py` | the server: this computer only |
| `check.py` | refuses a page with a missing picture, too many questions, or a pick where there must be none |
| `page/index.html` | the page; no changes needed |
| `page/questions.json` | the questions: `id`, `ask`, `why`, `options`, `pick`, `about`, `media` (`file`, `caption`) |

## How to ask few good questions

- **First decide what you can.** Ask only what is a matter of taste, money, risk, or something only the owner knows.
- **Group.** Five to twenty decisions, not every idea you had. Never hand over the raw list.
- **Show it.** Two pictures side by side beat a paragraph. Draw them with [dry-look](../dry-look/README.md).
- **One question, one decision**, in the words a player would use. Say in one line what hangs on it.
- **Give your pick**, so that "take your picks" is one tap.
- **Never a pick on money or on account settings** (`"about": "money"` or `"setting"`): spending, prices, ads,
  the maturity questionnaire, who may play. A recommendation there turns into a yes nobody really gave.
- **Read the newest answers before you say something waits on them.** A note often says more than the tap: answer
  what it asks, and do not stretch a yes to more than was asked.
