"""Restore colored UI icons and regenerate ricochet upgrade icon."""
from __future__ import annotations

import importlib.util
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "assets" / "sprites"


def restore_heart_star() -> None:
    heart = SPRITES / "icons" / "heart.png"
    star = SPRITES / "icons" / "star.png"
    if not heart.exists() or not star.exists():
        raise FileNotFoundError("Missing icons/heart.png or icons/star.png")
    shutil.copy2(heart, SPRITES / "ui_heart.png")
    shutil.copy2(star, SPRITES / "ui_star.png")
    shutil.copy2(heart, SPRITES / "upgrades" / "upgrade_hp.png")
    print("restored ui_heart.png, ui_star.png, upgrade_hp.png")


def build_ricochet_icon() -> None:
    path = Path(__file__).resolve().parent / "gen_ricochet_icon.py"
    spec = importlib.util.spec_from_file_location("gen_ricochet_icon", path)
    if spec is None or spec.loader is None:
        raise RuntimeError("Failed to load gen_ricochet_icon.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    module.build_ricochet_icon()


def main() -> None:
    restore_heart_star()
    build_ricochet_icon()


if __name__ == "__main__":
    main()
