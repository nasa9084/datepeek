#!/usr/bin/env python3
"""Draw the app icon (light, dark and tinted) into Apps/Datepeek/Assets.xcassets/AppIcon.appiconset.

A Control Center tile with a date on it, drawn with LINE Seed JP Bold like the date symbols.
Usage: python3 tools/make-icon.py  (needs Pillow)
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FONT = os.path.join(ROOT, "Resources/Fonts/LINESeedJP-Bold.ttf")
OUT = os.path.join(ROOT, "Apps/Datepeek/Assets.xcassets/AppIcon.appiconset")
SIZE = 1024


def draw(background, tile, ink, accent, transparent=False):
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0) if transparent else background)
    if not transparent:
        # Soft vertical gradient on the background
        top, bottom = background, tuple(max(0, c - 28) for c in background[:3]) + (255,)
        g = Image.new("RGBA", (1, SIZE))
        for y in range(SIZE):
            t = y / (SIZE - 1)
            g.putpixel((0, y), tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3)) + (255,))
        img = g.resize((SIZE, SIZE))
    d = ImageDraw.Draw(img)
    # The tile: a rounded square, like a control in Control Center
    m = 212
    d.rounded_rectangle((m, m, SIZE - m, SIZE - m), radius=150, fill=tile)
    weekday = ImageFont.truetype(FONT, 118)
    number = ImageFont.truetype(FONT, 330)
    cx = SIZE / 2
    d.text((cx, 398), "月", font=weekday, fill=accent, anchor="mm")
    d.text((cx, 590), "1", font=number, fill=ink, anchor="mm")
    return img.convert("RGBA") if transparent else img.convert("RGB")


os.makedirs(OUT, exist_ok=True)
draw((52, 120, 246, 255), (255, 255, 255, 255), (28, 28, 30, 255), (255, 69, 58, 255)).save(os.path.join(OUT, "AppIcon.png"))
draw((0, 0, 0, 255), (44, 44, 46, 255), (255, 255, 255, 255), (255, 105, 97, 255)).save(os.path.join(OUT, "AppIcon-Dark.png"))
# Tinted: grayscale on black; the system tints it
draw((0, 0, 0, 255), (60, 60, 60, 255), (255, 255, 255, 255), (200, 200, 200, 255)).convert("L").save(os.path.join(OUT, "AppIcon-Tinted.png"))
