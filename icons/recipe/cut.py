#!/usr/bin/env python3
"""Cuts a drawn icon out of its grey ground and sets it in a clear square.

  python3 cut.py raw/key-3.png key.png [clay|toy|sticker|gloss]

Uses BiRefNet (ZhengPeng7/BiRefNet, MIT). Needs torch, torchvision, transformers, numpy, scipy, Pillow.
The model's own code is downloaded and run (trust_remote_code): pin a revision you have read."""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

INK = (22, 20, 58)


def alpha(img):
    import torch
    from torchvision import transforms
    from transformers import AutoModelForImageSegmentation
    device = "mps" if torch.backends.mps.is_available() else "cuda" if torch.cuda.is_available() else "cpu"
    model = AutoModelForImageSegmentation.from_pretrained("ZhengPeng7/BiRefNet", trust_remote_code=True).to(device).eval()
    tf = transforms.Compose([transforms.Resize((1024, 1024)), transforms.ToTensor(),
                             transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225])])
    with torch.no_grad():
        pred = model(tf(img.convert("RGB")).unsqueeze(0).to(device))[-1].sigmoid()[0, 0].float().cpu().numpy()
    return np.asarray(Image.fromarray((pred * 255).astype(np.uint8)).resize(img.size, Image.BILINEAR)) / 255.0


def clean(img, a):
    """Faint shadow and specks go; half-covered edge pixels take the colour of the object, not of the ground."""
    a = np.clip((a - 0.25) / 0.6, 0, 1)
    lab, n = nd.label(a > 0.3)
    if n > 1:
        size = nd.sum(np.ones_like(a), lab, range(1, n + 1))
        small = np.isin(lab, [i + 1 for i, s in enumerate(size) if s < 0.004 * size.max()])
        a[nd.binary_dilation(small, iterations=3)] = 0
    rgb = np.asarray(img.convert("RGB"))
    _, (iy, ix) = nd.distance_transform_edt(~nd.binary_erosion(a > 0.97, iterations=2), return_indices=True)
    return Image.fromarray(np.dstack([rgb[iy, ix], (a * 255).astype(np.uint8)]), "RGBA")


def finish(cut, style="clay", side=256, fill=0.86):
    """Centred in a square; gloss gets an ink line round it, sticker a white one."""
    big = side * 2
    edge, colour = {"gloss": (9, INK), "sticker": (15, (255, 255, 255))}.get(style, (0, None))
    cut = cut.crop(cut.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
    k = (big * fill - 2 * edge) / max(cut.size)
    cut = cut.resize((max(1, round(cut.width * k)), max(1, round(cut.height * k))), Image.LANCZOS)
    im = Image.new("RGBA", (big, big))
    im.paste(cut, ((big - cut.width) // 2, (big - cut.height) // 2))
    if edge:
        outside = nd.distance_transform_edt(np.asarray(im)[..., 3] < 128)
        line = np.zeros((big, big, 4), np.uint8)
        line[..., :3], line[..., 3] = colour, (np.clip(edge - outside + 0.5, 0, 1) * 255).astype(np.uint8)
        im = Image.alpha_composite(Image.fromarray(line, "RGBA"), im)
    return im.resize((side, side), Image.LANCZOS)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    picture = Image.open(sys.argv[1])
    finish(clean(picture, alpha(picture)), *sys.argv[3:4]).save(sys.argv[2])
