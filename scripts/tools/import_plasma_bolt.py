"""Generate static plasma bolt preview sprite (game uses procedural _draw in projectile.gd)."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "assets" / "sprites"
W, H = 48, 24


def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def _draw_preview() -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    head_x, head_y = 34, 12

    for i in range(5):
        wave = math.sin(i * 1.35) * (1.2 + i * 0.25)
        start_x = head_x - 6 - i * 2
        end_x = start_x - int(9 + i * 2.8)
        y1 = int(head_y + wave)
        y2 = int(head_y + wave * 0.45)
        alpha = int(255 * max(0.12, 0.62 - i * 0.1))
        width = max(1, int(2.8 - i * 0.35))
        draw.line([(start_x, y1), (end_x, y2)], fill=(90, 175, 255, alpha), width=width)

    for radius, color in [
        (10, (30, 90, 230, 70)),
        (8, (64, 140, 255, 140)),
        (6, (115, 190, 255, 210)),
        (4, (210, 235, 255, 235)),
        (2, (255, 255, 255, 250)),
    ]:
        draw.ellipse(
            [head_x - radius, head_y - radius, head_x + radius, head_y + radius],
            fill=color,
        )
    return img


def build_plasma_bolt() -> None:
    img = _draw_preview()
    img.save(SPRITES / "bullet_main.png")
    img.save(SPRITES / "plasma_bolt.png")
    print("saved plasma preview sprites")


if __name__ == "__main__":
    build_plasma_bolt()
