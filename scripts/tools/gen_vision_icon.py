"""Generate upgrade_vision.png in the same chunky pixel style as other upgrade icons."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "upgrades" / "upgrade_vision.png"
SIZE = 512
OUTLINE = (24, 18, 42, 255)
BG_OUTER = (36, 88, 168, 255)
BG_INNER = (64, 140, 228, 255)
SCLERA = (244, 248, 255, 255)
IRIS_A = (56, 196, 240, 255)
IRIS_B = (32, 148, 210, 255)
PUPIL = (28, 24, 48, 255)
HIGHLIGHT = (255, 255, 255, 230)
LASH = (34, 28, 52, 255)
RAY = (120, 210, 255, 200)


def stroke_ellipse(draw: ImageDraw.ImageDraw, box: list[int], fill, width: int) -> None:
	draw.ellipse(box, fill=OUTLINE)
	inner = [box[0] + width, box[1] + width, box[2] - width, box[3] - width]
	draw.ellipse(inner, fill=fill)


def stroke_polygon(draw: ImageDraw.ImageDraw, pts: list[tuple[int, int]], fill, width: int) -> None:
	draw.polygon(pts, fill=OUTLINE)
	# shrink polygon roughly by offset - for eye shape use layered ellipses instead
	draw.polygon(pts, fill=fill)


def main() -> None:
	img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)

	m = 52
	draw.rounded_rectangle([m, m, SIZE - m, SIZE - m], radius=72, fill=OUTLINE)
	draw.rounded_rectangle([m + 10, m + 10, SIZE - m - 10, SIZE - m - 10], radius=64, fill=BG_OUTER)
	draw.rounded_rectangle([m + 22, m + 22, SIZE - m - 22, SIZE - m - 22], radius=56, fill=BG_INNER)

	cx, cy = SIZE // 2, SIZE // 2 + 8

	# Vision rays
	for i in range(8):
		angle = i * 45 + 10
		import math

		rad = math.radians(angle)
		x1 = cx + int(math.cos(rad) * 118)
		y1 = cy + int(math.sin(rad) * 118)
		x2 = cx + int(math.cos(rad) * 168)
		y2 = cy + int(math.sin(rad) * 168)
		draw.line([x1, y1, x2, y2], fill=OUTLINE, width=14)
		draw.line([x1, y1, x2, y2], fill=RAY, width=8)

	# Lashes
	for lx, ly, lw, lh in [
		(cx - 92, cy - 98, 18, 34),
		(cx - 38, cy - 112, 18, 40),
		(cx + 20, cy - 112, 18, 40),
		(cx + 74, cy - 98, 18, 34),
	]:
		draw.rounded_rectangle([lx, ly, lx + lw, ly + lh], radius=6, fill=LASH)

	# Eye almond
	eye_box = [cx - 132, cy - 72, cx + 132, cy + 72]
	stroke_ellipse(draw, eye_box, SCLERA, 12)

	# Iris
	iris_box = [cx - 58, cy - 58, cx + 58, cy + 58]
	stroke_ellipse(draw, iris_box, IRIS_A, 10)
	draw.ellipse([cx - 48, cy - 58, cx + 8, cy + 48], fill=IRIS_B)
	draw.ellipse([cx - 8, cy - 58, cx + 48, cy + 48], fill=IRIS_A)

	# Pupil
	stroke_ellipse(draw, [cx - 24, cy - 24, cx + 24, cy + 24], PUPIL, 6)

	# Highlight
	draw.ellipse([cx - 16, cy - 20, cx + 4, cy - 4], fill=HIGHLIGHT)

	img = img.resize((512, 512), Image.Resampling.NEAREST)
	OUT.parent.mkdir(parents=True, exist_ok=True)
	img.save(OUT)
	print("saved", OUT)


if __name__ == "__main__":
	main()
