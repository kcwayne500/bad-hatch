"""Cut rig part layers from a style-locked master image.

For each part region in the species' part_regions.json produce a full-canvas
PNG where everything outside the region is painted with the master's
background color. The layer still carries the flat background — BiRefNet cuts
it to transparency in the next pipeline step.

Region formats:
    "polygon": [[x, y], ...]              single closed path
    "rects":   [[x0, y0, x1, y1], ...]    union of rectangles

Usage:
    py art/scripts/cut_parts.py --master art/bakeoff/master_hamster_right.png \
        --regions art/species/hamster/part_regions.json --out art/bakeoff/parts
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]


def build_mask(size: tuple, spec: dict) -> Image.Image:
    mask = Image.new("L", size, 0)
    draw = ImageDraw.Draw(mask)
    if "polygon" in spec:
        draw.polygon([tuple(p) for p in spec["polygon"]], fill=255)
    elif "rects" in spec:
        for x0, y0, x1, y1 in spec["rects"]:
            draw.rectangle([x0, y0, x1, y1], fill=255)
    else:
        raise ValueError(f"region needs 'polygon' or 'rects': {spec}")
    return mask


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--master", required=True)
    parser.add_argument("--regions", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()

    master_path = ROOT / args.master
    out_dir = ROOT / args.out
    out_dir.mkdir(parents=True, exist_ok=True)

    master = Image.open(master_path).convert("RGB")
    regions = json.loads((ROOT / args.regions).read_text(encoding="utf-8"))["parts"]

    # Background color sampled from the top-left corner of the master.
    bg = master.getpixel((5, 5))
    bg_layer = Image.new("RGB", master.size, bg)

    failures = []
    for name, spec in regions.items():
        try:
            mask = build_mask(master.size, spec)
        except (ValueError, TypeError) as exc:
            failures.append(f"{name}: {exc}")
            continue
        layer = Image.composite(master, bg_layer, mask)
        dest = out_dir / f"part_{name}.png"
        layer.save(dest)
        print(f"OK {name} -> {dest}")

    if failures:
        for f in failures:
            print(f"FAIL {f}")
        return 1
    print("DONE all green")
    return 0


if __name__ == "__main__":
    sys.exit(main())