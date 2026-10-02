"""Phase 2 style bake-off runner.

Runs the same prompt + same seeds across all configured models and collects
the outputs into art/bakeoff/<model>_seed<seed>.png.

Usage:
    py art/scripts/run_bakeoff.py                       # full grid (all models x all seeds)
    py art/scripts/run_bakeoff.py --models sdxl         # subset
    py art/scripts/run_bakeoff.py --models sdxl --seeds 101
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / "art" / "workflows" / "bakeoff" / "bakeoff_config.json"
COMFY = os.environ.get("COMFY_EXE") or shutil.which("comfy") or str(
    Path(r"C:\Users\Ansyar\AppData\Local\Programs\Python\Python313\Scripts\comfy.exe")
)


def comfy_json(args: list[str], timeout: int = 600) -> dict:
    """Run a comfy CLI command and return its envelope/1 JSON."""
    result = subprocess.run(
        [COMFY, "--json"] + args,
        capture_output=True,
        text=True,
        cwd=ROOT,
        timeout=timeout,
        encoding="utf-8",
        errors="replace",
    )
    try:
        return json.loads(result.stdout)
    except json.JSONDecodeError:
        tail = (result.stdout + result.stderr)[-800:]
        return {"ok": False, "error": {"code": "cli_error", "message": tail}}


def run_one(model: str, cfg: dict, config: dict, seed: int) -> Path:
    """Generate one image and copy it to art/bakeoff/<model>_seed<seed>.png."""
    # Work on a throwaway copy so the versioned workflow files stay canonical.
    scratch = ROOT / "art" / "bakeoff" / "_scratch"
    scratch.mkdir(parents=True, exist_ok=True)
    workflow = scratch / cfg["workflow"]
    shutil.copyfile(ROOT / "art" / "workflows" / "bakeoff" / cfg["workflow"], workflow)
    out_dir = ROOT / config["output_dir"]
    dest = out_dir / config["output_name_template"].format(model=model, seed=seed)

    slots = [
        f'{cfg["prompt_addr"]}={config["prompt"]}',
        f'{cfg["seed_addr"]}={seed}',
    ]
    if cfg.get("negative_addr"):
        slots.append(f'{cfg["negative_addr"]}={config["negative"]}')

    setr = comfy_json(["workflow", "set-slot", str(workflow)] + slots)
    if not setr.get("ok"):
        raise RuntimeError(f"set-slot failed for {model}: {setr.get('error')}")

    comfy_out_dir = Path(config["comfy_output_dir"])
    prefix = f"bakeoff_{model}_"
    before = {f.name for f in comfy_out_dir.glob(prefix + "*")} if comfy_out_dir.is_dir() else set()

    runr = comfy_json(["run", "--workflow", str(workflow)])
    if not runr.get("ok"):
        raise RuntimeError(f"run submit failed for {model}: {runr.get('error')}")
    prompt_id = runr["data"]["prompt_id"]

    watch = comfy_json(["jobs", "watch", prompt_id], timeout=1800)
    if not watch.get("ok"):
        raise RuntimeError(f"job {prompt_id} failed for {model}: {watch.get('error')}")

    new_files = [
        f
        for f in comfy_out_dir.glob(prefix + "*.png")
        if f.name not in before
    ]
    if not new_files:
        raise RuntimeError(f"no output file found for {model} (prefix {prefix})")
    newest = max(new_files, key=lambda f: f.stat().st_mtime)
    shutil.copyfile(newest, dest)
    return dest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--models", default="", help="comma-separated subset of models (default: all)")
    parser.add_argument("--seeds", default="", help="comma-separated subset of seeds (default: all)")
    args = parser.parse_args()

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    models = args.models.split(",") if args.models else list(config["models"])
    seeds = [int(s) for s in args.seeds.split(",")] if args.seeds else config["seeds"]

    unknown = [m for m in models if m not in config["models"]]
    if unknown:
        print(f"FAIL unknown models: {unknown}; known: {list(config['models'])}")
        return 1

    failures = []
    for model in models:
        for seed in seeds:
            start = time.monotonic()
            try:
                dest = run_one(model, config["models"][model], config, seed)
                print(f"OK {model} seed {seed} -> {dest} ({time.monotonic() - start:.0f}s)", flush=True)
            except Exception as exc:  # noqa: BLE001 - report and continue the grid
                failures.append((model, seed, str(exc)))
                print(f"FAIL {model} seed {seed}: {exc}", flush=True)

    if failures:
        print(f"DONE with {len(failures)} failure(s)")
        return 1
    print("DONE all green")
    return 0


if __name__ == "__main__":
    sys.exit(main())