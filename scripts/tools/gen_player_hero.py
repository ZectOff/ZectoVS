"""Generate detailed pixel-art sprites for the heroine gunslinger."""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2] / "assets" / "sprites"
root.mkdir(parents=True, exist_ok=True)

REF_PORTRAIT = root / "ref_heroine_portrait.png"
# Crop from reference portrait — full face, no hand
HEAD_CROP = (168, 42, 518, 455)
HEAD_SIZE = (52, 46)
HEAD_POS = (30, 5)
PIGTAIL_SIZE = (20, 54)
BG_KEY = (190, 178, 214)
BG_TOL = 26
BG_FRINGE = 16

_ref_rgba: Image.Image | None = None

PW, PH = 112, 128
CX = PW // 2
# Chest pivot for arm rotation (must match player_visual.gd CHEST_PIVOT_Y)
CHEST_Y = 62
# Shoulder anchors — on dress line, not neck
SH_L = (34, 58)
SH_R = (78, 58)


def save(name: str, img: Image.Image) -> None:
    img.save(root / name)
    print("saved", name)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


# Palette
SKIN = (255, 232, 218, 255)
SKIN_M = (248, 208, 188, 255)
SKIN_S = (225, 178, 158, 255)
SKIN_SHADOW = (205, 158, 138, 255)
HAIR_D = (58, 8, 26, 255)
HAIR_M = (102, 18, 38, 255)
HAIR_L = (142, 32, 52, 255)
HAIR_HI = (172, 52, 72, 255)
EYE_W = (252, 252, 255, 255)
EYE_I = (72, 38, 98, 255)
EYE_I2 = (118, 72, 148, 255)
EYE_P = (28, 12, 42, 255)
EYE_H = (255, 255, 255, 255)
EYE_H2 = (200, 180, 220, 180)
LASH = (48, 18, 38, 255)
BROW = (88, 32, 48, 255)
LIP = (210, 92, 108, 255)
LIP_D = (168, 68, 82, 255)
BLUSH = (240, 140, 140, 80)
DRESS_D = (102, 16, 36, 255)
DRESS_M = (142, 26, 48, 255)
DRESS_L = (178, 44, 62, 255)
DRESS_HI = (212, 68, 82, 255)
CORSET = (68, 8, 24, 255)
LACE = (255, 246, 240, 255)
GLOVE = (52, 32, 68, 255)
GLOVE_L = (82, 58, 98, 255)
GLOVE_H = (108, 82, 122, 255)
CLOAK_OUT = (28, 26, 36, 255)
CLOAK_M = (48, 42, 56, 255)
CLOAK_L = (68, 60, 76, 255)
CLOAK_IN = (112, 26, 44, 255)
CLOAK_IN_L = (142, 40, 58, 255)
BOOT_D = (36, 24, 20, 255)
BOOT_M = (58, 38, 28, 255)
P_SLIDE_T = (168, 170, 178, 255)
P_SLIDE = (112, 114, 122, 255)
P_SLIDE_D = (72, 74, 82, 255)
P_GRIP = (52, 52, 60, 255)
P_GRIP_D = (32, 32, 38, 255)
P_BLACK = (14, 14, 18, 255)
OUTLINE = (14, 8, 16, 255)


def layer(name: str, w: int, h: int, draw_fn) -> None:
    img = canvas(w, h)
    draw_fn(ImageDraw.Draw(img))
    save(name, img)


def image_layer(name: str, w: int, h: int, compose_fn) -> None:
    img = canvas(w, h)
    compose_fn(img)
    save(name, img)


def load_reference_rgba() -> Image.Image:
    global _ref_rgba
    if _ref_rgba is None:
        ref = Image.open(REF_PORTRAIT).convert("RGBA")
        px = ref.load()
        for y in range(ref.height):
            for x in range(ref.width):
                r, g, b, a = px[x, y]
                if _is_bg_pixel(r, g, b):
                    px[x, y] = (0, 0, 0, 0)
        _ref_rgba = ref
    return _ref_rgba


def _color_dist(r: int, g: int, b: int, key: tuple[int, int, int]) -> float:
    return ((r - key[0]) ** 2 + (g - key[1]) ** 2 + (b - key[2]) ** 2) ** 0.5


def _is_bg_pixel(r: int, g: int, b: int) -> bool:
    if _color_dist(r, g, b, BG_KEY) < BG_TOL + BG_FRINGE:
        return True
    # Lavender JPEG halo (not skin/hair)
    if b > r + 18 and g > 165 and r > 145 and b > 195:
        return True
    return False


def clean_keyed_sprite(img: Image.Image) -> Image.Image:
    """Remove fringe halos and stray edge pixels."""
    out = img.copy()
    px = out.load()
    w, h = out.size

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if _is_bg_pixel(r, g, b):
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = (r, g, b, 255)

    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            neighbors = 0
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if dx == 0 and dy == 0:
                        continue
                    if 0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] > 128:
                        neighbors += 1
            if neighbors == 0:
                px[x, y] = (0, 0, 0, 0)

    return out


