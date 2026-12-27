# HTML to Roblox

Draw a screen as a web page, then turn it into a Luau `LocalScript` that builds the same frames. Good for trying a look quickly. MIT licence (see `../../LICENSE.md`).

**What it is not:** it gives you a drawing, not a working UI. No pressed states, no actions, no second layout for phones. For a screen you keep improving, write component functions (`../components.md`) instead.

## Run it
Needs Python 3 and [uv](https://docs.astral.sh/uv/) (or `pip install playwright`). From this folder:

```sh
uv run --with playwright playwright install chromium   # once
uv run --with playwright python extract.py --src example.html --out tree.json --viewport 844x390 --wait 1
python3 convert.py --tree tree.json --out Shop.client.luau --root-size 844x390 --name Shop
python3 preview.py --tree tree.json --out preview.svg --size 844x390   # optional
```

Put `Shop.client.luau` into `StarterPlayerScripts` as a `LocalScript` and press Play. We checked that the example converts and the script compiles; look at the result in your own Studio.

| File | Job |
|---|---|
| `extract.py` | Opens the page in Chromium, writes sizes and styles of everything under `#root` to `tree.json` |
| `convert.py` | Writes the Luau script |
| `preview.py` | Draws `tree.json` as SVG |
| `icon_library.json` | Which built-in icons and characters to use for icons |
| `example.html` | A small shop pop-up |

Useful options of `convert.py` (`--help` lists all): `--root-fit fill-with-aspect` (fill the screen, keep the shape), `--infer-layouts` (use `UIListLayout` where gaps are even), `--transparent-root`, `--asset-manifest file.json` (your image ids: `{"images": {"logo.png": "rbxassetid://YOUR_ASSET_ID"}}`).

## Write HTML that converts

| Works | Does not |
|---|---|
| One-direction flex with `gap` | `grid-template-areas`, `float`, `position: sticky` |
| The same radius on all corners | A different radius per corner |
| One `linear-gradient` per element | Radial or conic gradients, stacked backgrounds |
| One outer `box-shadow` | Inset or multiple shadows, `filter`, `backdrop-filter` |
| `border` solid | Dashed or dotted |
| `rotate()`, uniform `border` | `skew`, 3D transforms |
| Text in its own `<span>` | Text mixed with `::before` on the same element |
| Readable `id`s (they become names) | Random class names |
| | Web fonts, CSS animations, `:hover` |

Draw at a phone size (`844x390`), so that what you see is what a player gets. Animations you add afterwards in Luau.

## Limits
- Icon guessing from small `<svg>` shapes is rough. Check every icon. Not every name in the list was tried: some may show nothing (`../gotchas.md`).
- `icon_library.json` holds only names and character codes, no pictures. The icons are drawn by fonts inside Roblox and belong to their makers: use them inside Roblox only.
- Fonts are swapped for the nearest Roblox font.
- Regenerating overwrites the script, so keep your own code in another script.
