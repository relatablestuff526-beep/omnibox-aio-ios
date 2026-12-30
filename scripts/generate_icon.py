#!/usr/bin/env python3
"""Generate a crisp 1024x1024 RGB AppIcon PNG (no alpha channel) for OmniBox."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
OUT = Path(__file__).resolve().parent.parent / "OmniBox" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"

def lerp(a, b, t):
    return int(a + (b - a) * max(0.0, min(1.0, t)))

def main():
    img = Image.new("RGBA", (SIZE, SIZE), (12, 16, 36, 255))
    px = img.load()
    # Smooth multi-stop diagonal dark-indigo -> violet -> cyan glow background
    for y in range(SIZE):
        for x in range(SIZE):
            t = (x * 0.6 + y * 0.8) / (SIZE * 1.4)
            r = lerp(11, 34, t)
            g = lerp(16, 26, t)
            b = lerp(42, 86, t)
            # Subtle radial glow top-left & bottom-right
            d1 = math.hypot(x - 260, y - 220) / 560.0
            g1 = max(0.0, 1.0 - d1) ** 2.2
            d2 = math.hypot(x - 800, y - 820) / 620.0
            g2 = max(0.0, 1.0 - d2) ** 2.2
            r = min(255, int(r + g1 * 38 + g2 * 96))
            g = min(255, int(g + g1 * 128 + g2 * 36))
            b = min(255, int(b + g1 * 185 + g2 * 145))
            px[x, y] = (r, g, b, 255)

    # Outer translucent glass ring
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    pad = 152
    od.rounded_rectangle([pad, pad, SIZE - pad, SIZE - pad], radius=186,
                         fill=(255, 255, 255, 18), outline=(255, 255, 255, 65), width=6)

    # Soft shadow behind the 2x2 omni bento cube
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([240, 260, 784, 804], radius=96, fill=(0, 0, 0, 120))
    shadow = shadow.filter(ImageFilter.GaussianBlur(28))
    img = Image.alpha_composite(img, shadow)
    img = Image.alpha_composite(img, overlay)

    # 4 vibrant bento tiles representing the All-in-One OmniBox grid
    tiles = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    td = ImageDraw.Draw(tiles)
    gap = 38
    tile_size = 224
    start = (SIZE - (tile_size * 2 + gap)) // 2

    specs = [
        (0, 0, (79, 134, 255), (56, 211, 255)),   # Productivity / Sky
        (1, 0, (148, 92, 255), (235, 92, 200)),   # Security / Violet-Pink
        (0, 1, (38, 208, 165), (92, 232, 130)),   # Finance & Health / Emerald
        (1, 1, (255, 148, 66), (255, 92, 118)),   # Media & Fun / Sunset
    ]
    for col, row, c1, c2 in specs:
        x0 = start + col * (tile_size + gap)
        y0 = start + row * (tile_size + gap)
        x1 = x0 + tile_size
        y1 = y0 + tile_size
        tile = Image.new("RGBA", (tile_size, tile_size), (0, 0, 0, 0))
        tp = tile.load()
        for ty in range(tile_size):
            for tx in range(tile_size):
                t = (tx + ty) / (tile_size * 2.0)
                tp[tx, ty] = (lerp(c1[0], c2[0], t), lerp(c1[1], c2[1], t), lerp(c1[2], c2[2], t), 255)
        mask = Image.new("L", (tile_size, tile_size), 0)
        md = ImageDraw.Draw(mask)
        md.rounded_rectangle([0, 0, tile_size - 1, tile_size - 1], radius=58, fill=255)
        tiles.paste(tile, (x0, y0), mask)
        td.rounded_rectangle([x0, y0, x1 - 1, y1 - 1], radius=58, outline=(255, 255, 255, 95), width=4)

        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        white = (255, 255, 255, 245)
        if (col, row) == (0, 0):
            # Checklist lines glyph
            td.rounded_rectangle([cx - 58, cy - 42, cx - 34, cy - 18], radius=7, fill=white)
            td.rounded_rectangle([cx - 18, cy - 36, cx + 58, cy - 24], radius=6, fill=white)
            td.rounded_rectangle([cx - 58, cy - 6, cx - 34, cy + 18], radius=7, fill=white)
            td.rounded_rectangle([cx - 18, cy + 0, cx + 46, cy + 12], radius=6, fill=white)
            td.rounded_rectangle([cx - 58, cy + 30, cx - 34, cy + 54], radius=7, fill=white)
            td.rounded_rectangle([cx - 18, cy + 36, cx + 58, cy + 48], radius=6, fill=white)
        elif (col, row) == (1, 0):
            # Shield / Lock glyph
            td.arc([cx - 34, cy - 62, cx + 34, cy + 6], start=180, end=0, fill=white, width=16)
            td.rounded_rectangle([cx - 48, cy - 16, cx + 48, cy + 56], radius=18, fill=white)
            td.ellipse([cx - 12, cy + 4, cx + 12, cy + 28], fill=(160, 82, 230, 255))
            td.rounded_rectangle([cx - 6, cy + 20, cx + 6, cy + 40], radius=4, fill=(160, 82, 230, 255))
        elif (col, row) == (0, 1):
            # Chart bars glyph
            td.rounded_rectangle([cx - 56, cy + 8, cx - 28, cy + 54], radius=8, fill=white)
            td.rounded_rectangle([cx - 14, cy - 22, cx + 14, cy + 54], radius=8, fill=white)
            td.rounded_rectangle([cx + 28, cy - 54, cx + 56, cy + 54], radius=8, fill=white)
        else:
            # Spark / Compass star glyph
            pts = [
                (cx, cy - 60), (cx + 18, cy - 18), (cx + 60, cy),
                (cx + 18, cy + 18), (cx, cy + 60), (cx - 18, cy + 18),
                (cx - 60, cy), (cx - 18, cy - 18),
            ]
            td.polygon(pts, fill=white)

    img = Image.alpha_composite(img, tiles)

    # Center omni diamond badge unifying the 4 tiles
    badge = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(badge)
    c = SIZE // 2
    bd.ellipse([c - 48, c - 48, c + 48, c + 48], fill=(14, 18, 42, 255), outline=(255, 255, 255, 220), width=6)
    bd.ellipse([c - 20, c - 20, c + 20, c + 20], fill=(116, 220, 255, 255))
    img = Image.alpha_composite(img, badge)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    # Strip alpha channel (required for App Store / iOS icon validation)
    rgb = img.convert("RGB")
    rgb.save(OUT, format="PNG", optimize=True)
    print(f"Generated {OUT} ({rgb.size}, mode={rgb.mode})")

if __name__ == "__main__":
    main()
