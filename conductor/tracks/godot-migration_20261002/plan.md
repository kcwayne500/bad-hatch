# Implementation Plan — Godot Migration

*Track ID: `godot-migration_20261002`*

TDD throughout: every code task is Red (write tests, confirm failing) → Green
(minimum implementation) → Refactor. The C# sources stay in-repo as the
porting reference until Phase 7.

## Phase 1: Documentation & Project Scaffold `[checkpoint: ce209ba]`

- [x] Task: Update conductor docs before implementation — `tech-stack.md`
  (Godot 4.7.2, GDScript, gd-tools, new dev commands, revised
  "explicitly not chosen" record), `product.md` engine references,
  `workflow.md` development-commands section `[57a4453]`
- [x] Task: Scaffold Godot 4.7.2 project at `godot/` (`project.godot`,
  scenes/, scripts/, tests/), install `gd-tools-cli`, run `gd-tools init`,
  update `.gitignore` `[ce209ba]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[ce209ba]`

## Phase 2: Deterministic Primitives (TDD) `[checkpoint: d4db9ce]`

- [x] Task: Port `DeterministicRngTests` → write failing
  `tests/test_seeded_rng.gd` → implement `scripts/sim/seeded_rng.gd`
  `[19aecfd]`
- [x] Task: Port `WorldStateTests` + config/pet coverage → failing tests →
  implement `scripts/sim/battle_config.gd`, `sim_pet.gd`, `world.gd`
  `[d4db9ce]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[d4db9ce]`

## Phase 3: Battle Simulation Core (TDD) `[checkpoint: 35d4273]`

- [x] Task: Port `MeleeAttackTests`, `MovementTests`, `DodgeTests` → failing
  tests → implement simulator movement/attack `[e570cc3]`
- [x] Task: Port `TargetSelectionTests`, `RetreatBehaviorTests`,
  `ProjectileTests` → failing tests → implement targeting, retreat behavior,
  projectiles `[dab7161]`
- [x] Task: Port `BattleResolutionTests`, `EventStreamTests` → failing tests →
  implement battle resolution + event stream `[ff75025]`
- [x] Task: Port `BattleReportTests` → failing tests → implement
  `scripts/sim/battle_report.gd` `[35d4273]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[35d4273]`

## Phase 4: Raise Sim, Director, Full Determinism (TDD) `[checkpoint: c1f34b3]`

- [x] Task: Port `RaiseStateTests`, `SliceFlowTests` → failing tests →
  implement `scripts/sim/raise_state.gd`, `slice_flow.gd` `[cc9a841]`
- [x] Task: Port `BattleDirectorTests` → failing tests → implement
  `scripts/sim/battle_director.gd` (event → ViewCommand mapping) `[5e21c9e]`
- [x] Task: Port `AcceptanceTests`, `DeterministicReplayTests`, `SmokeTests` →
  full-sim acceptance + same-seed replay green `[c1f34b3]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[c1f34b3]`

## Phase 5: Headless Sim CLI `[checkpoint: 44f2f65]`

- [x] Task: Implement headless `run`/`batch` script (JSON config, `--seed`,
  batch balance stats) using existing `BattlePets.Cli/samples/*.json`;
  verify outputs against the C# Cli before it is removed `[44f2f65]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[44f2f65]`

## Phase 6: Slice Presentation Parity `[checkpoint: 2cc0b1f]`

- [x] Task: Build SpriteFrames resources from `art/` frame sequences +
  `manifest.json` (Hamster, Fox, FoxFrost, FoxChampion × idle/walk/attack/
  hurt/ko; one-shot vs loop semantics) `[fe337aa]`
- [x] Task: Port Battle scene + `BattleController` replay loop (30
  ticks/sec), HP bars, log text `[475521f]`
- [x] Task: Port Raise scene + SliceFlow panel; wire the 3-battle ladder
  (hamster → FoxFrost → FoxChampion) `[2cc0b1f]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[2cc0b1f]`

## Phase 7: Art Scripts & Unity Removal `[checkpoint: 32e11d7]`

- [x] Task: Retarget `art/scripts/build_state_frames.py` (renamed from
  `build_unity_strips.py`) and `recolor_variant.py` to output into the Godot
  project `[67d2cd3]`
- [x] Task: Delete `unity/`, `BattlePets.sln`, `BattlePets.Sim`,
  `BattlePets.Sim.Tests`, `BattlePets.Cli`; clean `.gitignore` `[32e11d7]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  `[32e11d7]`
