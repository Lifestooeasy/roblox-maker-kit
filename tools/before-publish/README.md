# before-publish: may this version go out?

Seven checks in under a second, right before you press Publish. It publishes nothing and needs no key.

```
python3 before_publish.py --file build/game.rbxl --tests build/run.txt --least 300 \
    --never "TestTools *= *true" --must "SAVE_VERSION *= *4"
```

| It asks | Because |
|---|---|
| Is everything committed? | Otherwise nobody can say later what is live |
| **Does it contain the version that is live?** | We once had a branch, all tests green, that had been started before the last public release. It would have put real players on the test saves. Green tests do not show what is missing |
| Are the place file and the test run newer than the commit? | A run of yesterday says nothing about today |
| Did the run come to its end, with 0 failed? | A run that broke off has no failures either |
| Did at least `--least` tests pass? | Tests that vanish are not green |
| Are the test tools off (`--never`)? | The usual accident |
| Is what must be there, there (`--must`)? | For example the number of your save version |

Run it in the top folder of your game. Tag each version when it goes live (`git tag live-7`); that is what it compares with.
For the very first version: `--live none`.

## The order around it
1. One whole test run on exactly this commit, into a file: `python3 ../fast-tests/fast_tests.py tests --all > build/run.txt`
2. Build the file (`rojo build -o build/game.rbxl`), then this check.
3. **Rehearse** on a private copy: publish there, join as a normal player, buy, leave, come back.
4. A person says yes to this version. Then publish, in Studio or with
   [Open Cloud](https://create.roblox.com/docs/cloud/guides/usage-place-publishing). That page names the things Open
   Cloud does not update (some meshes and pictures among them): if you use those, publish from Studio.
5. Tag it, join the public game yourself, read the errors after ten minutes.

More: [../../marketing/launch-checklist.md](../../marketing/launch-checklist.md), [../../agents/safety.md](../../agents/safety.md).

Test: `python3 -m unittest tests.test_before_publish`
