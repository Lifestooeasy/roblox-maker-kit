# fast-tests: run only what has changed

Runs your Luau specs side by side and leaves out those for which no file has changed since they last passed. The checks
stay the same; only the waiting goes. Python and git, no packages.

```
python3 fast_tests.py MY_GAME/tests             # what has changed
python3 fast_tests.py MY_GAME/tests shop saves  # only specs with these words in their path
python3 fast_tests.py MY_GAME/tests --why       # which would run, and which file is the reason
python3 fast_tests.py MY_GAME/tests --all       # all of them: before you publish
```

A spec is a file `*.spec.luau` that prints `12 passed, 0 failed` and ends with an exit code other than 0 when something
failed ([../../code/tests](../../code/tests/README.md) has such a harness). Specs started by a runner of your own:
`--here --command "lune run tests/run {spec}"`.

**Measured on this kit's own code** (when it had 17 specs, 135 checks, `--jobs 3`): everything one after the other 5.5 s, side by
side 4.2 s, after a change in one file 0.2 s, nothing changed 0.1 s. How it went with a whole game:
[../../agents/savings.md](../../agents/savings.md).

## How it knows
For each spec it notes the content (not the date) of every file the spec goes by: the spec, all it requires and what
those require, files and folders named in a string of the spec, the runner, `rokit.toml` and `.luaurc`. The notes lie
inside `.git`, so all worktrees of a repository share them, and nothing gets committed.

## Traps
- **It reads your files, it does not run them.** A path your spec puts together from pieces is not seen. Write
  `-- needs: ../data/prices.json` into the spec, or `-- always` if it must run each time (it uses the network, the clock
  or another program). When in doubt: `--all`.
- **`--all` once before you publish**, on exactly the commit that goes out.
- A failed spec is never noted, nor one whose files were saved while it ran.
- Not more jobs than the computer carries. Three is a good start; too many make everything slower.

## If single specs are slow
Look for the cause before you add jobs. In one of our games these were the largest ones:

| Cause | What helped |
|---|---|
| a new process for each spec, everything compiled again | a few processes that stay and take one spec after another. Each spec still gets a fresh copy of the game, so nothing is left over |
| shapes and pictures worked out anew at each start of the game | kept in memory, looked up by everything that goes into them |
| `getfenv(0)` in a helper | it switches off Luau's fast ways for the whole process: sums took 4 to 5 times as long. Leave it out |
| every model looked over when one had changed | one spec for each model, and one for what holds for all |

For every such shortcut, plant one fault on purpose and see the tests find it.

Test: `python3 -m unittest tests.test_fast_tests`
