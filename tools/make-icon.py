#!/usr/bin/env python3
"""Draw the app icon (light, dark and tinted) and the website's copies of it.

One round glass control, as in Control Center, with a date on it, drawn with LINE Seed JP Bold
like the date symbols.
Usage: python3 tools/make-icon.py  (needs Pillow and NumPy)
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FONT = os.path.join(ROOT, "Resources/Fonts/LINESeedJP-Bold.ttf")
OUT = os.path.join(ROOT, "Apps/Datepeek/Assets.xcassets/AppIcon.appiconset")
SITE = os.path.join(ROOT, "website")
SIZE = 1024
CENTER = SIZE / 2
RADIUS = 384          # of the glass control
RIM = 11              # width of its bright edge
WEEKDAY, DAY = "TUE", "22"  # English reads in every language; one icon serves them all
WEEKDAY_HEIGHT, DAY_HEIGHT, GAP = 120, 250, 56

Y, X = np.mgrid[0:SIZE, 0:SIZE] + 0.5
DISTANCE = np.hypot(X - CENTER, Y - CENTER)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def blend(img, color, alpha):
    """Lay a color over the image; alpha is a number or a SIZE x SIZE array from 0 to 1."""
    a = np.broadcast_to(alpha, (SIZE, SIZE))[..., None]
    return img * (1 - a) + np.array(color, float) * a


def diagonal(stops):
    """A gradient from the top left corner to the bottom right one."""
    t = (X + Y) / (2 * SIZE)
    at, colors = [s[0] for s in stops], np.array([s[1] for s in stops], float)
    return np.stack([np.interp(t, at, colors[:, i]) for i in range(3)], axis=-1)


def glow(img, x, y, radius, color, strength):
    return blend(img, color, strength * smooth(1 - np.hypot(X - x, Y - y) / radius))


def glyphs(text, height, middle):
    """Coverage of the text, its ink exactly `height` tall and centered on (CENTER, middle)."""
    font = ImageFont.truetype(FONT, 1000)
    l, t, r, b = font.getbbox(text)
    big = Image.new("L", (r - l, b - t), 0)
    ImageDraw.Draw(big).text((-l, -t), text, font=font, fill=255)
    big = big.crop(big.getbbox())
    small = big.resize((round(big.width * height / big.height), height), Image.LANCZOS)
    mask = Image.new("L", (SIZE, SIZE), 0)
    mask.paste(small, (round(CENTER - small.width / 2), round(middle - height / 2)))
    return np.asarray(mask) / 255


def draw(img, fill, rim, shadow, ink=(255, 255, 255)):
    disc = np.clip(RADIUS - DISTANCE + 0.5, 0, 1)
    # A soft shadow under the control lifts it off the background
    under = np.hypot(X - CENTER, Y - CENTER - 22)
    img = blend(img, (0, 0, 0), shadow * smooth((RADIUS + 70 - under) / 140) * (1 - disc))
    # The glass is a little brighter toward the top
    img = blend(img, (255, 255, 255), disc * fill * (1.3 - 0.6 * Y / SIZE))
    # The rim catches the light at the top left and bottom right
    ring = disc * np.clip(DISTANCE - (RADIUS - RIM) + 0.5, 0, 1)
    along = ((X - CENTER) + (Y - CENTER)) / (np.maximum(DISTANCE, 1) * 2 ** 0.5)
    img = blend(img, (255, 255, 255), ring * rim * (0.3 + 0.7 * along ** 2))
    top = CENTER - (WEEKDAY_HEIGHT + GAP + DAY_HEIGHT) / 2
    img = blend(img, ink, glyphs(WEEKDAY, WEEKDAY_HEIGHT, top + WEEKDAY_HEIGHT / 2))
    img = blend(img, ink, glyphs(DAY, DAY_HEIGHT, top + WEEKDAY_HEIGHT + GAP + DAY_HEIGHT / 2))
    return Image.fromarray(np.clip(img + 0.5, 0, 255).astype(np.uint8))


light = diagonal([(0, (78, 128, 250)), (0.5, (112, 76, 214)), (1, (222, 84, 140))])
light = glow(light, 130, 90, 720, (130, 205, 255), 0.75)
light = glow(light, 980, 960, 620, (255, 172, 104), 0.8)

dark = diagonal([(0, (30, 40, 82)), (0.5, (34, 24, 66)), (1, (58, 24, 46))])
dark = glow(dark, 130, 90, 720, (52, 92, 140), 0.6)
dark = glow(dark, 980, 960, 620, (120, 66, 44), 0.6)

os.makedirs(OUT, exist_ok=True)
icon = draw(light, fill=0.24, rim=0.95, shadow=0.22)
icon.save(os.path.join(OUT, "AppIcon.png"))
draw(dark, fill=0.15, rim=0.7, shadow=0.35).save(os.path.join(OUT, "AppIcon-Dark.png"))
# Tinted: grayscale on black; the system tints it
draw(np.zeros((SIZE, SIZE, 3)), fill=0.24, rim=0.7, shadow=0).convert("L").save(os.path.join(OUT, "AppIcon-Tinted.png"))
for name, side in (("icon.png", 192), ("apple-touch-icon.png", 180)):
    icon.resize((side, side), Image.LANCZOS).save(os.path.join(SITE, name))
