#!/usr/bin/env python3
"""Frames a hero screenshot for the README: rounded corners, a thin edge and a soft shadow, on a
transparent background, so it sits well on GitHub's light and dark themes.

    python3 scripts/ci/hero/frame.py shot.png docs/images/hero-light.png [width]
"""
import sys

from PIL import Image, ImageDraw, ImageFilter


def frame(src: Image.Image, width: int) -> Image.Image:
    shot = src.convert("RGB")
    shot = shot.resize((width, round(shot.height * width / shot.width)), Image.LANCZOS)
    w, h = shot.size
    radius = round(w * 0.011)
    pad = round(w * 0.035)
    canvas = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))

    # Soft shadow, a little below the picture.
    shadow = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(shadow).rounded_rectangle((pad, pad + round(w * 0.008), pad + w, pad + h + round(w * 0.008)),
                                             radius, fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(w * 0.014))
    canvas.paste((0, 0, 0, 255), (0, 0), shadow)
    canvas.putalpha(shadow)

    # The picture with rounded corners, and a thin edge so light pictures don't melt into white pages.
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius, fill=255)
    canvas.paste(shot, (pad, pad), mask)
    edge = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(edge).rounded_rectangle((pad, pad, pad + w - 1, pad + h - 1), radius,
                                           outline=(0, 0, 0, 40), width=max(1, w // 1400))
    return Image.alpha_composite(canvas, edge)


if __name__ == "__main__":
    src, out = sys.argv[1], sys.argv[2]
    width = int(sys.argv[3]) if len(sys.argv) > 3 else 1600
    framed = frame(Image.open(src), width)
    framed.save(out, optimize=True)
    print(f"{out}: {framed.size[0]}x{framed.size[1]}")
