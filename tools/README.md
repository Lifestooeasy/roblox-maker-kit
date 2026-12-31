# Tools

| Folder or file | What it is for |
|---|---|
| [studio-kit/](studio-kit/) | drives Roblox Studio from a script: camera, devices, screen checks, pictures |
| [dry-look/](dry-look/) | draws your screens without Studio, on phone and computer, also as a clip |
| [screen-faults/](screen-faults/) | finds covered and cut-off letters, small and crowded buttons, without Studio |
| [every-button/](every-button/) | presses every button it finds, and plays somebody who does not obey, without Studio |
| [flicker/](flicker/) | finds faces that flicker (z-fighting) in a place file, and lifts them |
| [review-page/](review-page/) | one page where the owner of a game answers your questions, with pictures and notes |
| [progress-simulator/](progress-simulator/) | made-up players play your progress; finds prices for the times you want |
| [check-words/](check-words/) | faults in your translations: lost `{1}`, other numbers, too long, rows nobody needs |
| [read-funnel/](read-funnel/) | where new players stop, as plain text: lost at which step, still there, stuck |
| [picture-judge/](picture-judge/) | a cheap model checks your screenshots against a list |
| [fast-tests/](fast-tests/) | runs specs side by side, and only those for which something has changed |
| [before-publish/](before-publish/) | seven checks before a version goes out: contains what is live, tests newer than the commit |
| [agent-cost/](agent-cost/) | reads Claude Code's logs and says what your tokens went for |
| [agent-hooks/](agent-hooks/) | guards for agents that start agents: brief check, call cap, context pack |
| [leak-check/](leak-check/) | finds keys, addresses and ids before you publish |
| [check-snippets/](check-snippets/) | compiles the Luau code in the guides |
| [rbx-kb/](rbx-kb/) | searches Roblox's documentation from the terminal, short cited answers |
| [studio-tips.md](studio-tips.md) | traps of driving Studio with an agent |
| `watch_builders.sh` | says when a background agent has stopped writing |
| `tests/` | the test of `watch_builders.sh` |

Begin with **leak-check** before you publish anything, or **studio-tips** before your first Studio session.

## watch_builders.sh

```
./watch_builders.sh TASKS_FOLDER AGENT_ID=shop AGENT_ID=map
```

It looks at each agent's log file (`TASKS_FOLDER/AGENT_ID.output`) every 5 minutes and speaks only when one has
written nothing for 8 minutes. It ends when all are done: a file `AGENT_ID.done`, or a log unchanged for 30 minutes.
So an agent that stays stuck that long also counts as done: act on the first line.
Change the times with `STUCK`, `GONE` (minutes) and `EVERY` (seconds).

## Run all tests (from this folder)

```
bash studio-kit/run_tests.sh
python3 -m unittest discover -s leak-check
(cd picture-judge && python3 -m unittest tests.test_judge tests.test_gate)
python3 -m unittest tests.test_watch_builders
python3 -m unittest discover -s rbx-kb/tests
(cd dry-look && lune run dry.spec)
(cd screen-faults && lune run faults.spec)
(cd every-button && lune run press.spec)
(cd flicker && lune run flicker.spec)
(cd review-page && python3 -m unittest tests.test_review)
(cd progress-simulator && lune run sim.spec)
(cd check-words && python3 -m unittest tests.test_check_words)
(cd read-funnel && python3 -m unittest tests.test_read_funnel)
(cd fast-tests && python3 -m unittest tests.test_fast_tests)
(cd before-publish && python3 -m unittest tests.test_before_publish)
(cd agent-cost && python3 -m unittest tests.test_agent_cost)
```
