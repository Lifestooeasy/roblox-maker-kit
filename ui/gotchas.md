# Gotchas

Traps we hit. Roblox changes often: if one seems gone, test it.

| You see | Why | Fix |
|---|---|---|
| Rows in the wrong order (1, 10, 2) | `UIListLayout` sorts by name | `SortOrder = Enum.SortOrder.LayoutOrder` |
| `Position` does nothing | A layout object places the children | Put floating things outside the list |
| The border of the first or last row is missing | `UIStroke` draws outside the object and the list clips it | 3 points of `UIPadding` on the list's parent, or `BorderStrokePosition = Inner` on the stroke |
| Square corners poke out of a rounded frame | `ClipsDescendants` clips to the rectangle, not the `UICorner` | Give children their own corner, or inset them |
| Gradient colours look dark | `UIGradient` multiplies `BackgroundColor3` | Set the background to white |
| Rotated things are not clipped | `ClipsDescendants` is ignored with `Rotation`, unless [`StarterGui.ClipsDescendantsSupportsRotation`](https://create.roblox.com/docs/reference/engine/classes/GuiObject#ClipsDescendants) is on | Turn it on, or do not rotate inside clipped areas. A clipping frame that is itself rotated never works |
| `CanvasGroup` looks odd with corners, strokes or gradients | It draws its children as one picture | Use a `Frame` unless you need group fading |
| An overlay covers the wrong things | `ZIndexBehavior` is `Global` on some new `ScreenGui`s | Set `Sibling` yourself |
| Size is 0 when the script starts | Screen size is not known yet | Connect to the property-changed signal first, then compute |
| Text is tiny on a 4K screen | `UITextSizeConstraint.MaxTextSize` does not grow with `UIScale` | Set it high, or use a fixed `TextSize` |
| Text is suddenly 8 points | `TextWrapped = false` set after `TextScaled = true` turns scaling off | Set `TextScaled` last |
| `TextTruncate` does nothing | With both `TextWrapped` and `RichText` on | Turn one off |
| A `UIScale` effect is ignored | Only one `UIScale` per object counts | Look for an existing one before adding |
| An object with `Scale` size and an aspect ratio vanishes | One axis was 0 | Give both axes a size above 0 |
| `InputBegan` on a frame never fires | The frame is not active | `Active = true`, or use a button |
| You want a round cooldown or a fortune wheel | There is no pie or cone-gradient shape | Two half circles, each masked and turned by a `UIGradient`'s rotation, or a set of pictures. Not tried as written here |
| A hard "sticker" shadow is missing | `UIStroke` only draws around the edge | A dark copy of the shape, a few points lower, behind |
| Menu disappears on respawn | `ResetOnSpawn` | Set it to `false` on lasting `ScreenGui`s |
| An emoji or symbol is a box or blank | The font has no such character; Studio may differ from phones | Use an image or an icon font, and test on a phone |
| Text flickers or lags | Many `TextScaled` labels or tweened `TextSize` | Fixed sizes, a few of them |
| A script cannot find an element any more | You wrapped it in a new frame; `WaitForChild` looks only one level down | Keep names and depth, or search with `FindFirstChild(name, true)` |
| A square that should follow the height stays small | `UIAspectRatioConstraint` fits inside both sides by default (`AspectType = FitWithinMaxSize`); `DominantAxis` does not change that | Give the other side plenty of room, such as width scale 1 |
| A scrolling list stops short of the last row | `AutomaticCanvasSize` with a list layout and self-sizing rows can miscount ([reports](https://devforum.roblox.com/t/scrollingframeautomaticcanvassize-not-working-with-uilistlayout-andor-automaticsized-children/1670886)) | Set `CanvasSize` from the layout's `AbsoluteContentSize` when it changes |
| A hidden item leaves a gap in a list | You hid the content but not the wrapper frame around it | Hide the wrapper |
| Searching a label's `Text` finds tags or font names | With `RichText`, `Text` holds the markup | Read `ContentText` |

## The built-in icon font
Roblox ships an icon font, used in `RichText` by name:

```lua
label.RichText = true
label.Text = '<font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json">gear</font>'
```

The path is inside Roblox's own packages and could move (our guess). Names are not guessable: `lock-closed` works where `lock` showed nothing. Test each name before you use it.

Seen on one computer in April 2026 (may differ for you): `gear`, `check`, `x`, `star`, `diamond`, `lock-closed`, `trophy`, `crown`, `person`, `key`, `circle-plus` showed; `lock`, `skull`, `shield`, `sword`, `gift`, `fire` showed nothing.
