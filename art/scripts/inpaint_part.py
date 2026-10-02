"""Mask-gated part inpainting on a master asset, with frozen-region composite.

Proof-of-mechanism from the art-pipeline track (Phase 3, Task 3):

Findings (Z-Image Turbo, 8 steps, cfg 1):
- SetLatentNoiseMask alone lets regeneration bleed past mask borders (the
  frozen outline gets destroyed at denoise 1.0). Dilating the mask makes the
  bleed worse (regenerated area swallows neighbours).
- The robust recipe: generate with the mask, then COMPOSITE only the masked
  region (dilated + feathered) back over the untouched master. Frozen pixels
  stay pixel-identical; border seams are feathered away.
- Structural prompt deltas (armor plates) barely register at denoise 0.8 with
  a turbo model at cfg 1 - the encoded latent context dominates. This
  mechanism is proven for subtle reskin/repair, NOT for structural variants.
  Evolution branches should use ControlNet-guided regeneration instead
  (Z-Image-Turbo-Fun-Controlnet-Union-2.1-lite is already in the model set).

Usage:
    py art/scripts/inpaint_part.py --part head --denoise 0.8 --seed 602 \
        --prompt "Right-facing side profile of a chubby hamster head ..." \
        --out art/bakeoff/_scratch/inpaint_out.png
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMFY_BIN = Path(os.environ.get(
    "COMFY_BIN", r"C:\Users\Ansyar\AppData\Local\Programs\Python\Python313\Scripts"))
COMFY_INPUT_DIR = Path(os.environ.get(
    "COMFY_INPUT_DIR", r"C:\Users\Ansyar\AppData\Local\Comfy-Desktop\ComfyUI-Shared\input"))
COMFY_OUTPUT_DIR = Path(os.environ.get(
    "COMFY_OUTPUT_DIR", r"C:\Users\Ansyar\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output"))
WORKFLOW = ROOT / "art" / "workflows" / "inpaint_zimage.json"
REGIONS = ROOT / "art" / "species" / "hamster" / "part_regions.json"
SCRATCH = ROOT / "art" / "bakeoff" / "_scratch"

# Node ids inside the versioned workflow (flat graph - see the file).
NODE_CLIP_TEXT = "2110805693174205"
NODE_KSAMPLER = "725392505146621"
NODE_LOAD_IMAGE = "3012357340331743"


def comfy_json(*args: str) -> dict:
    env = {"PATH": str(COMFY_BIN) + ";" + __import__("os").environ["PATH"], **__import__("os").environ}
    out = subprocess.run(
        ["comfy", "--json", *args], capture_output=True, text=True, encoding="utf-8", env=env
    )
    try:
        return json.loads(out.stdout)
    except json.JSONDecodeError:
        print(out.stdout[-800:], out.stderr[-400:], file=sys.stderr)
        sys.exit(1)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--part", required=True, help="part name in part_regions.json (e.g. head)")
    ap.add_argument("--prompt", required=True)
    ap.add_argument("--denoise", type=float, default=0.8)
    ap.add_argument("--seed", type=int, default=602)
    ap.add_argument("--master", default=str(ROOT / "art" / "species" / "hamster" / "hamster_base.png"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--prefix", default="inpaint_part")
    args = ap.parse_args()

    from PIL import Image, ImageDraw, ImageFilter

    regions = json.loads(REGIONS.read_text(encoding="utf-8"))
    polygon = regions["parts"][args.part]["polygon"]
    master = Image.open(args.master).convert("RGBA")

    SCRATCH.mkdir(parents=True, exist_ok=True)
    # Upload image: alpha channel carries the regeneration mask.
    mask = Image.new("L", master.size, 0)
    ImageDraw.Draw(mask).polygon([tuple(p) for p in polygon], fill=255)
    upload = master.copy()
    upload.putalpha(mask)
    upload_name = f"inpaint_{args.part}_upload.png"
    upload.save(SCRATCH / upload_name)
    shutil.copyfile(SCRATCH / upload_name, COMFY_INPUT_DIR / upload_name)

    # Scratch workflow copy - versioned asset stays canonical.
    wf = SCRATCH / "inpaint_job.json"
    shutil.copyfile(WORKFLOW, wf)
    for addr, value in (
        (f"{NODE_LOAD_IMAGE}.image", upload_name),
        (f"{NODE_CLIP_TEXT}.text", args.prompt),
        (f"{NODE_KSAMPLER}.denoise", str(args.denoise)),
        (f"{NODE_KSAMPLER}.seed", str(args.seed)),
        ("2029355815484098.filename_prefix", args.prefix),
    ):
        r = comfy_json("workflow", "set-widget", str(wf), addr, value)
        if not r.get("ok"):
            print(r.get("error"), file=sys.stderr)
            return 1

    run = comfy_json("run", "--workflow", str(wf))
    if not run.get("ok"):
        print(run.get("error"), file=sys.stderr)
        return 1
    prompt_id = run["data"]["prompt_id"]
    watch = comfy_json("jobs", "watch", prompt_id)
    if not (watch.get("ok") and watch.get("data", {}).get("status") == "completed"):
        print(f"job {prompt_id} did not complete: {watch.get('error') or watch.get('data', {}).get('status')}", file=sys.stderr)
        return 1

    newest = max(COMFY_OUTPUT_DIR.glob(f"{args.prefix}_*.png"), key=lambda p: p.stat().st_mtime)
    result = Image.open(newest).convert("RGBA")

    # Composite only the regenerated region back over the master.
    feather = mask.filter(ImageFilter.MaxFilter(21)).filter(ImageFilter.GaussianBlur(6))
    Image.composite(result, master, feather).save(args.out)
    print(f"OK {args.out} (job {prompt_id}, source {newest.name})")
    return 0


if __name__ == "__main__":
    sys.exit(main())