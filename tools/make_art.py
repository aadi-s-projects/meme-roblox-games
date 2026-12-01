#!/usr/bin/env python3
"""Draw a game's 2D art (icon, thumbnail, UI icons) from a JSON spec, with Pillow.

Usage:
    python3 tools/make_art.py games/<slug>/art/art.json

The spec describes each image as a background plus a list of shapes and text drawn in order.
Output PNGs are written next to the spec. Everything is drawn from scratch, so the art is
original (no copyrighted characters, logos or fonts).

Spec format:
{
  "images": [
    {
      "file": "icon.png", "size": [512, 512],
      "background": {"gradient": ["#ff7ad9", "#7a5cff"], "direction": "vertical"},
      "shapes": [
        {"type": "circle", "center": [256, 280], "radius": 150, "fill": "#ffd23f", "outline": "#222", "width": 10},
        {"type": "rect", "box": [100, 100, 200, 160], "radius": 20, "fill": "#fff"},
        {"type": "ellipse", "box": [190, 220, 240, 290], "fill": "#222"},
        {"type": "polygon", "points": [[0,0],[50,0],[25,40]], "fill": "#f00"},
        {"type": "line", "points": [[200,350],[256,380],[312,350]], "fill": "#222", "width": 12},
        {"type": "star", "center": [420, 90], "radius": 50, "fill": "#fff"},
        {"type": "text", "text": "MEME RUN", "center": [256, 450], "size": 72,
         "fill": "#fff", "stroke": "#222", "stroke_width": 8}
      ]
    }
  ]
}
"""

import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT_PATHS = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
]


def load_font(size):
    for path in FONT_PATHS:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size)


def hex_rgb(value):
    value = value.lstrip("#")
    if len(value) == 3:
        value = "".join(c * 2 for c in value)
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def background(size, spec):
    w, h = size
    if "gradient" not in spec:
        return Image.new("RGBA", size, hex_rgb(spec.get("color", "#ffffff")) + (255,))
    a, b = (hex_rgb(c) for c in spec["gradient"])
    img = Image.new("RGBA", size)
    draw = ImageDraw.Draw(img)
    vertical = spec.get("direction", "vertical") == "vertical"
    steps = h if vertical else w
    for i in range(steps):
        t = i / max(steps - 1, 1)
        color = tuple(round(a[k] + (b[k] - a[k]) * t) for k in range(3)) + (255,)
        if vertical:
            draw.line([(0, i), (w, i)], fill=color)
        else:
            draw.line([(i, 0), (i, h)], fill=color)
    return img


def star_points(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        rad = r if i % 2 == 0 else r * inner
        ang = math.pi / points * i - math.pi / 2
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    return pts


def draw_shape(draw, s):
    fill = hex_rgb(s["fill"]) if "fill" in s else None
    outline = hex_rgb(s["outline"]) if "outline" in s else None
    width = s.get("width", 0)
    kind = s["type"]
    if kind == "circle":
        cx, cy = s["center"]
        r = s["radius"]
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill, outline=outline, width=width)
    elif kind == "ellipse":
        draw.ellipse(s["box"], fill=fill, outline=outline, width=width)
    elif kind == "rect":
        draw.rounded_rectangle(s["box"], radius=s.get("radius", 0), fill=fill, outline=outline, width=width)
    elif kind == "polygon":
        draw.polygon([tuple(p) for p in s["points"]], fill=fill, outline=outline, width=width or 1)
    elif kind == "star":
        cx, cy = s["center"]
        draw.polygon(star_points(cx, cy, s["radius"], s.get("points", 5)), fill=fill, outline=outline, width=width or 1)
    elif kind == "line":
        draw.line([tuple(p) for p in s["points"]], fill=fill, width=width or 4, joint="curve")
    elif kind == "text":
        font = load_font(s.get("size", 48))
        draw.text(
            tuple(s["center"]),
            s["text"],
            font=font,
            anchor="mm",
            fill=fill or (255, 255, 255),
            stroke_width=s.get("stroke_width", 0),
            stroke_fill=hex_rgb(s.get("stroke", "#000000")),
            align="center",
        )
    else:
        raise ValueError(f"Unknown shape type: {kind}")


def render(image_spec, out_dir):
    size = tuple(image_spec["size"])
    img = background(size, image_spec.get("background", {}))
    draw = ImageDraw.Draw(img)
    for shape in image_spec.get("shapes", []):
        draw_shape(draw, shape)
    if image_spec.get("transparent_background"):
        # For UI icons: drop the background, keep only drawn shapes.
        layer = Image.new("RGBA", size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        for shape in image_spec.get("shapes", []):
            draw_shape(d, shape)
        img = layer
    out = out_dir / image_spec["file"]
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    return out


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    spec_path = Path(sys.argv[1])
    spec = json.loads(spec_path.read_text())
    for image_spec in spec["images"]:
        print(render(image_spec, spec_path.parent))


if __name__ == "__main__":
    main()
