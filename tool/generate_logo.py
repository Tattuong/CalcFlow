#!/usr/bin/env python3
"""CalcFlow icon — clean note + small + − × ÷ badge."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "logo.png"
OUT_FG = ROOT / "assets" / "icon_foreground.png"

S = 1024
PURPLE = (139, 124, 255, 255)
LILAC = (184, 174, 255, 255)
DEEP = (92, 78, 196, 255)
INK = (250, 248, 255, 255)
LINE = (108, 104, 132, 255)
PAPER = (240, 236, 250, 255)
PAD = (22, 20, 32, 255)
KEY = (48, 44, 64, 255)


def night() -> Image.Image:
    img = Image.new("RGB", (S, S), (8, 8, 12))
    px = img.load()
    cx = cy = S / 2
    for y in range(S):
        for x in range(S):
            dx = (x - cx) / S
            dy = (y - cy) / S
            d = math.sqrt(dx * dx + dy * dy)
            lift = max(0.0, 1.0 - d * 1.6)
            px[x, y] = (
                min(255, int(8 + 28 * lift)),
                min(255, int(8 + 20 * lift)),
                min(255, int(16 + 58 * lift)),
            )
    return img.convert("RGBA")


def rrect(d: ImageDraw.ImageDraw, box, radius, fill) -> None:
    d.rounded_rectangle(box, radius=radius, fill=fill)


def bar(canvas: Image.Image, cx: int, cy: int, length: int, thick: int, angle: float, color) -> None:
    img = Image.new("RGBA", (max(1, length), max(1, thick)), (0, 0, 0, 0))
    ImageDraw.Draw(img).rectangle([0, 0, length - 1, thick - 1], fill=color)
    rot = img.rotate(angle, expand=True, resample=Image.Resampling.BICUBIC)
    canvas.alpha_composite(rot, (cx - rot.width // 2, cy - rot.height // 2))


def plus(c, cx, cy, a, t, color=INK):
    bar(c, cx, cy, a * 2, t, 0, color)
    bar(c, cx, cy, a * 2, t, 90, color)


def minus(c, cx, cy, a, t, color=INK):
    bar(c, cx, cy, a * 2, t, 0, color)


def times(c, cx, cy, a, t, color=INK):
    bar(c, cx, cy, int(a * 2.1), t, 45, color)
    bar(c, cx, cy, int(a * 2.1), t, -45, color)


def divide(c, cx, cy, a, t, color=INK):
    bar(c, cx, cy, a * 2, t, 0, color)
    r = max(5, t // 2 + 1)
    g = a - 2
    d = ImageDraw.Draw(c)
    d.ellipse([cx - r, cy - g - r, cx + r, cy - g + r], fill=color)
    d.ellipse([cx - r, cy + g - r, cx + r, cy + g + r], fill=color)


def compose(*, with_bg: bool) -> Image.Image:
    canvas = night() if with_bg else Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)

    # note — square, centered, fills the mark
    n0, n1 = 196, 196
    n2, n3 = 828, 828
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([n0 + 8, n1 + 22, n2 + 8, n3 + 22], radius=92, fill=(0, 0, 0, 90))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
    rrect(d, [n0, n1, n2, n3], 92, PAPER)

    # two list rows, centered in the upper note
    for i, (dot, w) in enumerate(((LILAC, 0.62), (LILAC, 0.78))):
        y = 320 + i * 120
        d.ellipse([280, y, 328, y + 48], fill=dot)
        rrect(d, [368, y + 12, 368 + int(360 * w), y + 36], 12, PURPLE if i == 0 else LINE)

    # small even 2x2 pad, bottom-right of the note
    pad = 240
    px0, py0 = n2 - pad + 36, n3 - pad + 36
    px1, py1 = px0 + pad, py0 + pad
    rrect(d, [px0, py0, px1, py1], 48, PAD)
    inset, gap = 18, 14
    cell = (pad - inset * 2 - gap) // 2
    glyphs = [
        (PURPLE, plus),
        (KEY, minus),
        (KEY, times),
        (DEEP, divide),
    ]
    k = 0
    arm, thick = 22, 10
    for row in range(2):
        for col in range(2):
            fill, draw = glyphs[k]
            x = px0 + inset + col * (cell + gap)
            y = py0 + inset + row * (cell + gap)
            rrect(d, [x, y, x + cell, y + cell], 22, fill)
            draw(canvas, x + cell // 2, y + cell // 2, arm, thick)
            k += 1
    return canvas


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    compose(with_bg=True).save(OUT)
    compose(with_bg=False).save(OUT_FG)
    print(OUT)
    print(OUT_FG)


if __name__ == "__main__":
    main()