def get_head_sprite() -> Image.Image:
    ref = load_reference_rgba()
    head = ref.crop(HEAD_CROP).resize(HEAD_SIZE, Image.NEAREST)
    return clean_keyed_sprite(head)


def get_pigtail_sprites() -> tuple[Image.Image, Image.Image]:
    ref = load_reference_rgba()
    left = ref.crop((18, 300, 215, 930)).resize(PIGTAIL_SIZE, Image.NEAREST)
    right = ref.crop((472, 300, 668, 930)).resize(PIGTAIL_SIZE, Image.NEAREST)
    return clean_keyed_sprite(left), clean_keyed_sprite(right)


def oval(d, box, fill, outline=None, inset: int = 1):
    if outline:
        d.ellipse(box, fill=outline)
        d.ellipse([box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset], fill=fill)
    else:
        d.ellipse(box, fill=fill)


def draw_neck(d, cx: int, cy: int) -> None:
    d.polygon([(cx - 4, cy), (cx + 4, cy), (cx + 3, cy + 7), (cx - 3, cy + 7)], fill=SKIN_M, outline=OUTLINE)


def compose_body(img: Image.Image) -> None:
    """Face from reference portrait — pixel-perfect match."""
    head = get_head_sprite()
    img.paste(head, HEAD_POS, head)
    draw_neck(ImageDraw.Draw(img), CX, HEAD_POS[1] + HEAD_SIZE[1] - 2)


def compose_hair_back(img: Image.Image) -> None:
    """Long pigtail strands from reference."""
    left, right = get_pigtail_sprites()
    img.paste(left, (14, 44), left)
    img.paste(right, (80, 44), right)


def draw_single_cloak(d) -> None:
    cx = CX
    d.polygon(
        [(cx - 32, 42), (cx + 32, 42), (cx + 36, 118), (cx, 116), (cx - 36, 118)],
        fill=CLOAK_OUT,
        outline=OUTLINE,
    )
    d.polygon(
        [(cx - 28, 44), (cx + 28, 44), (cx + 30, 108), (cx, 106), (cx - 30, 108)],
        fill=CLOAK_M,
    )
    d.polygon(
        [(cx - 22, 46), (cx + 22, 46), (cx + 24, 88), (cx, 86), (cx - 24, 88)],
        fill=CLOAK_L,
    )
    d.polygon([(cx - 34, 44), (cx - 28, 46), (cx - 30, 98), (cx - 36, 96)], fill=CLOAK_IN)
    d.polygon([(cx + 34, 44), (cx + 28, 46), (cx + 30, 98), (cx + 36, 96)], fill=CLOAK_IN)
    d.line([(cx - 30, 48), (cx - 32, 92)], fill=CLOAK_IN_L, width=2)
    d.line([(cx + 30, 48), (cx + 32, 92)], fill=CLOAK_IN_L, width=2)
    oval(d, [cx + 12, 40, cx + 20, 48], (168, 148, 88, 255), OUTLINE)


def draw_dress_torso(d) -> None:
    cx = CX
    d.polygon([(cx - 22, 48), (cx + 22, 48), (cx + 24, 74), (cx - 24, 74)], fill=DRESS_D, outline=OUTLINE)
    d.polygon([(cx - 18, 50), (cx + 18, 50), (cx + 20, 70), (cx - 20, 70)], fill=DRESS_M)
    d.polygon([(cx - 14, 52), (cx + 14, 52), (cx + 15, 66), (cx - 15, 66)], fill=DRESS_L)
    d.rectangle([cx - 10, 52, cx + 10, 66], fill=CORSET)
    for i in range(6):
        y = 54 + i * 2
        d.ellipse([cx - 1, y, cx + 2, y + 2], fill=LACE)
    # Shoulder zone left open — arms overlay covers with continuous geometry


def draw_legs_frame(d, phase: int) -> None:
    cx = CX
    d.polygon([(cx - 18, 72), (cx + 18, 72), (cx + 20, 92), (cx - 20, 92)], fill=DRESS_D, outline=OUTLINE)
    d.polygon([(cx - 14, 74), (cx + 14, 74), (cx + 16, 88), (cx - 16, 88)], fill=DRESS_M)
    if phase == 0:
        d.rectangle([cx - 11, 88, cx - 3, 110], fill=BOOT_M, outline=OUTLINE)
        d.rectangle([cx + 3, 88, cx + 11, 110], fill=BOOT_M, outline=OUTLINE)
        d.rectangle([cx - 12, 108, cx - 2, 114], fill=BOOT_D)
        d.rectangle([cx + 2, 108, cx + 12, 114], fill=BOOT_D)
    elif phase == 1:
        d.polygon([(cx - 18, 88), (cx - 8, 88), (cx - 10, 112), (cx - 20, 112)], fill=BOOT_M, outline=OUTLINE)
        d.rectangle([cx + 4, 90, cx + 12, 110], fill=BOOT_M, outline=OUTLINE)
    elif phase == 2:
        d.rectangle([cx - 11, 89, cx - 3, 111], fill=BOOT_M, outline=OUTLINE)
        d.rectangle([cx + 3, 89, cx + 11, 111], fill=BOOT_M, outline=OUTLINE)
    else:
        d.rectangle([cx - 11, 90, cx - 3, 110], fill=BOOT_M, outline=OUTLINE)
        d.polygon([(cx + 6, 88), (cx + 18, 88), (cx + 20, 112), (cx + 8, 112)], fill=BOOT_M, outline=OUTLINE)


