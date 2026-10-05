# Implementation Plan: Tournament Season Loop

- **Track ID:** `tournament-season_20261006`
- **Spec:** [spec.md](spec.md) (approved)
- **Workflow:** [../../workflow.md](../../workflow.md) — TDD strictly enforced: tests are written and confirmed failing (RED) before implementation (GREEN). Every task commits code with a conventional message plus a task-summary git note, and updates this plan (`[~]` → `[x]` + commit hash).
- **Command root:** all gd-tools/godot commands run from `godot/` (never repo root).

> Task markers: `[ ]` pending · `[~]` in progress · `[x]` complete (append commit hash).

## Phase 1: Season Config & SeasonFlow Core `[checkpoint: c884f8a]`

- [x] Task: Season config loader (FR5) `44b20cb`
  - RED: create `godot/tests/test_season_config.gd` — parsing `season_config.json` (bracket rounds, budget base/growth, stablemate offsets, rewards, stocks count), missing-field defaults, invalid-value failure cases.
  - GREEN: implement `godot/scripts/sim/season_config.gd` (engine-independent loader + typed accessors + defaults).
  - Verify: `gd-tools test --suite test_season_config`; lint/format; commit `feat(sim): season config loader`.
- [x] Task: SeasonFlow bracket, stocks & run-end rules (FR1) `c884f8a`
  - RED: create `godot/tests/test_season_flow.gd` — 7-round progression (1–4 solo, 5–7 team), loss → same-round retry + stock spend, run end on 3rd loss, championship-loss run end, victory on round-7 win, determinism of state transitions for identical seeds/inputs, no double-advance.
  - GREEN: implement `godot/scripts/sim/season_flow.gd` (RefCounted, pure logic; owns bracket index, stocks, matchup construction from config, run-end state; BattleConfig assembly per round reusing seeded opponents once FR2 lands — stub pure function in this task).
  - Verify: suite green; commit `feat(sim): SeasonFlow bracket, stocks and run-end rules`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Scope: `git diff --name-only` since first commit of phase; every changed code file has a test file; run `gd-tools test --coverage --min 80`; announce test command; propose manual verification plan; await user yes; attach verification note; append `[checkpoint: <sha7>]`; commit plan update.

## Phase 2: Seeded Opponent Generation `[checkpoint: 2d4117b]`

- [x] Task: Stat-budget opponent generator (FR2, AC3) `eb103a9`
  - RED: create `godot/tests/test_opponent_generator.gd` — deterministic output for same (seed, round, player stats, config); budget scaled by per-round growth factor (×1.0 → ×1.6); stat distribution respects archetype bounds and non-negative/positive constraints; round-1 opponent beatable by a fresh pet in a sim smoke batch; invalid inputs fail cleanly.
  - GREEN: implement `godot/scripts/sim/opponent_generator.gd` using seeded RNG conventions (`seeded_rng.gd`); wire into `SeasonFlow` matchup construction.
  - Verify: suite green + coverage; commit `feat(sim): stat-budget opponent generator`.
- [x] Task: Stablemate generation for 2v2 (FR3, AC4) `2d4117b`
  - RED: extend `godot/tests/test_opponent_generator.gd` (or new `test_stablemate.gd`) — same species as player pet, stats slightly below player tier per config offset, complementary temperament selection rule, determinism, correct team assignment in BattleConfig for rounds 5–7.
  - GREEN: extend generator + `SeasonFlow` to build 2v2 teams (player + stablemate vs 2 opponents).
  - Verify: sim-level integration test of a 2v2 battle via `simulator.gd` with 4 combatants; commit `feat(sim): seeded stablemate for 2v2 team fights`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol: test coverage of changed files, announced test command, manual verification plan, user confirmation, git note, `[checkpoint: <sha7>]`, plan commit.

## Phase 3: Reward Draft [checkpoint: 4ca1985]

