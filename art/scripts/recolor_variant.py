#!/usr/bin/env python
"""Create a hue-shifted recolor variant of a species' Unity frame set.

Free opponent variants for the playable slice: every frame PNG under
<unity Art>/<src>/ is hue-rotated (alpha untouched) into <dst>.

Example:
  py art/scripts/recolor_variant.py --src Fox --dst FoxFrost --hue 150
  py art/scripts/recolor_variant.py --src Fox --dst FoxChampion --hue -70 --sat 1.25
"""
import argparse
import colorsys
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
UNITY_ART = ROOT / "unity" / "BattlePets" / "Assets" / "Art"


def recolor(img: Image.Image, hue_deg: float, sat_mult: float) -> Image.Image:
    hsv = img.convert("RGBA")
    alpha = hsv.getchannel("A")
    rgb = hsv.convert("HSV")
    out = Image.new("HSV", rgb.size)
    h_shift = int(round(hue_deg / 360 * 255)) % 256
    px = rgb.load()
    po = out.load()
    w, h = rgb.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            g = min(255, int(g * sat_mult))
            po[x, y] = ((r + h_shift) % 256, g, b)
    result = out.convert("RGBA")
    result.putalpha(alpha)
    return result


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True)
    ap.add_argument("--dst", required=True)
    ap.add_argument("--hue", type=float, required=True, help="hue rotation, degrees")
    ap.add_argument("--sat", type=float, default=1.0, help="saturation multiplier")
    args = ap.parse_args()

    src_root = UNITY_ART / args.src
    dst_root = UNITY_ART / args.dst
    count = 0
    for src_png in sorted(src_root.rglob("frame-*.png")):
        rel = src_png.relative_to(src_root)
        dst = dst_root / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        recolor(Image.open(src_png), args.hue, args.sat).save(dst)
        count += 1

    manifest = json.loads((src_root / "manifest.json").read_text())
    (dst_root / "manifest.json").write_text(json.dumps(manifest, indent=2))
    print(f"{args.dst}: recolored {count} frames (hue {args.hue}°, sat x{args.sat})")
