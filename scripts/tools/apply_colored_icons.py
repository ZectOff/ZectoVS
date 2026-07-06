"""Copy colored reference PNGs into game sprite paths."""
from __future__ import annotations

import glob
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CURSOR_ASSETS = Path(
    r"C:\Users\ilyak\.cursor\projects\d-Git-clones-MyNewGame\assets"
)
SPRITES = ROOT / "assets" / "sprites"

ICON_SOURCES = {
    "heart": "*free-icon-heart-753252*",
    "magnet": "*free-icon-magnet-4710126*",
    "speed": "*free-icon-run-8288122*",
    "star": "*free-icon-star-7269753*",
    "damage": "*Damage_bullet*",
    "projectile_speed": "*Speed_bullet*",
    "attack_speed": "*Skorostrel_bullet*",
}

DESTINATIONS = {
    "heart": [
        SPRITES / "ui_heart.png",
        SPRITES / "upgrades" / "upgrade_hp.png",
        SPRITES / "icons" / "heart.png",
    ],
    "magnet": [
        SPRITES / "upgrades" / "upgrade_pickup.png",
        SPRITES / "icons" / "magnet.png",
    ],
    "speed": [
        SPRITES / "upgrades" / "upgrade_speed.png",
        SPRITES / "icons" / "speed_player.png",
    ],
    "star": [
        SPRITES / "ui_star.png",
        SPRITES / "icons" / "star.png",
    ],
    "damage": [
        SPRITES / "upgrades" / "upgrade_damage.png",
        SPRITES / "icons" / "damage_bullet.png",
    ],
    "projectile_speed": [
        SPRITES / "upgrades" / "upgrade_projectile_speed.png",
        SPRITES / "icons" / "speed_bullet.png",
    ],
    "attack_speed": [
        SPRITES / "upgrades" / "upgrade_attack_speed.png",
        SPRITES / "icons" / "skorostrel_bullet.png",
    ],
}


def _find_source(pattern: str) -> Path:
    matches = sorted(glob.glob(str(CURSOR_ASSETS / pattern)))
    if not matches:
        raise FileNotFoundError(f"Missing source icon: {pattern}")
    return Path(matches[0])


def main() -> None:
    (SPRITES / "icons").mkdir(parents=True, exist_ok=True)
    (SPRITES / "upgrades").mkdir(parents=True, exist_ok=True)

    for key, pattern in ICON_SOURCES.items():
        source = _find_source(pattern)
        for dest in DESTINATIONS[key]:
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, dest)
            print(f"copied {source.name} -> {dest.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