- [x] Task: 3-option deterministic food draft (FR6, AC6) `4ca1985`
  - RED: create `godot/tests/test_reward_draft.gd` — exactly 3 options per win in shapes A (2× one food), B (1+1 two foods), C (3× one food with deterministic rarer-type twist); options stable for same seed/round; claiming exactly one restocks `FoodInventory`; no double-dip; no draft offered after loss.
  - GREEN: implement `godot/scripts/sim/reward_draft.gd`; integrate into `SeasonFlow` win path (replacing/absorbing the old single `claim_reward` contract).
  - Verify: suite green; commit `feat(sim): deterministic 3-option reward draft`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol.

## Phase 4: Sim Collision Separation [checkpoint: 4e55dfd]

- [x] Task: Pet-vs-pet collision separation (FR4, AC5) `4e55dfd`
  - RED: create `godot/tests/test_collision_separation.gd` — two pets driven to the same point are deterministically separated (no overlap at any tick), separation respects arena bounds, replay determinism (identical MovedEvent streams for identical seeds), existing behaviors (chase/kite/timid retreat) unchanged; 2v2 surrounding behavior (both attackers can engage without stacking).
  - GREEN: implement deterministic repulsion in `simulator.gd`/`sim_pet.gd` (pure math, seeded-RNG-free where possible; body radius from config/stats).
  - Verify: full sim suite green; verify per-battle tick budget not inflated beyond threshold in a batch run; commit `feat(sim): deterministic collision separation`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol (note: sim change — run full regression + determinism replay test `test_deterministic_replay`).

## Phase 5: Season CLI & Difficulty Verification [checkpoint: ef7e620]

- [x] Task: Season CLI `run` (FR8, AC1) `e368d1b`
  - RED: create `godot/tests/test_season_cli.gd` — arg parsing (run/--seed/--config), full-season headless execution, per-round report format, byte-identical output across two runs with same seed, error exits for bad args.
  - GREEN: implement `godot/scripts/cli/season_cli_main.gd` (+ supporting `season_cli.gd`) following `battle_cli_main.gd` patterns.
  - Verify: `godot --headless --script res://scripts/cli/season_cli_main.gd -- run --seed 42` twice → identical output; commit `feat(cli): season run CLI with per-round reports`.
- [x] Task: Season CLI `batch` + difficulty report (FR8, AC11) `ef7e620`
  - RED: extend tests — batch aggregation (count, per-round player win rates, average ticks, stocks-used distribution), deterministic aggregation, report file output to `reports/`.
  - GREEN: implement `batch --count N --seed-base N` mode + report writer.
  - Verify: run batch and confirm round-1 win rate ≈ guaranteed and championship rate lands in the target band; commit `feat(cli): season batch mode and difficulty report`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol; AC11 report archived under `reports/`.

## Phase 6: Full-Loop UI Migration [checkpoint: 2617604]

- [x] Task: Season theme (FR7, AC8) `04228f8`
  - RED: create `godot/tests/test_season_theme.gd` — theme resource builds pixel-game StyleBoxes (chunky borders, rounded panels, button states) with no missing required styles.
  - GREEN: implement `godot/scripts/client/season_theme.gd` (code-drawn theme, colors matching creature art palette).
  - Verify: suite green; commit `feat(ui): cozy pixel-game season theme`.
- [x] Task: Season hub + matchup screen (FR7, AC8) `02bf2d8`
  - RED: create `godot/tests/test_season_hub_panel.gd` — round progress 1–7, stocks display, diet/branch summary, matchup card (opponent names, portraits, arena name, stocks reminder) driven purely by `SeasonFlow` state; no placeholder/mock data paths.
  - GREEN: implement `godot/scripts/client/season_hub_panel.gd` (+ scene wiring).
  - Verify: suite green; commit `feat(ui): season hub and matchup screens`.
- [x] Task: In-battle HUD (FR7, AC8) `1a61606`
  - RED: create `godot/tests/test_battle_hud.gd` — per-pet name + HP bar bound to battle state, round indicator, updates from battle events deterministically, correct 2v2 attribution.
  - GREEN: implement `godot/scripts/client/battle_hud.gd`; integrate into battle scene.
  - Verify: suite green; commit `feat(ui): in-battle HUD with names and HP bars`.
