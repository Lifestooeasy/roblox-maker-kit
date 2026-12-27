# Game systems to pick from

A menu. Each system costs building, testing and fixing, so start with three or four. "Size" is our rough guess: S a day or less, M a few days, L a week or more, for a beginner with an AI helper.

**The smallest game that works:** one core action, one currency, one thing to buy, saving.

## The base

| System | What it does | Size | Watch out for | Start here |
|---|---|---|---|---|
| Saving | progress survives leaving | M | a failed load must not overwrite | [architecture.md](architecture.md#saves), [`code/saves`](../code/saves) |
| Currency and shop | earn, then spend | S | server holds the price | [economy.md](economy.md) |
| Upgrades | numbers that grow | S | cost must grow faster than income | [economy.md](economy.md) |
| Tutorial hints | first minute without reading | S | show once, save that it was shown | [first-ten-minutes.md](first-ten-minutes.md) |
| Remote settings | change numbers without a release | M | keep a safe default | [`code/live-numbers`](../code/live-numbers) |

## Collecting

| System | What it does | Size | Watch out for |
|---|---|---|---|
| Collection book | empty slots that ask to be filled | S | show silhouettes of what is missing |
| Random draws (eggs, crates) | surprise | M | [rules for paid chance](random-rewards.md), [`code/random-draws`](../code/random-draws) |
| Equip and cosmetics | owning and showing off | S | cosmetics give no power |
| Trading | players exchange items | L | the easiest place to lose or copy items; build it late |

## Coming back

| System | Size | Watch out for |
|---|---|---|
| Daily reward | S | use server time |
| Quests or missions | M | few, easy to understand |
| Milestones | S | pay each once, save which were paid |
| Leaderboards (all time, weekly) | M | a weekly one gives newcomers a chance |
| Season pass | L | needs new content every season |
| Offline earnings | S | cap it |

Read [retention.md](retention.md) first.

## Playing together

| System | Size | Watch out for |
|---|---|---|
| Rounds (lobby, play, result) | M | joining and leaving in the middle |
| Lobby that shows off what you own | M | many avatars cost frames: [performance](../performance) |
| Invites and gifts | S to M | [social.md](social.md) |
| Teams or co-op | M | one player alone must still be able to play |
| Matchmaking and reserved servers | L | only once enough people play |

## Running it

| System | Size | Why |
|---|---|---|
| Admin commands | S | give coins, skip a wave. Check user ids on the server, off by default |
| Test switches | S | speed up rounds or force a result while testing; make them work only in Studio |
| Analytics events | S | see where players stop |
| Purchase log | S | answer "where did my item go?" |

## Tower defence extras

Waves as data rows, enemy kinds with one strength and one weakness, a few tower kinds with different jobs (hold, single target, area, armour breaking), upgrade tiers, abilities on a cooldown, a speed button. A speed button must scale **every** timer (spawning, firing, moving, cooldowns), or the fast game has a different balance from the slow one. Test a few matches at both speeds and compare.
