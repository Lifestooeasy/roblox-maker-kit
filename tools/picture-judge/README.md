# picture-judge

A cheap model looks at your screenshots and answers yes or no to each line of a list (the contract).
The pictures never enter the context of your main agent.

```
python3 judge.py --shot shot.png examples/menu_contract.md
python3 judge.py --manifest out/r1/manifest.json          # manifest written by ../studio-kit
python3 -m unittest tests.test_judge tests.test_gate      # no model needed
```

Exit 0 all pass, 1 some fail, 2 stopped (bad input, model error, or the control passed).

## Files
- `judge.py`: the judge. Start here.
- `gate.py`: the ready check before any upload, for screens, ads and sheets of icons.
- `contracts/`: what the gate asks, one list for each of the three. Change them to fit your game.
- `examples/menu_contract.md`: an example contract.
- `tests/`: tests with a fake model.

## Before an upload

```
python3 gate.py shot1.png shot2.png       # screens and scenes
python3 gate.py --ad thumbnail.png        # ads, game icon, thumbnails
python3 gate.py --icons sheet.png         # a sheet of small icons with a clear background
```

Beside your pictures it lays broken ones that must fail: a casino screen; for ads also a "free Robux" promise; for
icons your own sheet with the icons cut off. If one of them passes, nothing counts. A pass is one model's view, not
Roblox's: its own moderation still decides.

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
