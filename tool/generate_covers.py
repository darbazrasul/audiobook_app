"""Generates the bundled book covers in assets/covers.

The covers are original typographic designs (no artwork from any edition),
so they can ship with the app. Re-run after editing the BOOKS table:

    python3 tool/generate_covers.py

Requires Pillow (pip install pillow).
"""

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
OUT = ROOT / "assets" / "covers"
W, H = 600, 900

BOOKS = [
    # file, title lines, author, background, ink, accent, motif
    ("treasure_island", ["Treasure", "Island"], "Robert Louis Stevenson", "#0F4C5C", "#F4E9D8", "#E9C46A", "sun"),
    ("time_machine", ["The Time", "Machine"], "H. G. Wells", "#1B1F3B", "#EDE6D6", "#C9A227", "clock"),
    ("sherlock_holmes", ["The Adventures", "of Sherlock", "Holmes"], "Arthur Conan Doyle", "#5E1A25", "#F1E3C6", "#D9A441", "lens"),
    ("alice_wonderland", ["Alice's", "Adventures in", "Wonderland"], "Lewis Carroll", "#F2C6C2", "#2D1E2F", "#C0392B", "spiral"),
    ("meditations", ["Meditations"], "Marcus Aurelius", "#D9D3C3", "#26231F", "#9C6644", "sunrise"),
    ("frankenstein", ["Frankenstein"], "Mary Shelley", "#1C2321", "#E6EFE3", "#9BC53D", "bolt"),
    ("pride_prejudice", ["Pride and", "Prejudice"], "Jane Austen", "#344E41", "#F3EFE0", "#E2B4A7", "rings"),
    ("great_expectations", ["Great", "Expectations"], "Charles Dickens", "#2B3A55", "#F4F1DE", "#E0A458", "star"),
]


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def font(name, size):
    return ImageFont.truetype(str(FONTS / name), size)


def draw_motif(draw, kind, cx, cy, r, ink, accent):
    w = 6
    if kind == "sun":
        draw.ellipse([cx - r * 0.55, cy - r * 0.85, cx + r * 0.55, cy + r * 0.25], fill=accent)
        for i in range(5):
            y = cy + r * 0.45 + i * 26
            amp = 10
            pts = [(cx - r + x, y + amp * math.sin(x / 22.0 + i)) for x in range(0, int(2 * r) + 1, 4)]
            draw.line(pts, fill=ink, width=4)
    elif kind == "clock":
        for k, rr in enumerate([r, r * 0.78, r * 0.56]):
            draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=accent if k == 0 else ink, width=w if k == 0 else 3)
        for i in range(60):
            a = math.tau * i / 60
            inner = r * (0.86 if i % 5 == 0 else 0.92)
            draw.line(
                [(cx + inner * math.cos(a), cy + inner * math.sin(a)), (cx + r * 0.97 * math.cos(a), cy + r * 0.97 * math.sin(a))],
                fill=accent,
                width=4 if i % 5 == 0 else 2,
            )
        draw.line([(cx, cy), (cx + r * 0.42 * math.cos(-1.1), cy + r * 0.42 * math.sin(-1.1))], fill=ink, width=8)
        draw.line([(cx, cy), (cx + r * 0.62 * math.cos(-2.6), cy + r * 0.62 * math.sin(-2.6))], fill=accent, width=5)
        draw.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=accent)
    elif kind == "lens":
        lr = r * 0.62
        lx, ly = cx - r * 0.18, cy - r * 0.18
        draw.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], outline=accent, width=14)
        draw.ellipse([lx - lr + 26, ly - lr + 26, lx + lr - 26, ly + lr - 26], outline=ink, width=2)
        a = math.radians(45)
        sx, sy = lx + (lr + 4) * math.cos(a), ly + (lr + 4) * math.sin(a)
        ex, ey = lx + (lr + r * 0.75) * math.cos(a), ly + (lr + r * 0.75) * math.sin(a)
        draw.line([(sx, sy), (ex, ey)], fill=accent, width=26)
    elif kind == "spiral":
        pts = []
        for i in range(0, 900):
            t = i / 900 * 5.2 * math.tau
            rr = r * (i / 900)
            pts.append((cx + rr * math.cos(t), cy + rr * math.sin(t)))
        draw.line(pts, fill=ink, width=5)
        for i, (dx, dy) in enumerate([(-0.8, -0.85), (0.85, -0.6), (-0.9, 0.7), (0.75, 0.85)]):
            sx, sy, s = cx + dx * r, cy + dy * r, 16
            if i % 2 == 0:
                draw.polygon([(sx, sy - s), (sx + s, sy), (sx, sy + s), (sx - s, sy)], fill=accent)
            else:
                draw.ellipse([sx - s * 0.8, sy - s * 0.8, sx + s * 0.8, sy + s * 0.8], fill=accent)
    elif kind == "sunrise":
        horizon = cy + r * 0.35
        draw.pieslice([cx - r * 0.7, horizon - r * 0.7, cx + r * 0.7, horizon + r * 0.7], 180, 360, fill=accent)
        for i in range(9):
            a = math.pi + math.pi * (i + 0.5) / 9
            draw.line(
                [(cx + r * 0.82 * math.cos(a), horizon + r * 0.82 * math.sin(a)), (cx + r * 1.05 * math.cos(a), horizon + r * 1.05 * math.sin(a))],
                fill=ink,
                width=4,
            )
        draw.line([(cx - r * 1.1, horizon), (cx + r * 1.1, horizon)], fill=ink, width=5)
        for i in range(3):
            y = horizon + 24 + i * 22
            half = r * (0.9 - i * 0.25)
            draw.line([(cx - half, y), (cx + half, y)], fill=ink, width=3)
    elif kind == "bolt":
        s = r / 100
        bolt = [(10, -110), (-45, 10), (-5, 10), (-25, 110), (45, -20), (5, -20), (30, -110)]
        draw.polygon([(cx + x * s, cy + y * s) for x, y in bolt], fill=accent)
        for i in range(3):
            rr = r * (0.95 + i * 0.12)
            draw.arc([cx - rr, cy - rr, cx + rr, cy + rr], 200 + i * 8, 250 - i * 6, fill=ink, width=3)
            draw.arc([cx - rr, cy - rr, cx + rr, cy + rr], 20 + i * 8, 70 - i * 6, fill=ink, width=3)
    elif kind == "rings":
        rr = r * 0.55
        draw.ellipse([cx - rr - r * 0.32, cy - rr, cx + rr - r * 0.32, cy + rr], outline=ink, width=7)
        draw.ellipse([cx - rr + r * 0.32, cy - rr, cx + rr + r * 0.32, cy + rr], outline=accent, width=7)
        for i in range(12):
            a = math.tau * i / 12
            px, py = cx + r * 1.0 * math.cos(a), cy + r * 1.0 * math.sin(a)
            draw.ellipse([px - 5, py - 5, px + 5, py + 5], fill=accent if i % 2 else ink)
    elif kind == "star":
        pts = []
        for i in range(16):
            a = -math.pi / 2 + math.tau * i / 16
            rr = r * (0.95 if i % 2 == 0 else 0.32)
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        draw.polygon(pts, fill=accent)
        draw.ellipse([cx - r * 0.12, cy - r * 0.12, cx + r * 0.12, cy + r * 0.12], fill=ink)
        rnd = random.Random(7)
        for _ in range(22):
            a = rnd.random() * math.tau
            d = r * (1.1 + rnd.random() * 0.25)
            px, py = cx + d * math.cos(a), cy + d * math.sin(a)
            s = rnd.choice([2, 3, 4])
            draw.ellipse([px - s, py - s, px + s, py + s], fill=ink)


