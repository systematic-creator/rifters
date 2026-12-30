"""Lays preview tiles out on one labelled sheet. Needs Pillow.

python3 tools/assets/compose_sheet.py <batch dir> <sheet.png> [extra.json]
extra.json: [{"title": str, "tiles": [{"png": str, "label": str, "note": str}]}]
"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont


def font(n):
    for f in ("DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, n)
        except OSError:
            pass
    return ImageFont.load_default(n)


batch, dest = sys.argv[1], sys.argv[2]
with open(os.path.join(batch, "batch.json")) as f:
    items = json.load(f)
sections = [{"title": "Our procedural assets", "tiles": [
    {"png": os.path.join(batch, "tiles", i["key"] + ".png"), "label": i["label"], "note": f"{i['tris']} tris"} for i in items]}]
if len(sys.argv) > 3:
    with open(sys.argv[3]) as f:
        sections += json.load(f)
COLS, T, CAP, HEAD = 5, 320, 64, 60
rows = lambda s: -(-len(s["tiles"]) // COLS)
H = sum(HEAD + rows(s) * (T + CAP) for s in sections) + 20
sheet = Image.new("RGB", (COLS * T, H), (236, 233, 224))
d = ImageDraw.Draw(sheet)
big, mid, small = font(34), font(22), font(19)
y = 0
for s in sections:
    d.rectangle([0, y, COLS * T, y + HEAD - 8], fill=(52, 66, 58))
    d.text((20, y + 8), s["title"], font=big, fill=(255, 255, 255))
    y += HEAD
    for i, t in enumerate(s["tiles"]):
        x, ty = (i % COLS) * T, y + (i // COLS) * (T + CAP)
        im = Image.open(t["png"]).convert("RGBA").resize((T, T), Image.LANCZOS)
        sheet.paste(im, (x, ty), im)
        d.text((x + T / 2, ty + T + 12), t["label"], font=mid, fill=(30, 30, 30), anchor="mm")
        d.text((x + T / 2, ty + T + 40), t["note"], font=small, fill=(90, 90, 90), anchor="mm")
    y += rows(s) * (T + CAP)
sheet.save(dest, optimize=True)
