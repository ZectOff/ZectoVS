from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "upgrades"
root.mkdir(parents=True, exist_ok=True)


def save(name: str, img: Image.Image) -> None:
    img.save(root / name)
    print("saved", name)


def blank(size: int = 48) -> Image.Image:
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


# Attack speed — use assets/sprites/upgrades/upgrade_attack_speed.png (Skorostrel_bullet icon)

# HP — use assets/sprites/upgrades/upgrade_hp.png (colored icon, not generated here)

# Projectiles — use assets/sprites/upgrades/upgrade_projectiles.png (Bullets icon)

# Speed — use assets/sprites/upgrades/upgrade_speed.png (colored icon, not generated here)

# Pickup range — use assets/sprites/upgrades/upgrade_pickup.png (colored icon, not generated here)

# Projectile speed — use assets/sprites/upgrades/upgrade_projectile_speed.png (Speed_bullet icon)

# Damage — use assets/sprites/upgrades/upgrade_damage.png (Damage_bullet icon)

print("done")
