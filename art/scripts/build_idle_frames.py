"""Build a squash & stretch idle loop from the shadow-free master.

Deterministic code-driven idle (no AI): vertical scale pulsing with feet
anchored at the bottom-center of the sprite bbox, exported as a looping GIF.

Usage:
    py art/scripts/build_idle_frames.py \
        --master art/species/hamster/hamster_base_noshadow.png \
        --out art/bakeoff/_scratch/squash_idle.gif
"""

import argparse
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]

# Breathing scale curve: in (rise), out (settle), half beat down, back.
SCALES = [1.00, 1.015, 1.03, 1.015, 1.00, 0.985, 0.97, 0.985]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--master", default="art/species/hamster/hamster_base_noshadow.png")
    parser.add_argument("--out", default="art/bakeoff/_scratch/squash_idle.gif")
    parser.add_argument("--duration-ms", type=int, default=110)
    args = parser.parse_args()

    master = Image.open(ROOT / args.master).convert("RGBA")
    bbox = master.getbbox()
    sprite = master.crop(bbox)
    sw, sh = sprite.size

    frames = []
    for k in SCALES:
        scaled = sprite.resize((int(sw * k), int(sh * k)), Image.LANCZOS)
        nw, nh = scaled.size
        frame = Image.new("RGBA", master.size, (0, 0, 0, 0))
        # Anchor: feet stay planted at the original bottom-center.
        frame.paste(scaled, (bbox[0] + (sw - nw) // 2, bbox[3] - nh), scaled)
        frames.append(frame.crop(bbox))

    out = ROOT / args.out
    out.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(out, save_all=True, append_images=frames[1:], loop=0,
                   duration=args.duration_ms, disposal=2)
    print(f"OK {len(frames)} frames -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())