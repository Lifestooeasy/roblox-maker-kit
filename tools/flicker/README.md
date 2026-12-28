# flicker: find faces that fight, and lift them

Two faces at the same height, in different colours, flicker in the game (players call it "glitching"; the name is
z-fighting). It is common where a path lies sunk into a lawn, and where two neighbouring pieces of land overlap.

```
lune run run PLACE.rbxl                        # from this folder: lists them; exit 1 when there are any
lune run run PLACE.rbxl --fix MENDED.rbxl      # writes a mended copy, never over the file it read
lune run run PLACE.rbxl --seen 300             # only what shows from 300 studs away (also 60 and 150, the default)
lune run flicker.spec                          # the tests
```

It takes place and model files (`.rbxl`, `.rbxlx`, `.rbxm`, `.rbxmx`): in Studio, File > Save to File. "Between two
models" marks a pair from two different models right under Workspace, such as two tiles of land.

**How it mends.** One face of one part grows outwards by under a quarter stud: the face that is already in front, else
the smaller part's. Nothing else moves. Look at the mended copy before you use it. If your game builds its world in
code, change the code instead: the list says which parts.

**Limits.** Box parts, spawns and seats only: not meshes, wedges, balls, cylinders, unions or Terrain. Decals and
textures are not looked at. A face buried inside other parts is left out, judged by a few sample points. Faces that
look down are not looked at. The distances are a rule of thumb, not measured on every device.
