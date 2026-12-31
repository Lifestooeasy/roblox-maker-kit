# every-button: does each button answer?

Finds every button of your screens **by itself** (no list to keep up), presses each on phone and computer size, and
says what a player would complain about. Without Studio, in seconds. It uses the scene files of [../dry-look](../dry-look/README.md).

```
lune run check ../dry-look/example/scenes.luau          # your scene file here
lune run check example/faulty.luau --size phone         # a screen with every fault but `stuck`
lune run press.spec                                     # the tests
```

| It says | It means |
|---|---|
| `dead` | 0.3 s after the tap nothing on the screen has changed. Show a sign at once, also when the server needs longer |
| `covered` | something lies over its middle and takes the tap. Often an invisible frame with `Active` on |
| `small` | under 44 x 44 points on a touch screen |
| `error` | the tap made a script fail |
| `twice` | two quick taps count twice (see `counts` below). Dear with anything that costs |
| `stuck` | the stranger stood there for 12 seconds without any button. The way that led there is printed |

## The stranger: a player who does not obey

Tests usually do what the maker had in mind. Players do not. After the single buttons, ten strangers press whatever is
there, at any moment, 30 times each. `stranger 4` is the same player every time, so a fault can be shown again.
We built one after a real player got stuck and left, in a game whose tests were all green.

Options: `--size phone,computer`, `--scene shop,settings`, `--strangers 10`, `--taps 30`.

In the scene file you can add:

```lua
return {
	-- modules, script, scenes as in dry-look, and:
	ignore = { "Main.Decoration" },                       -- parts of paths nobody needs to look at
	counts = { coins = function(world) return 0 end },    -- a number two quick taps must not change twice
}
```

## What it does not see

- Buttons that are switched off (`Interactable = false`) are counted, not pressed. Whether they say why is for you to look at.
- Buttons behind an open window are left out: nobody expects them to work. Make a scene for each window.
- Only what happens inside the stand-in: Roblox's own purchase window, teleports and the 3D world are missing.
- A sign that is only a sound counts as nothing. Give the eye something too: many play without sound.
- A real finger slides, and a second one holds the thumbstick. Try the five most important buttons on a real phone.

## Files
- `press.luau`: the library, if you want it inside your own tests. `check.luau`: the command. `press.spec.luau`: the tests.
- `example/`: `faulty` has every fault but `stuck`, `trap` one that only a stranger finds.
