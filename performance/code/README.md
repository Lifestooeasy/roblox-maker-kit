# A distance loader

Shows many things at two levels of detail, nearest first, within a part budget, one change a frame. MIT licence.

| File | What it is | Where it goes in Studio |
|---|---|---|
| [LoaderPlan.luau](LoaderPlan.luau) | the sums: who is shown how. No Roblox in it | a ModuleScript `LoaderPlan` in `ReplicatedStorage` |
| [Loader.client.luau](Loader.client.luau) | draws it, with a demo field of trees and a "Simple graphics" button | a LocalScript in `StarterPlayer > StarterPlayerScripts` |

## Try it
1. Add the two scripts to an empty Baseplate place.
2. Press Play and walk. Near trees have many parts, far ones two, very far ones are not there.
3. Press the button and watch the numbers at the top.

## Make it yours
- Replace `things` with your own records, and `MAKE.full` / `MAKE.far` with your own models.
- `cost` must be the real part count of each version.
- Change the numbers in `SETTINGS`.
- It draws looks only. Floors and walls players stand on should not be loaded this way.

## Test
From the `performance` folder, with [Lune](https://lune-org.github.io/docs): `lune run tests/loader` (tried with Lune 0.10.5). The tests check the sums, and run the client script against a stand-in for Roblox. They do not replace a try in Studio.