def centered(draw, text, y, fnt, fill, tracking=0):
    if tracking:
        widths = [draw.textlength(ch, font=fnt) for ch in text]
        total = sum(widths) + tracking * (len(text) - 1)
        x = (W - total) / 2
        for ch, cw in zip(text, widths):
            draw.text((x, y), ch, font=fnt, fill=fill)
            x += cw + tracking
    else:
        tw = draw.textlength(text, font=fnt)
        draw.text(((W - tw) / 2, y), text, font=fnt, fill=fill)


def make_cover(slug, title_lines, author, bg, ink, accent, motif):
    bg_rgb, ink_rgb, accent_rgb = hex_rgb(bg), hex_rgb(ink), hex_rgb(accent)
    img = Image.new("RGB", (W, H), bg_rgb)
    draw = ImageDraw.Draw(img)

    # Frame
    draw.rectangle([28, 28, W - 28, H - 28], outline=ink_rgb, width=2)
    draw.rectangle([38, 38, W - 38, H - 38], outline=accent_rgb, width=1)

    # Author
    centered(draw, author.upper(), 78, font("Literata_500Medium.ttf", 22), ink_rgb, tracking=3)
    draw.line([(W / 2 - 40, 122), (W / 2 + 40, 122)], fill=accent_rgb, width=2)

    # Motif
    draw_motif(draw, motif, W / 2, 330, 150, ink_rgb, accent_rgb)

    # Title block
    band_top = 560
    draw.rectangle([38, band_top, W - 38, H - 38], fill=ink_rgb)
    size = 64 if max(len(t) for t in title_lines) <= 12 else 54
    title_font = font("Literata_700Bold.ttf", size)
    line_h = size + 8
    block_h = line_h * len(title_lines)
    y = band_top + (H - 38 - band_top - block_h) / 2 - 18
    for line in title_lines:
        centered(draw, line, y, title_font, bg_rgb)
        y += line_h
    centered(draw, "A LIBRIVOX RECORDING", H - 92, font("Literata_500Medium.ttf", 15), accent_rgb, tracking=4)

    # Subtle paper grain
    rnd = random.Random(slug)
    noise = Image.new("L", (W, H))
    noise.putdata([128 + int(rnd.gauss(0, 18)) for _ in range(W * H)])
    noise = noise.filter(ImageFilter.GaussianBlur(0.6))
    grain = Image.merge("RGB", (noise, noise, noise))
    img = Image.blend(img, grain, 0.06)

    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / f"{slug}.jpg", quality=88, optimize=True, progressive=True)


if __name__ == "__main__":
    for book in BOOKS:
        make_cover(*book)
        print("wrote", book[0])
