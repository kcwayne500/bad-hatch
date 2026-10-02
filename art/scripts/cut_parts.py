"""Cut rig part layers from a style-locked master image.

For each part region in the species' part_regions.json produce a part layer.
Two modes:

1. ``--biref-mask`` (preferred): layer alpha = BiRefNet foreground mask
   intersected with the feathered part region - transparent layered PNGs
   ready for Unity Skeleton2D rigging. Generate the mask first with
   ``art/workflows/cutout_birefnet.json`` (expects the master as
   ``hamster_base.png`` in the ComfyUI input dir), then pass the mask PNG.

2. Legacy bg-fill mode (no ``--biref-mask``): everything outside the region
   is painted with the master's background color; the layer still carries
   the flat background for later segmentation.

Region formats:
    "polygon": [[x, y], ...]              single closed path
    "rects":   [[x0, y0, x1, y1], ...]    union of rectangles

Usage:
    py art/scripts/cut_parts.py --master art/species/hamster/hamster_base.png \
        --regions art/species/hamster/part_regions.json \
        --biref-mask art/bakeoff/_scratch/cutout_mask.png \
        --out art/species/hamster
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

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
    parser.add_argument("--biref-mask", dest="biref_mask", default=None,
                        help="BiRefNet foreground mask PNG; enables transparent layer mode")
    args = parser.parse_args()

    master_path = ROOT / args.master
    out_dir = ROOT / args.out
    out_dir.mkdir(parents=True, exist_ok=True)

    master = Image.open(master_path).convert("RGB")
    regions = json.loads((ROOT / args.regions).read_text(encoding="utf-8"))["parts"]

    biref = None
    if args.biref_mask:
        biref = Image.open(ROOT / args.biref_mask).convert("L")

    failures = []
    for name, spec in regions.items():
        try:
            region = build_mask(master.size, spec)
        except (ValueError, TypeError) as exc:
            failures.append(f"{name}: {exc}")
            continue
        dest = out_dir / f"hamster_base_{name}.png"
        if biref is not None:
            feathered = region.filter(ImageFilter.GaussianBlur(4))
            alpha = Image.new("L", master.size, 0)
            alpha.paste(biref, (0, 0), feathered)
            layer = master.convert("RGBA")
            layer.putalpha(alpha)
        else:
            bg = master.getpixel((5, 5))
            bg_layer = Image.new("RGB", master.size, bg)
            layer = Image.composite(master, bg_layer, region)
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