# Icons: ready pictures for buttons, and how they were made

79 icons in five styles, cut out, on a clear ground. Use them as they are, or draw your own with the recipe.

![All icons](contact.jpg)

| Style | How many | Looks like | Made with |
|---|---|---|---|
| `gloss` | 36 | painted, dark ink line | picture model |
| `clay` | 8 | modelling clay | picture model |
| `toy` | 8 | shiny plastic | picture model |
| `sticker` | 8 | smooth model with a white sticker edge | picture model |
| `flat` | 19 | flat shapes with an ink line | drawn by our own code from simple 3D shapes, no model |

Keep to **one style** in a game.

A picture for your group or game name: [logo.md](logo.md).

## Files
- `png/<style>/<name>.png`: single icons, 256x256. Begin here.
- `sheets/<style>-<n>.png`: the same on sheets of 1024x1024, 16 to a sheet.
- `sheets/<style>.json` and `.luau`: where each icon sits on its sheet.
- `contact.jpg`: all icons on one picture.
- `tools/build.py`: makes sheets, maps and contact picture from `png/`; `--check` compares them. `tools/test_build.py` tests it.
- `recipe/`: `gen.py` draws, `cut.py` cuts out, `contract.md` is the list for the check, `prompts.json` has prompt and seed of the drawn icons.

## Use a sheet
One sheet of 16 icons is one upload and one download, instead of 16.

1. Upload the sheet: in Studio, Asset Manager > Import, or on the Creator Dashboard. Uploads are moderated: look at every picture first, and do not send many at once.
2. Copy `sheets/<style>.luau` into your game as a ModuleScript and write your ids in place of `YOUR_IMAGE_ID`. Use the **image** id, not the decal id (in Studio, set a decal's texture and copy the `rbxassetid://` that appears).
3. Show one:

```lua
local Icons = require(game:GetService("ReplicatedStorage").gloss)

local function icon(name: string, parent: Instance): ImageLabel
	local at = Icons.ICONS[name]
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Image = Icons.SHEETS[at[1]]
	label.ImageRectOffset = Vector2.new(at[2], at[3])
	label.ImageRectSize = Vector2.new(at[4], at[5])
	label.Size = UDim2.fromOffset(48, 48)
	label.Parent = parent
	return label
end
```

A single PNG works the same way without the two `ImageRect` lines.

## Keep them sharp
- Upload at the size here. Roblox scales pictures whose side is over 1024 down, which blurs a larger sheet.
- Show an icon at no more than about 85 points (256 pixels on a screen with three pixels to the point).
- Keep width and height equal, or set `ScaleType = Fit`.
- The offsets count pixels of the uploaded picture. If the picture was scaled down on upload, they no longer fit.

## The recipe
| Step | What | Numbers |
|---|---|---|
| 1. Draw | [Z-Image-Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo), Apache-2.0, on the own computer through mflux | 768x768, 8 steps, 8 bit, 4 to 6 seeds for each icon |
| 2. Choose | Look at all seeds side by side, keep one | |
| 3. Cut out | [BiRefNet](https://huggingface.co/ZhengPeng7/BiRefNet), MIT | alpha below 0.25 to clear, above 0.85 to solid; specks removed |
| 4. Finish | centred, fills 86% of the square; `gloss` gets an ink line, `sticker` a white edge | |
| 5. Sheet | `python3 icons/tools/build.py` | 1024x1024, cells of 256 |
| 6. Check | an AI judge answers `recipe/contract.md` | see below |

**The prompt is** `<style sentence>: <subject>. <more style>. <view sentence>`. The view sentence asks for one whole object, three-quarter view, light from the top left, plain grey ground and no shadow. That keeps a set looking like a set, and makes cutting out easy. Describe the subject by shape and colour ("a chubby teal backpack with a yellow buckle"), not by what it means ("inventory"). All four style sentences are in `recipe/gen.py`.

Check with [picture-judge](../tools/picture-judge/README.md):

```
python3 tools/picture-judge/judge.py --shot icons/sheets/gloss-1.png icons/recipe/contract.md
```

All sheets here went through it: two remarks, both about the `flat` set (two tiles share the same dog head, on purpose; one tree house was read as cut off at the bottom).

## Licences, as far as we checked
- Models: the model pages state Apache-2.0 (Z-Image-Turbo) and MIT (BiRefNet). Read them again before you rely on it. Some popular cut-out and picture models forbid commercial use.
- The pictures here are under the licence for guides, CC BY 4.0, the code under MIT: see `../LICENSE.md`. Law on who owns a picture a model drew differs from country to country.
