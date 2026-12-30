#!/usr/bin/env python3
"""Draw the 1024x1024 opaque app icon for Compile Errors: The Night Camp."""
import math
import random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon.png"
FONTS = ROOT / "assets" / "fonts"

# Draw at 2x and downsample for clean curves.
S = 2
W = H = 1024 * S


def sc(*vals):
    return [v * S for v in vals]


BG_TOP = (5, 18, 24)
BG_BOT = (16, 45, 42)
img = Image.new("RGB", (W, H), BG_TOP)
d = ImageDraw.Draw(img)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=(
        int(BG_TOP[0] + (BG_BOT[0] - BG_TOP[0]) * t),
        int(BG_TOP[1] + (BG_BOT[1] - BG_TOP[1]) * t),
        int(BG_TOP[2] + (BG_BOT[2] - BG_TOP[2]) * t),
    ))
img = img.convert("RGBA")

# Soft moonlit haze and a warm ground glow near the lower right.
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse(sc(360, 10, 1240, 860), fill=(255, 207, 125, 46))
gd.ellipse(sc(600, 460, 1110, 910), fill=(255, 158, 72, 54))
gd.ellipse(sc(30, 60, 420, 450), fill=(110, 204, 183, 34))
glow = glow.filter(ImageFilter.GaussianBlur(90 * S))
img = Image.alpha_composite(img, glow)
d = ImageDraw.Draw(img)

# Star field in the outer night sky.
rng = random.Random(19)
for _ in range(110):
    x = rng.uniform(36, 988) * S
    y = rng.uniform(30, 740) * S
    r = rng.uniform(1.2, 3.4) * S
    a = rng.randint(70, 190)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 237, 182, a))

# Faint curved tree-line bands at the bottom.
for k, col in enumerate([(14, 43, 39, 150), (10, 34, 33, 190), (7, 25, 27, 230)]):
    pts = [(0, H)]
    base = (700 + k * 38) * S
    for x in range(0, W + 1, 32 * S):
        yy = base + math.sin(x / (S * 110.0) + k * 1.3) * 24 * S
        pts.append((x, yy))
    pts.append((W, H))
    d.polygon(pts, fill=col)

# Medallion shadow.
cx, cy, R = 512 * S, 405 * S, 318 * S
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(sh)
sd.ellipse([cx - R - 20 * S, cy - R + 20 * S, cx + R + 20 * S, cy + R + 44 * S], fill=(0, 0, 0, 200))
sh = sh.filter(ImageFilter.GaussianBlur(30 * S))
img = Image.alpha_composite(img, sh)
d = ImageDraw.Draw(img)

# Brass rim.
d.ellipse([cx - R - 10 * S, cy - R - 10 * S, cx + R + 10 * S, cy + R + 10 * S], fill=(79, 52, 28))
d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(207, 146, 76))
d.ellipse([cx - R + 8 * S, cy - R + 8 * S, cx + R - 8 * S, cy + R - 8 * S], fill=(250, 214, 142))
d.ellipse([cx - R + 16 * S, cy - R + 16 * S, cx + R - 16 * S, cy + R - 16 * S], fill=(184, 124, 62))
d.ellipse([cx - R + 25 * S, cy - R + 25 * S, cx + R - 25 * S, cy + R - 25 * S], fill=(11, 29, 34))
for k in range(36):
    ang = k * math.tau / 36.0
    r1 = R - 3 * S
    r2 = R + 9 * S
    col = (92, 62, 30) if k % 6 else (255, 230, 170)
    d.line([(cx + math.cos(ang) * r1, cy + math.sin(ang) * r1),
            (cx + math.cos(ang) * r2, cy + math.sin(ang) * r2)], fill=col, width=3 * S if k % 3 else 5 * S)

