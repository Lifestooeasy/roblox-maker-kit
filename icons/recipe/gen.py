#!/usr/bin/env python3
"""Draws one icon several times with Z-Image-Turbo (local, Apache-2.0) through mflux, on a Mac with Apple silicon.

  uv tool install mflux
  ~/.local/share/uv/tools/mflux/bin/python gen.py gloss "a golden key with a round handle" raw/key 1,2,3,4

Writes raw/key-<seed>.png and beside it raw/key-<seed>.txt with the prompt."""
import os
import sys

SIZE, STEPS = 768, 8
VIEW = ("Three-quarter view from slightly above, one soft light from the top left. A single object, floating, whole, "
        "centered, large in the frame, on a plain empty light grey studio background without any ground or shadow. "
        "Very simple big shapes, few details, strong clear silhouette, bright cheerful colours.")
STYLES = {
    "clay": "Stop-motion film prop made of soft matte modelling clay: {s}. Plump rounded handmade clay forms with faint "
            "fingerprints, matte surface, vivid colours, warm light, claymation look. ",
    "toy": "Thick glossy plastic toy: {s}. Chunky rounded smooth forms like a toddler's bath toy, candy-bright shiny "
           "plastic with big white window reflections, 3D render. ",
    "sticker": "Cute simple 3D game model: {s}. Clean smooth flat coloured surfaces, crisp bevelled edges, chunky toy "
               "proportions, vivid colours, soft even light, low detail 3D render. ",
    "gloss": "Hand-painted cartoon illustration of a casual mobile game item: {s}. Bold dark ink contour lines, extremely "
             "saturated rich colour gradients, sharp white shine spots on the upper left, glowing rim light along the right "
             "edge, deep coloured shadows, digital painting. ",
}


def prompt(style, subject):
    return STYLES[style].format(s=subject.rstrip(".")) + VIEW


def main(style, subject, out, seeds):
    from mflux.models.common.config import ModelConfig
    from mflux.models.z_image.variants.z_image import ZImage
    model = ZImage(model_config=ModelConfig.from_name("z-image-turbo"), quantize=8)
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    text = prompt(style, subject)
    for seed in seeds.split(","):
        picture = model.generate_image(seed=int(seed), prompt=text, width=SIZE, height=SIZE, num_inference_steps=STEPS)
        picture.save(path=f"{out}-{seed}.png")
        with open(f"{out}-{seed}.txt", "w") as note:
            note.write(text + "\n")


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
