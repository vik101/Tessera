#!/usr/bin/env python3
"""Makes Tessera's own desktop picture for the README screenshots: soft colour blobs on a gradient.

    python3 scripts/ci/hero/wallpaper.py light out.png [width height]
    python3 scripts/ci/hero/wallpaper.py dark  out.png [width height]

Our own picture, so the screenshots carry no Apple wallpaper. Needs Pillow and NumPy.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

STYLES = {
    # Top-left and bottom-right of the gradient, then blobs: (x, y, radius) as parts of the width, colour.
    "light": {
        "corners": ((210, 222, 255), (255, 214, 232)),
        "blobs": [((0.10, 0.15, 0.45), (92, 140, 255)), ((0.90, 0.15, 0.42), (255, 128, 178)),
                  ((0.60, 0.98, 0.50), (70, 205, 185)), ((0.25, 0.85, 0.35), (150, 110, 255)),
                  ((0.55, 0.35, 0.30), (255, 196, 120))],
    },
    "dark": {
        "corners": ((16, 20, 48), (36, 14, 52)),
        "blobs": [((0.12, 0.20, 0.45), (40, 96, 235)), ((0.88, 0.18, 0.42), (170, 40, 160)),
                  ((0.60, 0.98, 0.50), (16, 150, 150)), ((0.25, 0.82, 0.32), (100, 50, 220)),
                  ((0.55, 0.35, 0.28), (210, 90, 60))],
    },
}


def make(style: str, width: int, height: int) -> Image.Image:
    s = STYLES[style]
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    t = (x / width + y / height) / 2
    a, b = (np.array(c, np.float32) for c in s["corners"])
    img = a * (1 - t[..., None]) + b * t[..., None]
    for (bx, by, br), colour in s["blobs"]:
        d = np.hypot(x - bx * width, y - by * height) / (br * width)
        weight = np.clip(1 - d, 0, 1) ** 1.6 * 0.95
        img = img * (1 - weight[..., None]) + np.array(colour, np.float32) * weight[..., None]
    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    out = out.filter(ImageFilter.GaussianBlur(width / 60))
    # A little grain stops banding on big smooth gradients.
    grain = np.random.default_rng(7).normal(0, 2.2, (height, width, 1)).astype(np.float32)
    return Image.fromarray(np.clip(np.asarray(out, np.float32) + grain, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    style, path = sys.argv[1], sys.argv[2]
    w, h = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (2560, 1440)
    make(style, w, h).save(path)
    print(f"{path}: {style} {w}x{h}")
