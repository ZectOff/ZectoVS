"""Import heroine idle + directional walk frames from user reference images."""
from __future__ import annotations

import shutil
from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "heroine"
SPRITES = ROOT / "assets" / "sprites"
REFS = ROOT / "assets" / "sprites" / "refs"
CURSOR = Path(
    r"C:\Users\ilyak\.cursor\projects\d-Git-clones-MyNewGame\assets"
)
FRAME_W = 112
FRAME_H = 128
WALK_COLS = 4
WHITE_CUTOFF = 248

IDLE_SRC = (
    "c__Users_ilyak_AppData_Roaming_Cursor_User_workspaceStorage_"
    "a21a6934f80d2ad90a0f82ba6608e4e6_images_pixel_art_Generate_a_2D_anime_"
    "-9b9eb36f-effb-470e-ac41-979bd052888d.png"
)
WALK_SIDE_SRC = (
    "c__Users_ilyak_AppData_Roaming_Cursor_User_workspaceStorage_"
    "a21a6934f80d2ad90a0f82ba6608e4e6_images_1783162443ad99-"
    "0765750e-4774-4dd5-8066-c39e180ce3c1.png"
)


def _find_source(name: str) -> Path:
    local = REFS / name
    if local.exists():
        return local
    cursor = CURSOR / name
    if cursor.exists():
        REFS.mkdir(parents=True, exist_ok=True)
        shutil.copy2(cursor, local)
        return local
    raise FileNotFoundError(name)


def _is_white(r: int, g: int, b: int, cutoff: int = WHITE_CUTOFF) -> bool:
    return r >= cutoff and g >= cutoff and b >= cutoff


def _strip_white(img: Image.Image) -> Image.Image:
    """Remove outer white matte and enclosed white holes (legs gap, etc.)."""
    rgba = img.convert("RGBA")
    pixels = rgba.load()
    w, h = rgba.size
    visited: set[tuple[int, int]] = set()
    queue: deque[tuple[int, int]] = deque()

    for x in range(w):
        if _is_white(*pixels[x, 0][:3]):
            queue.append((x,  0))
        if _is_white(*pixels[x, h - 1][:3]):
            queue.append((x, h - 1))
    for y in range(h):
        if _is_white(*pixels[0, y][:3]):
            queue.append((0, y))
        if _is_white(*pixels[w - 1, y][:3]):
            queue.append((w - 1, y))

    while queue:
        x, y = queue.popleft()
        if (x, y) in visited:
            continue
        r, g, b, _a = pixels[x, y]
        if not _is_white(r, g, b):
            continue
        visited.add((x, y))
        pixels[x, y] = (r, g, b, 0)
        if x > 0:
            queue.append((x - 1, y))
        if x < w - 1:
            queue.append((x + 1, y))
        if y > 0:
            queue.append((x, y - 1))
        if y < h - 1:
            queue.append((x, y + 1))

    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a > 0 and _is_white(r, g, b):
                pixels[x, y] = (r, g, b, 0)
    return rgba


def _clean_feet_artifacts(img: Image.Image) -> Image.Image:
    """Remove light gray ground remnants under boots (shows as white on shadow)."""
    rgba = img.convert("RGBA")
    pixels = rgba.load()
    w, h = rgba.size
    foot_zone = int(h * 0.72)
    for y in range(foot_zone, h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a < 20:
                continue
            if _is_white(r, g, b):
                pixels[x, y] = (r, g, b, 0)
                continue
            luminance = (r + g + b) / 3.0
            saturation = max(r, g, b) - min(r, g, b)
            if luminance > 100 and saturation < 40:
                pixels[x, y] = (r, g, b, 0)
    return rgba


def _fit_canvas(img: Image.Image, width: int, height: int) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return Image.new("RGBA", (width, height), (0, 0, 0, 0))
    cropped = img.crop(bbox)
    cw, ch = cropped.size
    scale = min((width - 8) / cw, (height - 6) / ch)
    nw, nh = max(1, int(cw * scale)), max(1, int(ch * scale))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    ox = (width - nw) // 2
    oy = height - nh - 4
    canvas.paste(resized, (ox, oy), resized)
    return _clean_feet_artifacts(_strip_white(canvas))


def _slice_directional_walk(sheet: Image.Image) -> tuple[list[Image.Image], list[Image.Image]]:
    """Top row = walk right. Left walk = mirrored right frames (stable facing)."""
    w, h = sheet.size
    cell_w = w // WALK_COLS
    cell_h = h // 2
    right: list[Image.Image] = []
    left: list[Image.Image] = []
    for col in range(WALK_COLS):
        right_cell = sheet.crop((col * cell_w, 0, (col + 1) * cell_w, cell_h))
        right_frame = _fit_canvas(_strip_white(right_cell), FRAME_W, FRAME_H)
        right.append(right_frame)
        left.append(right_frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT))
    return right, left


def _save_shadow() -> None:
    w, h = 88, 18
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cx, cy = w / 2.0, h / 2.0 + 1.0
    rx, ry = w * 0.46, h * 0.44
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            dist_sq = dx * dx + dy * dy
            if dist_sq > 1.0:
                continue
            dist = dist_sq ** 0.5
            alpha = int(155 * (1.0 - dist) ** 1.8)
            if alpha > 0:
                shadow.putpixel((x, y), (0, 0, 0, alpha))
    shadow.save(SPRITES / "char_shadow.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    idle_src = _find_source(IDLE_SRC)
    walk_src = _find_source(WALK_SIDE_SRC)

    idle = _fit_canvas(_strip_white(Image.open(idle_src)), FRAME_W, FRAME_H)
    idle.save(OUT / "heroine_idle.png")

    right_frames, left_frames = _slice_directional_walk(Image.open(walk_src))
    for i, frame in enumerate(right_frames):
        frame.save(OUT / f"heroine_walk_right_{i}.png")
    for i, frame in enumerate(left_frames):
        frame.save(OUT / f"heroine_walk_left_{i}.png")

    _save_shadow()
    print(f"saved idle + {len(right_frames)} right + {len(left_frames)} left walk frames + shadow")


if __name__ == "__main__":
    main()
