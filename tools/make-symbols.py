#!/usr/bin/env python3
"""Write the custom SF Symbols that show a day of the month and its weekday.

Control Center shows only a control's symbol at its smallest size, so the date has to be
drawn into the symbol itself. One symbol per (day, weekday, language): 31 x 7 x 2.

Usage: python3 tools/make-symbols.py  (needs fontTools: pip install fonttools)
Writes Resources/DateSymbols.xcassets. The outlines come from LINE Seed JP Bold.
"""
import json
import os
import shutil
import sys

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FONT = os.path.join(ROOT, "Resources/Fonts/LINESeedJP-Bold.ttf")
OUT = os.path.join(ROOT, "Resources/DateSymbols.xcassets")

WEEKDAYS = {
    # Calendar.weekday order: 1 = Sunday
    "ja": ["日", "月", "火", "水", "木", "金", "土"],
    "en": ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"],
}

# Template geometry (SF Symbols template v3.0, the layout SwiftDraw writes).
# Small: cap line y=76, baseline y=146. The symbol is centred on the middle of the cap height.
CAPLINE, BASELINE = 76.0, 146.0
MIDDLE = (CAPLINE + BASELINE) / 2
NUMBER_HEIGHT = 50.0   # height of the digits
WEEKDAY_HEIGHT = {"ja": 36.0, "en": 24.0}  # height of the weekday's ink
GAP = 12.0             # between the weekday and the day; 6 looked stuck together on a device
PAD = 2.0              # space between the ink and the margins
MARGIN_LEFT = {"Ultralight": 221.0, "Regular": 421.0, "Black": 621.0}


class Glyphs:
    def __init__(self, path):
        self.font = TTFont(path)
        self.cmap = self.font.getBestCmap()
        self.glyphset = self.font.getGlyphSet()
        self.hmtx = self.font["hmtx"]

    def ink(self, text):
        """Bounds (xmin, ymin, xmax, ymax) of the text's ink in font units, y up."""
        from fontTools.pens.boundsPen import BoundsPen
        x = 0
        box = None
        for ch in text:
            name = self.cmap[ord(ch)]
            pen = BoundsPen(self.glyphset)
            self.glyphset[name].draw(TransformPen(pen, (1, 0, 0, 1, x, 0)))
            if pen.bounds:
                b = pen.bounds
                box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
            x += self.hmtx[name][0]
        return box

    def path(self, text, scale, dx, dy):
        """SVG path data of the text: font units scaled by `scale`, y flipped, then moved by (dx, dy)."""
        pen = SVGPathPen(self.glyphset, ntos=lambda v: ("%.2f" % v).rstrip("0").rstrip("."))
        x = 0
        for ch in text:
            name = self.cmap[ord(ch)]
            self.glyphset[name].draw(TransformPen(pen, (scale, 0, 0, -scale, dx + x * scale, dy)))
            x += self.hmtx[name][0]
        return pen.getCommands()


def symbol_svg(glyphs, day, weekday, lang):
    number = str(day)
    label = WEEKDAYS[lang][weekday - 1]

    nb = glyphs.ink(number)
    ns = NUMBER_HEIGHT / (nb[3] - nb[1])
    wb = glyphs.ink(label)
    ws = WEEKDAY_HEIGHT[lang] / (wb[3] - wb[1])

    total = WEEKDAY_HEIGHT[lang] + GAP + NUMBER_HEIGHT
    top = MIDDLE - total / 2
    n_width = (nb[2] - nb[0]) * ns
    w_width = (wb[2] - wb[0]) * ws
    width = max(n_width, w_width)

    def layout(left):
        # Weekday on top, the day below; both centred. Font y-up bounds are flipped into the template's y-down
        wx = left + PAD + (width - w_width) / 2 - wb[0] * ws
        wy = top + wb[3] * ws
        nx = left + PAD + (width - n_width) / 2 - nb[0] * ns
        ny = top + WEEKDAY_HEIGHT[lang] + GAP + nb[3] * ns
        return glyphs.path(label, ws, wx, wy) + " " + glyphs.path(number, ns, nx, ny)

    guides, symbols = [], []
    for kind, left in MARGIN_LEFT.items():
        right = left + width + PAD * 2
        guides.append(f'    <path id="left-margin-{kind}-S" d="M{left:g},56 l0,110"/>')
        guides.append(f'    <path id="right-margin-{kind}-S" d="M{right:.2f},56 l0,110"/>')
        # The same outlines in every weight: text drawn into a symbol has no lighter or heavier cut
        symbols.append(f'  <g id="{kind}-S">\n    <path d="{layout(left)}"/>\n  </g>')

    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg width="800" height="600" version="1.1" xmlns="http://www.w3.org/2000/svg">
 <g id="Notes">
  <text id="template-version" x="785" y="575" text-anchor="end">Template v.3.0</text>
 </g>
 <g id="Guides" stroke="rgb(39,170,225)" stroke-width="0.5px">
  <path id="Capline-S" d="M18,{CAPLINE:g} l800,0"/>
  <path id="H-reference" d="M85,145.755 L87.685,145.755 L113.369,79.287 L114.052002,79.287 L114.052002,76 L112.148,76 L85,145.755 Z M95.693,121.536 L130.996,121.536 L130.263,119.313 L96.474,119.313 L95.693,121.536 Z M139.14999,145.755 L141.787,145.755 L114.638,76 L113.466,76 L113.466,79.287 L139.14999,145.755 Z" stroke="none"/>
  <path id="Baseline-S" d="M18,{BASELINE:g} l800,0"/>
{chr(10).join(guides)}
  <path id="Capline-M" d="M18,276 l800,0"/>
  <path id="Baseline-M" d="M18,346 l800,0"/>
  <path id="Capline-L" d="M18,476 l800,0"/>
  <path id="Baseline-L" d="M18,546 l800,0"/>
 </g>
 <g id="Symbols">
{chr(10).join(symbols)}
 </g>
</svg>
"""


def symbol_name(day, weekday, lang):
    # Must match DayInfo.symbolName in Sources/Shared/DayInfo.swift
    return f"date.{day}.{weekday}.{lang}"


def main():
    glyphs = Glyphs(FONT)
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT)
    with open(os.path.join(OUT, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
    count = 0
    for lang in WEEKDAYS:
        for weekday in range(1, 8):
            for day in range(1, 32):
                name = symbol_name(day, weekday, lang)
                d = os.path.join(OUT, name + ".symbolset")
                os.makedirs(d)
                with open(os.path.join(d, name + ".svg"), "w") as f:
                    f.write(symbol_svg(glyphs, day, weekday, lang))
                with open(os.path.join(d, "Contents.json"), "w") as f:
                    json.dump({
                        "info": {"author": "xcode", "version": 1},
                        "symbols": [{"filename": name + ".svg", "idiom": "universal"}],
                    }, f, indent=2)
                count += 1
    print(f"{count} symbols in {os.path.relpath(OUT, ROOT)}", file=sys.stderr)


if __name__ == "__main__":
    main()
