#!/usr/bin/env python
"""Export species state animations as Unity-ready per-frame PNGs.

Sources (approved loops from the M0 art pipeline):
  fox     -> art/bakeoff/_scratch/loop5_{walk,attack,hurt,ko}/cycle/frame-*.png (24 fps)
  hamster -> art/bakeoff/_scratch/hamster4_{walk,attack,hurt,ko}.gif (frame delays from GIF)

Output per species:
  unity/BattlePets/Assets/Art/<Species>/<state>/frame-###.png
  unity/BattlePets/Assets/Art/<Species>/manifest.json  (SliceAnimBuilder.cs input)

All states of one species are pasted bottom-center onto a shared canvas so a
single SpriteRenderer can swap states without the pet jumping.
Idle is the first walk frame (motion is code-driven squash & stretch).
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
SCRATCH = ROOT / "art" / "bakeoff" / "_scratch"
UNITY_ART = ROOT / "unity" / "BattlePets" / "Assets" / "Art"

STATES = ("walk", "attack", "hurt", "ko")
LOOPING = {"walk", "attack"}  # hurt/ko play once


def load_frames_fox(state: str) -> tuple[list[Image.Image], float]:
    frames_dir = SCRATCH / f"loop5_{state}" / "cycle"
    paths = sorted(frames_dir.glob("frame-*.png"))
    if not paths:
        sys.exit(f"no frames in {frames_dir}")
    return [Image.open(p).convert("RGBA") for p in paths], 24.0


def load_frames_hamster(state: str) -> tuple[list[Image.Image], float]:
    gif = SCRATCH / f"hamster4_{state}.gif"
    frames = [f.copy().convert("RGBA") for f in ImageSequence.Iterator(Image.open(gif))]
    durations = [f.info.get("duration", 42) for f in ImageSequence.Iterator(Image.open(gif))]
    fps = 1000.0 / (sum(durations) / len(durations)) if durations else 24.0
    return frames, round(fps, 2)


def scrub_shadow(img: Image.Image) -> Image.Image:
    """Kill leftover soft contact shadows: green spill from the reel
    (no fur is green) plus desaturated mid-dark gray smudge."""
    hsv = img.convert("HSV").load()
    out = img.copy()
    pout = out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = pout[x, y]
            if a == 0:
                continue
            hu, s, v = hsv[x, y]
            if (40 <= hu <= 120 and s > 60) or (s < 135 and v < 175):
                pout[x, y] = (r, g, b, 0)
    return out


def paste_bottom_center(frames: list[Image.Image], canvas_w: int, canvas_h: int) -> list[Image.Image]:
    out = []
    for f in frames:
        canvas = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
        x = (canvas_w - f.width) // 2
        y = canvas_h - f.height
        canvas.paste(f, (x, y))
        out.append(canvas)
    return out


def export_species(name: str, loader) -> None:
    loaded = {s: loader(s) for s in STATES}
    canvas_w = max(f.width for frames, _ in loaded.values() for f in frames)
    canvas_h = max(f.height for frames, _ in loaded.values() for f in frames)

    manifest: dict[str, dict] = {}
    for state, (frames, fps) in loaded.items():
        out_dir = UNITY_ART / name / state
        out_dir.mkdir(parents=True, exist_ok=True)
        for i, canvas in enumerate(paste_bottom_center([scrub_shadow(f) for f in frames], canvas_w, canvas_h)):
            canvas.save(out_dir / f"frame-{i:03d}.png")
        manifest[state] = {"fps": fps, "frames": len(frames), "loop": state in LOOPING,
                           "width": canvas_w, "height": canvas_h}

    # idle = first walk frame, static (squash & stretch is code-driven in Unity)
    idle_dir = UNITY_ART / name / "idle"
    idle_dir.mkdir(parents=True, exist_ok=True)
    paste_bottom_center([scrub_shadow(f) for f in loaded["walk"][0][:1]], canvas_w, canvas_h)[0].save(idle_dir / "frame-000.png")
    manifest["idle"] = {"fps": 0, "frames": 1, "loop": True, "width": canvas_w, "height": canvas_h}

    (UNITY_ART / name / "manifest.json").write_text(json.dumps(manifest, indent=2))
    print(f"{name}: canvas {canvas_w}x{canvas_h}, " +
          ", ".join(f"{s}={m['frames']}f@{m['fps']}fps" for s, m in manifest.items()))


if __name__ == "__main__":
    export_species("Fox", load_frames_fox)
    export_species("Hamster", load_frames_hamster)
