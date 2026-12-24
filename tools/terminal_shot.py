"""Малює текстовий вивід як знімок термінала."""

import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 15)
BG = (28, 28, 30)
FG = (220, 220, 220)
PROMPT = (126, 196, 143)
BAR = (48, 48, 50)


def terminal(title, text, dest, width_chars=92):
    wrapped = []
    for raw in text.splitlines():
        chunks = textwrap.wrap(
            raw,
            width=width_chars,
            replace_whitespace=False,
            drop_whitespace=False,
        ) or [""]
        wrapped.extend(chunks)
    line_h = 20
    pad_x, pad_top = 18, 46
    width = 18 + width_chars * 9 + 18
    height = pad_top + line_h * max(len(wrapped), 1) + 16
    image = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, width, 32), fill=BAR)
    for i, color in enumerate(((255, 95, 86), (255, 189, 46), (39, 201, 63))):
        draw.ellipse((14 + i * 18, 10, 26 + i * 18, 22), fill=color)
    draw.text((78, 8), title, fill=(190, 190, 190), font=FONT)
    y = pad_top
    for line in wrapped:
        color = PROMPT if line.startswith("$ ") else FG
        draw.text((pad_x, y), line, fill=color, font=FONT)
        y += line_h
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    image.save(dest)
    print(dest, image.size)
