"""Chroma-key raw i2v frames whose background the video model shifted from the
declared key color (e.g. exact green -> ~(75,228,92)).

Measures the border-ring background color per clip, keys each frame by RGB
distance with a feathered threshold, writes RGBA frames into <in>/../keyed/.

Usage:
  py key_frames.py --raw <raw_dir> [--out <keyed_dir>] [--tol 60] [--feather 2]
"""
import argparse
import statistics
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


def border_bg(img: Image.Image, ring: int = 6) -> tuple[int, int, int]:
    px = np.asarray(img.convert("RGB"), dtype=np.float32)
    strips = [px[:ring, :, :], px[-ring:, :, :], px[:, :ring, :], px[:, -ring:, :]]
    samples = np.concatenate([s.reshape(-1, 3) for s in strips], axis=0)
    return tuple(int(v) for v in np.median(samples, axis=0))


def key_frame(img: Image.Image, bg: tuple[int, int, int], tol: float, feather: float) -> Image.Image:
    px = np.asarray(img.convert("RGB"), dtype=np.float32)
    dist = np.linalg.norm(px - np.array(bg, dtype=np.float32), axis=2)
    # hard alpha: 0 inside tol, 255 outside tol+feather band, linear between
    alpha = np.clip((dist - tol) / max(feather, 1e-3), 0.0, 1.0) * 255.0
    alpha = alpha.astype(np.uint8)
    out = np.dstack([px.astype(np.uint8), alpha])
    rgba = Image.fromarray(out, "RGBA")
    if feather > 1:
        rgba.putalpha(rgba.getchannel("A").filter(ImageFilter.GaussianBlur(feather / 2)))
    return rgba


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw", required=True)
    ap.add_argument("--out", default=None)
    ap.add_argument("--tol", type=float, default=55.0)
    ap.add_argument("--feather", type=float, default=2.0)
    args = ap.parse_args()

    raw = Path(args.raw)
    out = Path(args.out) if args.out else raw.parent / "keyed"
    out.mkdir(parents=True, exist_ok=True)

    files = sorted(raw.glob("frame-*.png"))
    if not files:
        raise SystemExit(f"no frame-*.png under {raw}")

    imgs = [Image.open(f) for f in files]
    bg = border_bg(imgs[0])
    print(f"bg = {bg}  tol = {args.tol}  frames = {len(files)}")

    for f, img in zip(files, imgs):
        key_frame(img, bg, args.tol, args.feather).save(out / f.name)
    print(f"wrote {len(files)} keyed frames -> {out}")


if __name__ == "__main__":
    main()