- [x] Task: Reward draft cards + run-end summary + retire SliceFlow (FR7, AC6, AC7, AC8) `2617604`
  - RED: create `godot/tests/test_season_panel_flow.gd` — full loop through panel: matchup → battle → 3-card draft (clickable, one-shot) → next round → run-end summary (rounds won, stocks left/lost, final diet branch; distinct champion vs defeat treatment); SliceFlow absence asserted (script no longer loadable); migrated panel has no slice_flow.gd references.
  - GREEN: implement draft cards + summary views; migrate `slice_flow_panel.gd` → season panel; **delete `godot/scripts/sim/slice_flow.gd`**; replace slice-specific tests with season equivalents.
  - Verify: `gd-tools test --coverage --min 80` full suite; grep confirms zero `slice_flow` references; commit `feat(ui): full season loop UI and SliceFlow retirement`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol (manual verification plan includes running the real game scene and completing a full season by hand).

## Phase 7: Arena Backdrops [checkpoint: efae27a]

- [x] Task: Backyard Meadow parallax arena (FR7, AC9) `5ef6aba`
  - RED: create `godot/tests/test_arena_backdrop.gd` — backdrop resource exposes layers (sky/far/mid/ground) per layer contract; meadow mapped to early rounds in `SeasonFlow`/client mapping.
  - GREEN: generate/assemble parallax art via ComfyUI pipeline (local, arenas-only per product.md; `$env:Path` + `comfy --json workflow run`); implement `godot/scripts/client/arena_backdrop.gd` with ParallaxBackground; wire into battle scene; clean horizontal battle-line floor alignment.
  - Verify: suite green; visual check via scene screenshot; commit `feat(art): backyard meadow parallax arena`.
- [x] Task: Tournament Hall arena + stage mapping (FR7, AC9) `5ef6aba`
  - RED: extend backdrop tests — hall mapped to late/championship rounds; mapping deterministic from config/round.
  - GREEN: generate hall art; wire stage→arena mapping (rounds 1–4 meadow, 5–7 hall or per config).
  - Verify: suite green; visual check; commit `feat(art): tournament hall parallax arena and stage mapping`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Per workflow checkpoint protocol.

## Phase 8: Final Verification & AC Sweep [checkpoint: 6f20588]

- [x] Task: Full acceptance-criteria sweep `d526dd7`
  - Run every AC verification: byte-identical CLI reruns (AC1), stocks semantics (AC2), generator determinism/pacing (AC3), 2v2 attribution (AC4), no-overlap + replay stability (AC5), draft contract (AC6), SliceFlow gone + suite green (AC7), placeholder-free UI pass (AC8), both arenas visible (AC9), config-driven behavior (AC10), difficulty report archived (AC11).
  - Verify: `gd-tools test --coverage --min 80`, `gd-tools lint`, `gd-tools format --check` all clean; commit `test(season): acceptance criteria sweep and final gates`.
- [x] Task: Docs & polish notes `0acb6ea`
  - Update `README.md` (season loop section, CLI usage) and any code-styleguide-relevant docs; ensure public functions documented.
  - Verify: docs diff review; commit `docs: tournament season loop documentation`.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - Final checkpoint per workflow: full-suite green + coverage gate + lint/format; manual verification plan (full season in the real game, champion and defeat paths); user confirmation; git note; `[checkpoint: <sha7>]`; plan commit.
## Phase: Review Fixes

- [x] Task: Apply review suggestions `5c73234`
  - High: hide legacy battle side-UI on the team path; Medium: config validation, reward seed keying, base-stats copies, arena-split dedup; quick Lows: dead code, stale docstrings, shared juvenile defaults, typed vars.
  - Verify: gd-tools test --coverage --min 80, gd-tools lint, gd-tools format --check all clean.
