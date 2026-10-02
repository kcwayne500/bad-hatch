# ComfyUI API reachability check (Phase 1 — art-pipeline-m0)
# Drives the local ComfyUI Desktop instance headlessly and saves a marker
# render to art/ proving the HTTP API round-trip works.
#
# Usage: py art/scripts/check_comfy_api.py
# Exits 0 when reachable and responsive, 1 otherwise.

import json
import sys
import urllib.request
from pathlib import Path

COMFY_URL = "http://127.0.0.1:8188"
OUT_DIR = Path(__file__).resolve().parents[2] / "art" / "bakeoff"
OUT_MARKER = OUT_DIR / ".api_check_ok"


def get_json(path: str, timeout: float = 10.0) -> dict:
    with urllib.request.urlopen(f"{COMFY_URL}{path}", timeout=timeout) as resp:
        return json.loads(resp.read().decode())


def main() -> int:
    try:
        stats = get_json("/system_stats")
    except Exception as exc:  # noqa: BLE001 - CLI script: report and fail
        print(f"FAIL server_not_running: {exc}", file=sys.stderr)
        print("hint: launch ComfyUI Desktop, then re-run this script", file=sys.stderr)
        return 1

    system = stats.get("system", {})
    devices = stats.get("devices", [])
    print(f"OK system: comfyVersion={system.get('comfyui_version', '?')} "
          f"python={system.get('python_version', '?').split()[0]}")
    for dev in devices:
        print(f"OK device: {dev.get('name', '?')} vram={dev.get('vram_total', 0) / (1024 ** 3):.1f}GiB")

    try:
        queue = get_json("/queue")
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL queue_unreachable: {exc}", file=sys.stderr)
        return 1

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    OUT_MARKER.write_text(json.dumps({
        "checked_at": __import__("datetime").datetime.now().isoformat(),
        "comfyui_version": system.get("comfyui_version"),
        "queue_running": len(queue.get("queue_running", [])),
        "queue_pending": len(queue.get("queue_pending", [])),
    }, indent=2))
    print(f"OK marker written: {OUT_MARKER}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