def draw_pistol(d, ox: int, oy: int) -> None:
    d.rectangle([ox, oy, ox + 26, oy + 5], fill=P_SLIDE, outline=P_BLACK)
    d.rectangle([ox, oy, ox + 26, oy + 2], fill=P_SLIDE_T)
    d.rectangle([ox + 1, oy + 3, ox + 25, oy + 4], fill=P_SLIDE_D)
    for i in range(3):
        d.line([(ox + 2 + i * 2, oy + 3), (ox + 2 + i * 2, oy + 5)], fill=P_BLACK, width=1)
    d.rectangle([ox + 1, oy - 1, ox + 3, oy + 1], fill=P_BLACK)
    d.rectangle([ox + 22, oy - 1, ox + 25, oy + 1], fill=P_BLACK)
    d.polygon([(ox + 7, oy + 5), (ox + 15, oy + 5), (ox + 13, oy + 17), (ox + 5, oy + 17)], fill=P_GRIP, outline=P_BLACK)
    d.rectangle([ox + 6, oy + 7, ox + 12, oy + 15], fill=P_GRIP_D)


def draw_connected_arm(d, shoulder, elbow, hand, gun_origin, right_side: bool = False) -> None:
    sx, sy = shoulder
    ex, ey = elbow
    hx, hy = hand
    # Wide shoulder pad — overlaps dress edge so nothing looks floating
    if right_side:
        d.polygon(
            [(sx + 6, sy - 7), (sx - 4, sy - 6), (sx - 8, sy), (sx - 6, sy + 7), (sx + 8, sy + 6), (sx + 10, sy)],
            fill=GLOVE,
            outline=OUTLINE,
        )
    else:
        d.polygon(
            [(sx - 6, sy - 7), (sx + 4, sy - 6), (sx + 8, sy), (sx + 6, sy + 7), (sx - 8, sy + 6), (sx - 10, sy)],
            fill=GLOVE,
            outline=OUTLINE,
        )
    d.polygon(
        [(sx - 4, sy - 3), (sx + 4, sy - 3), (ex + 2, ey - 2), (ex + 2, ey + 2), (sx - 4, sy + 3)],
        fill=GLOVE_L,
    )
    # Upper arm skin strip
    d.polygon([(sx, sy - 2), (ex, ey - 3), (ex, ey + 1), (sx, sy + 2)], fill=SKIN_M)
    # Forearm + hand + gun
    d.polygon(
        [(ex - 1, ey - 5), (hx + 2, hy - 6), (hx + 10, hy - 1), (hx + 6, hy + 6), (ex - 1, ey + 5)],
        fill=GLOVE,
        outline=OUTLINE,
    )
    d.polygon([(ex, ey - 3), (hx + 3, hy - 4), (hx + 8, hy), (hx + 4, hy + 4), (ex, ey + 2)], fill=GLOVE_H)
    oval(d, [hx, hy - 4, hx + 8, hy + 4], SKIN_M, OUTLINE)
    draw_pistol(d, gun_origin[0], gun_origin[1])


def draw_arms_overlay(d) -> None:
    draw_connected_arm(d, SH_L, (50, 54), (58, 50), (66, 46), False)
    draw_connected_arm(d, SH_R, (62, 62), (68, 60), (74, 56), True)



# --- Generate ---

layer("char_shadow.png", 72, 22, lambda d: d.ellipse([2, 6, 69, 20], fill=(0, 0, 0, 90)))

for i in range(4):
    layer(f"player_legs_{i}.png", PW, PH, lambda d, f=i: draw_legs_frame(d, f))
layer("player_legs.png", PW, PH, lambda d: draw_legs_frame(d, 0))

layer("player_cape.png", PW, PH, draw_single_cloak)
image_layer("player_hair_back.png", PW, PH, compose_hair_back)
layer("player_coat.png", PW, PH, draw_dress_torso)
image_layer("player_body.png", PW, PH, compose_body)
layer("player_arms_forward.png", PW, PH, draw_arms_overlay)
layer("player_arm_left.png", PW, PH, draw_arms_overlay)
layer("player_gun_left.png", PW, PH, draw_arms_overlay)

print("hero sprites done")