# Night scene clipped inside the medallion.
inner_r = R - 27 * S
scene = Image.new("RGBA", (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(scene)
for y in range(int(cy - inner_r), int(cy + inner_r)):
    t = (y - (cy - inner_r)) / (2 * inner_r)
    col = (int(9 + (15 - 9) * t), int(28 + (50 - 28) * t), int(38 + (48 - 38) * t), 255)
    sd.line([(0, y), (W, y)], fill=col)
# Stars inside.
for sx, sy, sr in [(-230, -170, 2.6), (-90, -240, 2.2), (85, -205, 3.0), (-300, -70, 2.0), (-170, -40, 1.8), (295, 10, 2.0), (20, -130, 1.7), (-20, -270, 1.8), (240, -150, 2.2)]:
    px = cx + sx * S
    py = cy + sy * S
    sd.ellipse([px - sr * S, py - sr * S, px + sr * S, py + sr * S], fill=(255, 239, 184, 235))
# Crescent moon.
mx, my, mr = cx + 178 * S, cy - 188 * S, 70 * S
sd.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=(255, 224, 144, 255))
sd.ellipse([mx - mr + 34 * S, my - mr - 10 * S, mx + mr + 34 * S, my + mr - 10 * S], fill=(15, 38, 46, 255))
# Distant hills.
sd.polygon([(cx - inner_r, cy + 60 * S), (cx - 190 * S, cy + 8 * S), (cx - 70 * S, cy + 48 * S), (cx + 55 * S, cy + 6 * S), (cx + 210 * S, cy + 55 * S), (cx + inner_r, cy + 18 * S), (cx + inner_r, cy + inner_r), (cx - inner_r, cy + inner_r)], fill=(19, 61, 52, 255))
sd.polygon([(cx - inner_r, cy + 108 * S), (cx - 210 * S, cy + 76 * S), (cx - 20 * S, cy + 112 * S), (cx + 160 * S, cy + 78 * S), (cx + inner_r, cy + 112 * S), (cx + inner_r, cy + inner_r), (cx - inner_r, cy + inner_r)], fill=(16, 50, 44, 255))


def pine(draw, px, py, height, col=(111, 196, 166, 255), trunk=(100, 68, 42, 255)):
    """Draw a stylised layered pine with its base at (px, py)."""
    hw = height * 0.40
    # trunk
    draw.rounded_rectangle([px - height * 0.045, py - height * 0.18, px + height * 0.045, py], radius=height * 0.02, fill=trunk)
    tiers = [(0.17, 0.34), (0.38, 0.58), (0.59, 0.80), (0.78, 1.0)]
    for lo, hi in tiers:
        y_base = py - height * lo
        y_top = py - height * (hi + 0.10)
        w = hw * (0.55 + (hi - 0.34) * 0.72)
        draw.polygon([(px - w, y_base), (px + w, y_base), (px, y_top)], fill=col)
        # light dusting on the left edge
        draw.line([(px - w * 0.72, y_base - height * 0.02), (px, y_top + height * 0.02)], fill=(180, 228, 205, 90), width=max(2, int(height * 0.018)))


def tent(draw, px, py, width, height):
    """Draw a warm canvas ridge tent with its base centred at (px, py)."""
    hw = width * 0.5
    # Ground shadow
    draw.ellipse([px - hw * 1.12, py - height * 0.05, px + hw * 1.12, py + height * 0.12], fill=(0, 0, 0, 90))
    # Back slope / left panel
    draw.polygon([(px - hw, py), (px, py - height), (px + hw * 0.20, py)], fill=(243, 197, 110, 255))
    # Right lit panel
    draw.polygon([(px, py - height), (px + hw, py), (px + hw * 0.16, py)], fill=(211, 151, 78, 255))
    # Doorway
    draw.polygon([(px - hw * 0.24, py), (px + hw * 0.05, py - height * 0.56), (px + hw * 0.32, py)], fill=(35, 30, 24, 255))
    # Warm interior glow sliver
    draw.polygon([(px - hw * 0.05, py), (px + hw * 0.07, py - height * 0.38), (px + hw * 0.18, py)], fill=(255, 219, 135, 255))
    # Ridge seam highlights
    draw.line([(px, py - height), (px - hw, py)], fill=(255, 234, 176, 210), width=max(2, int(width * 0.025)))
    draw.line([(px, py - height), (px + hw, py)], fill=(135, 88, 44, 180), width=max(2, int(width * 0.022)))
    # Guy ropes and pegs
    draw.line([(px, py - height * 0.94), (px - hw * 1.22, py)], fill=(226, 203, 160, 170), width=max(2, int(width * 0.014)))
    draw.line([(px, py - height * 0.94), (px + hw * 1.20, py)], fill=(226, 203, 160, 140), width=max(2, int(width * 0.014)))
    # Small pennant on the ridge.
    draw.polygon([(px, py - height), (px + width * 0.16, py - height * 0.93), (px, py - height * 0.86)], fill=(154, 216, 194, 255))


# Layered pines on the left slope.
pine(sd, cx - 228 * S, cy + 82 * S, 210 * S, col=(61, 130, 111, 255))
pine(sd, cx - 145 * S, cy + 132 * S, 250 * S, col=(84, 164, 137, 255))
pine(sd, cx - 58 * S, cy + 156 * S, 178 * S, col=(118, 190, 160, 255))
# Main tent on the right, glowing.
tent(sd, cx + 120 * S, cy + 182 * S, 310 * S, 246 * S)
# Tent-pin lantern glow and two fireflies.
for fx, fy, fr in [(cx + 4 * S, cy + 188 * S, 8 * S), (cx + 238 * S, cy + 184 * S, 6 * S), (cx - 6 * S, cy + 72 * S, 4 * S)]:
    sd.ellipse([fx - fr * 2.4, fy - fr * 2.4, fx + fr * 2.4, fy + fr * 2.4], fill=(255, 224, 130, 70))
    sd.ellipse([fx - fr, fy - fr, fx + fr, fy + fr], fill=(255, 246, 200, 255))
# Ground line and tufts.
sd.rectangle([cx - 230 * S, cy + 184 * S, cx + 248 * S, cy + 188 * S], fill=(10, 31, 33, 200))

mask = Image.new("L", (W, H), 0)
ImageDraw.Draw(mask).ellipse([cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r], fill=255)
img.paste(scene, (0, 0), mask)
d = ImageDraw.Draw(img)

# Glass highlight arc on the medallion.
d.arc([cx - inner_r + 6 * S, cy - inner_r + 6 * S, cx + inner_r - 6 * S, cy + inner_r - 6 * S], math.radians(205), math.radians(292), fill=(255, 255, 255, 88), width=5 * S)

# Outer floating ornaments: four small compass/firefly sparks.
for k in range(4):
    ang = k * math.pi / 2 + math.pi / 4
    bx = cx + math.cos(ang) * (R + 4 * S)
    by = cy + math.sin(ang) * (R + 4 * S)
    d.ellipse([bx - 13 * S, by - 13 * S, bx + 13 * S, by + 13 * S], fill=(25, 40, 38, 255), outline=(243, 197, 110, 255), width=4 * S)
    d.ellipse([bx - 5 * S, by - 5 * S, bx + 5 * S, by + 5 * S], fill=(255, 230, 160, 255))

# Titles.
font_title = ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 92 * S)
font_kick = ImageFont.truetype(str(FONTS / "ShareTechMono-Regular.ttf"), 35 * S)
font_sub = ImageFont.truetype(str(FONTS / "ShareTechMono-Regular.ttf"), 29 * S)
d.text((W // 2, 64 * S), "COMPILE ERRORS  /  VOLUME II", font=font_kick, fill=(154, 216, 194, 255), anchor="mm")
d.text((W // 2, 838 * S), "THE NIGHT CAMP", font=font_title, fill=(243, 197, 110, 255), anchor="mm")
d.rectangle([W // 2 - 250 * S, 908 * S, W // 2 + 250 * S, 915 * S], fill=(207, 146, 76, 255))
d.text((W // 2, 956 * S), "NINETY CAMPS  /  PINES AND TENTS", font=font_sub, fill=(150, 182, 170, 255), anchor="mm")

out = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
out.save(OUT, "PNG")
print("wrote", OUT, out.size, out.mode)