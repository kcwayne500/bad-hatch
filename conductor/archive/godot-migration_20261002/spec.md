# Track: Godot Migration — Unity → Godot 4.7.2 Parity Port

*Track ID: `godot-migration_20261002` · Type: chore/migration · Status: new*

Migrate the project from Unity 6.3 LTS to **Godot 4.7.2** with **100% GDScript**,
porting the completed playable slice to feature parity. The deterministic
battle sim, its test suite, the headless CLI, and the slice presentation layer
are all rebuilt in GDScript; Unity and .NET artifacts are removed.

## Decisions (locked with user, 2026-10-02)

- **Engine:** Godot 4.7.2 (latest stable; gd-tools requires 4.5+), pinned.
- **Language:** full GDScript — the C# sim core and test suite are rewritten,
  not kept as a mixed C#/GDScript assembly.
- **Animation:** `AnimatedSprite2D` + SpriteFrames built from the existing
  frame sequences (`art/<species>/<state>/frame-###.png` + `manifest.json`).
  The skeletal question (Godot Skeleton2D vs Spine vs layered static parts) is
  **deferred to the rig milestone-zero track** — no rigs exist today, so there
  is nothing to convert.
- **Test/lint/format/coverage tooling:** `gd-tools` (user's own CLI, MIT,
  https://github.com/mansyar/gd-tools) — `GdToolsTest` native runtime,
  gdlint/gdformat, coverage with `--min 80` gate.
- **Unity disposition:** `unity/`, `BattlePets.sln`, `BattlePets.Sim`,
  `BattlePets.Sim.Tests`, `BattlePets.Cli` are deleted in this track
  (recoverable via git history). C# code stays as the porting reference until
  the deletion task.

## Functional Requirements

1. **Godot project scaffold** — new Godot 4.7.2 project rooted at `godot/`
   (`project.godot`, scenes/, scripts/, tests/ layout), gd-tools bootstrapped
   via `gd-tools init`.
2. **Sim core rewrite in GDScript** — port of `BattlePets.Sim` (~700 lines):
   `BattleConfig`, `SeededRng`, `SimPet`, `World`, `Simulator`,
   `BattleEvents`, `BattleDirector`, `BattleReport`, `RaiseState`,
   `SliceFlow`. Engine-independent (no scene-tree dependencies in sim
   classes), same public behavior as the C# original.
3. **Test suite port** — all 17 C# test suites (~950 lines) ported to
   `GdToolsTest` suites under `godot/tests/`, including
   `DeterministicReplayTests`, `DeterministicRngTests`, `AcceptanceTests`.
4. **Headless sim CLI** — Godot headless script replacing `BattlePets.Cli`:
   `run --config <json> --seed N` (one battle, event log) and
   `batch --config <json> --count N` (balance stats), using the existing
   sample JSON configs.
5. **Slice presentation port** — SliceFlow / Raise / Battle scenes, a
   `BattleController` GDScript replaying `ViewCommand`s at 30 ticks/sec,
   HP bars, log text, pets as `AnimatedSprite2D` with one-shot
   (attack/hurt/ko) vs looping (idle/walk) animation semantics matching the
   C# client.
6. **Art scripts retargeted** — `art/scripts/build_unity_strips.py` output
   moves to the Godot project; `art/scripts/recolor_variant.py` paths updated
   (Fox → FoxFrost/FoxChampion hue variants).
7. **Unity removal** — delete `unity/`, `BattlePets.sln`,
   `BattlePets.Sim*`, `BattlePets.Cli`; clean `.gitignore`.
8. **Docs update** — `conductor/tech-stack.md` (engine, language, gd-tools
   workflow, dev commands, revised "explicitly not chosen" record),
   `conductor/product.md` engine references,
   `conductor/workflow.md` development-commands section. Docs are updated
   **before** implementation (workflow principle 2).

## Non-Functional Requirements

- **Determinism:** same seed + config ⇒ identical event stream (enforced by
  replayed deterministic tests). Cross-language parity with the C# outputs is
  NOT required — Unity is deleted; GDScript behavior becomes the reference.
- **Coverage:** `gd-tools test --coverage --min 80` green.
- **Lint/format:** `gd-tools lint` and `gd-tools format --check` clean.

## Acceptance Criteria

- Full gd-tools suite green with ≥80% coverage on the GDScript sim.
- Slice playable end-to-end in Godot: adopt → raise (feed/train) → 3-battle
  ladder (hamster → FoxFrost → FoxChampion) → champion, using the real
  pipeline art.
- Headless `run`/`batch` reproduce battle outputs from the existing JSON
  sample configs.
- Unity and .NET artifacts fully removed; conductor docs consistent with the
  new stack.

## Out of Scope

- Skeletal rigs / rig milestone-zero (separate future track).
- New gameplay features beyond slice parity.
- Spine, mobile targets, CI pipeline setup.
