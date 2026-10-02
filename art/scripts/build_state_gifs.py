"""Build final state GIFs from keyed RGBA frame dirs + sprite-gen loop metadata.

Applies the two standard cleanups, then crops to the union bbox and exports a
looping GIF per state:
  1. de-green: any green-dominant pixel (g - max(r,b) > threshold) is
     background OR a painted ground shadow -> alpha 0 (the character palette
     is warm, so green-dominant is never character).
  2. binarize alpha: >= threshold -> 255 else 0 (GIF has binary alpha).

Cycle frame ranges come from sprite-gen's video-loop meta JSON when present
(periodic = wrap-around indices; otherwise linear from start).

Usage:
    py art/scripts/build_state_gifs.py \
        --jobs walk=loop4_walk:r4_walk_keyed attack=loop4_attack:r4_attack_keyed ...
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SCRATCH = ROOT / "art" / "bakeoff" / "_scratch"


def build(state: str, loop_dir: Path, frames_dir: Path, out_dir: Path,
          green_cut: int = 8, alpha_cut: int = 110, duration_ms: int = 42,
          pad: int = 8, max_side: int = 640) -> None:
    meta_path = next(loop_dir.glob("*.json"), None)
    files = sorted(frames_dir.glob("frame-*.png"))
    n = len(files)
    start, length, periodic = 0, n, False
    if meta_path:
        cycle = json.loads(meta_path.read_text())["cycle"]
        start, length = cycle["start"] - 1, cycle["length"]
        periodic = cycle.get("kind") == "periodic"

    idxs = [((start + i) % n) for i in range(length)] if periodic \
        else [min(start + i, n - 1) for i in range(length)]

    frames, bbox = [], None
    for i in idxs:
        a = np.asarray(Image.open(files[i]).convert("RGBA")).astype(np.int16)
        r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
        greenish = (g - np.maximum(r, b)) > green_cut
        a[..., 3] = np.where(greenish, 0, np.where(al >= alpha_cut, 255, 0))
        rgba = Image.fromarray(a.astype(np.uint8), "RGBA")
        bb = rgba.getbbox()
        if bb:
            bbox = bb if bbox is None else (
                min(bbox[0], bb[0]), min(bbox[1], bb[1]),
                max(bbox[2], bb[2]), max(bbox[3], bb[3]))
        frames.append(rgba)

    box = (max(0, bbox[0] - pad), max(0, bbox[1] - pad),
           min(max_side, bbox[2] + pad), min(max_side, bbox[3] + pad))
    frames = [f.crop(box) for f in frames]
    dest = out_dir / f"{state}.gif"
    dest.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(dest, save_all=True, append_images=frames[1:],
                   loop=0, duration=duration_ms, disposal=2)
    print(f"OK {state}: {len(frames)} frames {frames[0].size} -> {dest}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", required=True,
                        help="semicolon list state=loopdir:framesdir (paths relative to repo or _scratch)")
    parser.add_argument("--out-dir", default="art/bakeoff/_scratch/gifs")
    args = parser.parse_args()

    for spec in args.jobs.split(";"):
        state, rest = spec.split("=", 1)
        loop_rel, frames_rel = rest.split(":", 1)
        loop_dir = ROOT / loop_rel if (ROOT / loop_rel).exists() else SCRATCH / loop_rel
        frames_dir = ROOT / frames_rel if (ROOT / frames_rel).exists() else SCRATCH / frames_rel
        build(state, loop_dir, frames_dir, ROOT / args.out_dir)
    return 0


if __name__ == "__main__":
    sys.exit(main())