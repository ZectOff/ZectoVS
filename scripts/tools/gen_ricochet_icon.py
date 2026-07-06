"""Apply user ricochet reference (yellow explosion warning sign) to upgrade icon."""
from __future__ import annotations

import shutil
from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "assets" / "sprites"
REF = SPRITES / "refs" / "ricochet_ref.png"
CURSOR_REF = Path(
    r"C:\Users\ilyak\.cursor\projects\d-Git-clones-MyNewGame\assets"
    r"\c__Users_ilyak_AppData_Roaming_Cursor_User_workspaceStorage_"
    r"a21a6934f80d2ad90a0f82ba6608e4e6_images_Riko2-c616739b-"
    r"7c25-4315-a8c1-f91c1ce81075.png"
)
SIZE = 512


def _ensure_reference() -> Path:
    REF.parent.mkdir(parents=True, exist_ok=True)
    if not REF.exists():
        if not CURSOR_REF.exists():
            raise FileNotFoundError(f"Missing ricochet reference: {REF}")
        shutil.copy2(CURSOR_REF, REF)
    return REF


def _remove_outer_black(img: Image.Image, threshold: int = 36) -> Image.Image:
    """Remove only the outer black matte; keep black details inside the sign."""
    rgba = img.convert("RGBA")
    pixels = rgba.load()
    w, h = rgba.size
    visited: set[tuple[int, int]] = set()
    queue: deque[tuple[int, int]] = deque()

    def is_bg(x: int, y: int) -> bool:
        r, g, b, _a = pixels[x, y]
        return r <= threshold and g <= threshold and b <= threshold

    for x in range(w):
        if is_bg(x, 0):
            queue.append((x, 0))
        if is_bg(x, h - 1):
            queue.append((x, h - 1))
    for y in range(h):
        if is_bg(0, y):
            queue.append((0, y))
        if is_bg(w - 1, y):
            queue.append((w - 1, y))

    while queue:
        x, y = queue.popleft()
        if (x, y) in visited:
            continue
        if not is_bg(x, y):
            continue
        visited.add((x, y))
        pixels[x, y] = (0, 0, 0, 0)
        if x > 0:
            queue.append((x - 1, y))
        if x < w - 1:
            queue.append((x + 1, y))
        if y > 0:
            queue.append((x, y - 1))
        if y < h - 1:
            queue.append((x, y + 1))

    return rgba


def build_ricochet_icon() -> None:
    source = _ensure_reference()
    img = Image.open(source).convert("RGBA")
    if img.size != (SIZE, SIZE):
        img = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    img = _remove_outer_black(img)

    (SPRITES / "upgrades").mkdir(parents=True, exist_ok=True)
    (SPRITES / "icons").mkdir(parents=True, exist_ok=True)
    img.save(SPRITES / "upgrades" / "upgrade_ricochet.png")
    img.save(SPRITES / "icons" / "ricochet.png")
    print("saved upgrade_ricochet.png from user reference")


if __name__ == "__main__":
    build_ricochet_icon()
