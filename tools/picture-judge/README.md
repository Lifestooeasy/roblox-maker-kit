# picture-judge

A cheap model looks at your screenshots and answers yes or no to each line of a list (the contract).
The pictures never enter the context of your main agent.

```
python3 judge.py --shot shot.png examples/menu_contract.md
python3 judge.py --manifest out/r1/manifest.json          # manifest written by ../studio-kit
python3 -m unittest tests.test_judge                      # no model needed
```

Exit 0 all pass, 1 some fail, 2 stopped (bad input, model error, or the control passed).

## Files
- `judge.py`: the judge. Start here.
- `examples/menu_contract.md`: an example contract.
- `tests/test_judge.py`: tests with a fake model.

## Needs
Python 3 and Pillow. Then one of:

| `--backend` | Uses | Note |
|---|---|---|
| `cli` (default) | the `claude` command | counts against your plan |
| `ollama` | a local vision model | free; needs Ollama running. The default model is a large one (31 billion parameters): choose a smaller one with `--model` if it does not fit your computer |
| `api` | the Anthropic API | `pip install anthropic`, set `ANTHROPIC_API_KEY`; paid |

With `cli` and `api`, your screenshots are sent to Anthropic.

## Writing a contract
- One statement per numbered line, true when the picture is right.
- Only what can be seen. Put anything countable or measurable into a number check.
- A line the model cannot see clearly counts as failed.

## The control
Each call also gets a blank picture that must fail. If it passes, the judge is not trustworthy and all
results are thrown away. A blank picture is an easy control: for a real gate, also add a shot with the key
element hidden (`--control broken.png contract.md`).
