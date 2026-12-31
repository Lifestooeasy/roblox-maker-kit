# agent-cost: where your tokens went

Reads the logs Claude Code keeps on your computer and says what was paid for. No model is asked, nothing is sent, and
it prints numbers only, never what was said. Python, no packages.

```
python3 agent_cost.py --project my-game --days 7
python3 agent_cost.py --limit 200000        # also: what the chats took that carried more than this
```

A made-up example of what it says:

```
31 chats, 27 of them helpers, 2140 steps, 18.40 million weighted tokens
 81 %  helpers (the rest: chats you type into)
What was paid for
   62 %  read again
   22 %  stored
...
The dearest 10: 57 % of everything
```

## What to do with it

| It says | Do |
|---|---|
| "read again" is the largest part | It nearly always is. Smaller chats: change the helper sooner, one job each |
| much in "over 400k" | Give helpers a stop: a number in the brief, and a cap on their calls ([../agent-hooks](../agent-hooks/README.md)). For the chat you type into: [context_watch.py](../studio-kit/hooks/context_watch.py) |
| few long answers hold most letters | Those commands write into a file from now on; only the failing lines go into the chat |
| the middle helper carries much at its first change | It is searching. Put files and lines into the brief |
| the dearest ten took half | Look at these ten jobs, not at the others |

More on each: [../../agents/saving-cost.md](../../agents/saving-cost.md); what it brought us: [../../agents/savings.md](../../agents/savings.md). Measure before and after, on jobs of the same kind.

## Good to know

- **Weighted tokens** count each kind by its price against fresh input: read again 0.1, stored 1.25, written 5. Look at
  the [price page](https://claude.com/pricing) and change `WEIGHT` if that has moved. It does not know that models have
  different prices: compare chats of one model, or read the "Model" part beside it.
- A store that lasts an hour costs more than one of five minutes; here all count as five minutes.
- The form of the logs is not promised by anybody and may change. "No chats found" can mean just that.
- **Do not publish the logs.** They hold everything you said and every file that was read.

Test: `python3 -m unittest tests.test_agent_cost`
