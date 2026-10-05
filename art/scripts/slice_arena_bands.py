"""Slice generated arena art into the four parallax bands the battle view uses.

The battle viewport is 1152x648 and creatures stand on the battle line at
y=460 (PetArt.GROUND_Y). The upper scenery panel is scaled to the viewport
width and bottom-anchored so its fence line lands exactly on the battle line;
a separate flat ground texture fills the region below the line (with an 8 px
overlap under the mid band to soften the seam). The composed scene is then
sliced into sky / far / mid / ground PNGs for ArenaBackdrop.

Usage:
  py art/scripts/slice_arena_bands.py \
      --upper art/bakeoff/arena_meadow_upper.png \
      --ground art/bakeoff/arena_grass_raw.png \
      --out-dir godot/art/arenas/meadow
"""

import argparse
from pathlib import Path

from PIL import Image

VIEW_W = 1152
VIEW_H = 648
BATTLE_LINE = 460  # keep in sync with PetArt.GROUND_Y
OVERLAP = 8
BAND_ROWS = [0, 230, 360, BATTLE_LINE, VIEW_H]
BAND_NAMES = ["sky", "far", "mid", "ground"]


def _scaled_to_view_width(image: Image.Image) -> Image.Image:
    height = round(image.height * VIEW_W / image.width)
    return image.resize((VIEW_W, height), Image.LANCZOS)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upper", required=True, help="Upper scenery panel PNG")
    parser.add_argument("--ground", required=True, help="Flat ground texture PNG")
    parser.add_argument("--out-dir", required=True)
    args = parser.parse_args()

    scene = Image.new("RGB", (VIEW_W, VIEW_H))
    upper = _scaled_to_view_width(Image.open(args.upper).convert("RGB"))
    # Bottom-anchor the upper panel so the painted fence line sits on the
    # battle line; any sky above the viewport top is cropped.
    scene.paste(upper, (0, BATTLE_LINE + OVERLAP - upper.height))
    ground = _scaled_to_view_width(Image.open(args.ground).convert("RGB"))
    scene.paste(ground, (0, BATTLE_LINE))

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    for i, name in enumerate(BAND_NAMES):
        top, bottom = BAND_ROWS[i], BAND_ROWS[i + 1]
        band = scene.crop((0, top, VIEW_W, bottom))
        band.save(out_dir / f"{name}.png")
        print(f"wrote {out_dir / (name + '.png')} ({band.width}x{band.height})")


if __name__ == "__main__":
    main()