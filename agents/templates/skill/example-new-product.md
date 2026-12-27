# Example of a filled-in skill

For the made-up game Raft Hooks ([../../../design/worked-example.md](../../../design/worked-example.md)). A skill pays when a job comes back **again and again** and has more than three places one can forget. This one would lie in `.claude/skills/new-product/SKILL.md`.

```markdown
---
name: new-product
description: Adds something that is sold for Robux. Use BEFORE adding, changing or removing a pass, a product or its price. Covers shop, receipts, grants, texts, tests.
---

# A new product in the shop

At the end the player can buy it, gets it exactly once, and still has it after a rejoin.
Without this page the test for "bought twice" was forgotten.

## Steps
1. `src/shared/Products.luau`: one new line { key, kind, gives, text }. Leave `id = 0`: "not on sale yet".
2. `src/server/Grants.luau`: one function with the same key. It gives the thing and nothing else.
   Do not write a second receipt handler. There is one for the whole game.
3. Text: exactly what one gets, at most 8 words. If chance plays a part: stop and ask, other rules apply.
4. `tests/products.luau`: copy the block "sail_red", change the key.
5. The owner creates the product on the Roblox page and gives you the id. Never do that yourself.

## Must hold
- The server gives, never the device.
- The same receipt twice gives once.
- Nothing sold is ever taken back or made weaker.

## Traps
- "Works in Studio, but not in the game" -> the id belongs to another game -> ask for the right id.
- Shop shows no price -> id is still 0 -> that is right, until step 5.

## Done when
- [ ] `lune run tests/run products` says "0 failed"
- [ ] Bought in a private test: arrives, and is still there after a rejoin
```
