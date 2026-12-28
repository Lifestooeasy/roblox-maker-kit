# screen-faults: finds what is broken on a screen by itself

Looks at every screen of a [dry-look](../dry-look/README.md) scene file, on phone, small phone and computer, without Studio.
No pictures to read, so it costs nothing and can run after every change.

```
lune run check ../dry-look/example/scenes.luau            # from this folder; the last line says how many faults
lune run check MY_SCENES.luau --size phone,upright --scene shop
lune run faults.spec                                      # each check is given one screen broken in that way
```

| Kind | What it found |
|---|---|
| `over` | something lies over letters |
| `letters` | letters lie on letters |
| `edge` | letters stick out of the panel or button they stand on, or cross the edge of a bar |
| `cut` | letters cut off by their box, or off the screen |
| `small` | a touch area under 44 points (touch devices only) |
| `close` | two buttons overlap, or are less than 8 points apart |
| `roblox` | under Roblox's own two buttons, top left |

Something meant to be so: add `ignore = { "Shop.Badge" }` to the scene file.

**Limits.** Letter widths are estimates, so 2 points of slack. Only the screens your scenes reach are looked at.
A pop-up hides the screen behind it from the checks only if it is a button as large as the screen. A pass means "none
of these faults", not "it looks good": look at the pictures too, and at a real phone. In Studio, the
[studio-kit](../studio-kit/README.md) checks what is really drawn.
