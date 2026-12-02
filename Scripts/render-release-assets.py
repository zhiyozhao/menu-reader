#!/usr/bin/env python3
"""Render public, synthetic MenuReader documentation assets at 2x."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/assets"
OUT.mkdir(parents=True, exist_ok=True)
FONT = "/System/Library/Fonts/Supplemental/Arial Unicode.ttf"


def text_font(size):
    return ImageFont.truetype(FONT, size)


def render_icon():
    image = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((28, 28, 484, 484), radius=112, fill="#2878d0")
    draw.rounded_rectangle((112, 128, 256, 360), radius=18, fill="#f4f8ff")
    draw.rounded_rectangle((256, 128, 400, 360), radius=18, fill="#ffffff")
    draw.line((256, 128, 256, 380), fill="#d2e4fa", width=8)
    draw.line((134, 174, 224, 174), fill="#8fb4df", width=12)
    draw.line((288, 174, 366, 174), fill="#8fb4df", width=12)
    draw.line((134, 214, 224, 214), fill="#8fb4df", width=12)
    draw.line((288, 214, 366, 214), fill="#8fb4df", width=12)
    draw.line((134, 254, 224, 254), fill="#8fb4df", width=12)
    draw.line((288, 254, 366, 254), fill="#8fb4df", width=12)
    draw.line((134, 294, 224, 294), fill="#8fb4df", width=12)
    draw.line((288, 294, 366, 294), fill="#8fb4df", width=12)
    image.save(OUT / "icon.png")


def render_menu_bar():
    width, height = 1440, 360
    image = Image.new("RGB", (width, height), "#d5d5d5")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, width, 44), fill="#f7f7f7")
    draw.text((32, 10), "Pages   File   Edit   View", font=text_font(23), fill="#30343a")
    draw.text((1195, 10), "100%   Mon 10:28", font=text_font(23), fill="#30343a")
    sample = "It is raining at the old station."
    bounds = draw.textbbox((0, 0), sample, font=text_font(27))
    x = (width - (bounds[2] - bounds[0])) / 2
    draw.text((x, 7), sample, font=text_font(27), fill="#30343a")
    image.save(OUT / "menu-bar-center@2x.png")


if __name__ == "__main__":
    render_icon()
    render_menu_bar()
    print(f"Rendered documentation assets in {OUT}")
