# Technology Stack — Battle Pets

## Engine & Language
- **Engine:** Godot 4.7.2 (pinned; latest stable, released 2026-08-18; 4.5+
  required by gd-tools).
- **Language:** GDScript (all gameplay code — deterministic sim included —
  no mixed C#/GDScript assemblies).

> **2026-10-02:** switched from Unity 6.3 LTS to Godot. Full history of the
> rationale lives in
> [tracks/godot-migration_20261002](tracks/godot-migration_20261002/index.md).

## Agent-Driven Development Workflow (OpenCode → Godot)
The primary developer loop is an AI agent (OpenCode) working on this repo.
Tooling chosen to make that first-class:
- **gd-tools CLI** (`pip install gd-tools-cli`; user-authored, MIT) — one
  CLI covering test, lint, format, and coverage for GDScript:
  - `gd-tools init` bootstraps the native test addon + coverage addon and
    generates `gd-tools.toml`, `gdlint`/`gdformat` configs (idempotent).
  - `gd-tools test` runs suites inside Godot via the native runtime
    (`GdToolsTest` base class; GUT bridge removed as of v0.6.0). Flags:
    `--coverage --min N`, `--suite`, `--test`, `--changed`, `--parallel N`.
  - `gd-tools lint` (gdlint) and `gd-tools format --check` (gdformat) are the
    style gates.
  - Godot binary auto-detected via `gd-tools.toml` / `GODOT_BIN` / `PATH`.
- **Headless execution:** `godot --headless` for tests and the sim CLI —
  no editor UI needed for any verification step.
- **Deterministic core rule:** all battle logic must live in
  engine-independent GDScript classes (no scene-tree dependencies in sim
  classes) so it's unit-testable headlessly and replays identically.

## Animation & Art Pipeline
- **2D animation (current):** `AnimatedSprite2D` + SpriteFrames built from
  per-species frame sequences (`art/<species>/<state>/frame-###.png` +
  `manifest.json`). No skeletal rigs exist today.
- **Skeletal decision — deferred:** Godot Skeleton2D vs Spine vs layered
  static parts is decided at the rig milestone-zero track, not now.
- **Creature art generation:** local Flux/SDXL via ComfyUI (Windows, local
  GPU); style LoRA for consistency; AI segmentation into layered parts;
  hand-tuned assets on shared templates.
- **Fallback:** if local generation quality disappoints, commission a style
  sheet from a freelance artist and retrain the LoRA.

## Data & Persistence
- **Demo:** local save (JSON), no backend.
- **Ghost battles (demo):** AI-filler opponents only; ghost infra deferred.
- **Post-launch ghost infra:** lightweight hosted service (decision deferred
  until after demo).

## Version Control & Build
- **Git + Git LFS** (art assets, generated textures).
- **CI-ready:** `godot --headless` test runs + `gd-tools` exit codes from day
  one; no editor automation required.

## Explicitly Not Chosen (and why)
- **Unity:** previously chosen (2026-10); replaced by Godot on 2026-10-02 —
  the deterministic sim, tests, and CLI all port cleanly, gd-tools gives a
  unified agent-first test/lint/format/coverage loop, and the skeletal-rig
  advantage that motivated Unity is deferred (frame sequences suffice for the
  slice; rig decision still open). Unity artifacts were removed in the same
  track; history is recoverable via git.
- **gdUnit4 / GUT:** `gd-tools` (user-authored) is the test framework; GUT
  bridging was removed from gd-tools in v0.6.0.
- **Spine (upfront):** paid license; not needed while the slice runs on frame
  sequences. Re-evaluate at rig milestone-zero.
- **PlayFab/Steamworks backend now:** no server needed until ghost battles
  ship.
