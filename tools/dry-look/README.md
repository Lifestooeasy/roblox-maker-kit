# dry-look: see your screens without Studio

Runs your screen script in a small stand-in for Roblox, works out where everything lies, and draws it in the browser:
at phone and computer size, as a picture or as a moving clip. A round takes seconds, so an agent can change a screen,
look, and change it again without opening Studio.

## Begin

You need [Lune](https://lune-org.github.io/docs) (`rokit` installs it), and for PNG files Python and Chrome.
From this folder:

```
lune run look example/scenes.luau                      # build/look/shop-phone.html ...
python3 shot.py build/look                             # the same as PNG
lune run look example/scenes.luau --scene shop --size phone --clip 1
python3 shot.py build/look                             # a moving WebP (needs: pip install pillow)
lune run dry.spec                                      # the tests
```

Sizes: `phone`, `smallphone`, `upright`, `tablet`, `computer`, or `1920x1080`. A clip's HTML page plays by itself.

## Your own screens

Write a scene file (see [example/scenes.luau](example/scenes.luau)):

```lua
return {
	modules = { kit = "path/to/your/modules" },   -- appear in ReplicatedStorage
	script = "path/to/Screen.client.luau",        -- a LocalScript that builds the screen
	order = { "start", "shop" },
	scenes = {
		start = function() end,
		shop = function(world, gui) world.press(gui.Main.Shop) end,   -- get to the state you want to see
	},
	pictures = { ["rbxassetid://YOUR_ID"] = "coin.png" },             -- your own files for uploaded pictures
}
```

Or `place = "build/place.rbxl"` (from `rojo build`) instead of `modules` and `script`.
The stand-in is [../../code/tests/roblox.luau](../../code/tests/roblox.luau): what it lacks, your script cannot use.

## What it shows, and what it does not

| Trust it for | Not for |
|---|---|
| where things lie and how large they are | light, the 3D world, `ViewportFrame` (a hatched box) |
| colours, gradients, corners, outlines, layers | the real fonts: letters are your computer's, their widths are estimates |
| the notch area and Roblox's own two buttons (roughly) | how a tap feels, and the moment itself: sound, timing, particles |
| which state a screen is in after a tap | uploaded pictures without a file of yours |
| the course of a tween | the exact easing: every tween eases out the same way |

Not laid out: `Rotation`, list wrapping, `UIFlexItem`, rich text (the marks are dropped). Look in Studio and on a real
phone before you publish.
