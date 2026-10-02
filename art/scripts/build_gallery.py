"""Build the bake-off gallery HTML from generated images.

Scans art/bakeoff/<model>_seed<seed>.png and writes art/bakeoff/gallery.html
with one row per seed and one column per model, so style stability across
seeds can be judged at a glance.

Usage:
    py art/scripts/build_gallery.py
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / "art" / "workflows" / "bakeoff" / "bakeoff_config.json"
BAKEOFF = ROOT / "art" / "bakeoff"
GALLERY = BAKEOFF / "gallery.html"

MODEL_LABELS = {
    "qwen": "Qwen-Image 2.1 (int8, 20 steps)",
    "zimage": "Z-Image Turbo (8 steps)",
    "krea2": "FLUX.2-Krea 2 turbo (int8, 8 steps)",
    "sdxl": "SDXL Turbo (4 steps)",
}


def main() -> int:
    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    models = list(config["models"])
    seeds = config["seeds"]

    cells = []
    missing = []
    for seed in seeds:
        row = []
        for model in models:
            name = f"{model}_seed{seed}.png"
            if (BAKEOFF / name).exists():
                row.append(f'<td><img src="{name}" loading="lazy"><div class="cap">{model} · seed {seed}</div></td>')
            else:
                missing.append(name)
                row.append(f'<td class="missing">missing<br><small>{name}</small></td>')
        cells.append("<tr>" + "".join(row) + "</tr>")

    html = f"""<!DOCTYPE html>
<html><head><meta charset="utf-8">
<title>Hamster Style Bake-off</title>
<style>
  body {{ background: #1c1c20; color: #ddd; font-family: system-ui, sans-serif; margin: 24px; }}
  h1 {{ font-size: 20px; }}
  p.note {{ color: #999; max-width: 70ch; }}
  table {{ border-collapse: collapse; }}
  td {{ padding: 8px; text-align: center; vertical-align: top; }}
  img {{ width: 256px; height: 256px; object-fit: contain; border-radius: 6px; background: #2a2a30; }}
  .cap {{ font-size: 12px; color: #aaa; margin-top: 4px; }}
  .missing {{ color: #766; font-size: 12px; width: 256px; }}
  th {{ color: #bbb; font-size: 13px; padding: 6px 8px; }}
</style></head><body>
<h1>Hamster Style Bake-off — pick the style anchor</h1>
<p class="note">Same prompt, same four seeds, four local models. Judge each <b>column</b> on:
(1) cozy-but-real readability at battle zoom, (2) part separability (body/head/legs/tail),
(3) style stability down the column. The winning column becomes the art direction.</p>
<table>
<tr><th></th>{"".join(f"<th>{MODEL_LABELS.get(m, m)}</th>" for m in models)}</tr>
{"".join(cells)}
</table>
</body></html>
"""
    GALLERY.write_text(html, encoding="utf-8")
    print(f"wrote {GALLERY} ({len(seeds) * len(models) - len(missing)} images, {len(missing)} missing)")
    if missing:
        print("missing: " + ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())