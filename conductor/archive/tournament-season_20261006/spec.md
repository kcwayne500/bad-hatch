# Spec: Tournament Season Loop

- **Track ID:** `tournament-season_20261006`
- **Type:** Feature
- **Branch:** `tournament-season_20261006`
- **Status:** approved
- **Depends on:** playable-slice_20261002 (SliceFlow, RaiseState, food inventory), procedural-art-bake_20261004 (baked creature atlases + recolor pipeline)

## Overview

The current playable slice is a fixed 3-rung ladder (`slice_flow.gd`) with a single-choice food reward and a log-style battle view. This track replaces it with the real **run spine** of the game: a 7-round tournament season with stocks, a deterministic 3-option food draft, seeded opponents scaled to the player's build, 2v2 team fights in the late bracket, deterministic body-collision separation in the sim, and a polished full-loop UI (season hub → matchup → battle HUD → reward draft → run summary). Arena backdrops (Backyard Meadow / Tournament Hall) come from the proven ComfyUI pipeline (non-creature art only). A headless season CLI verifies determinism and difficulty pacing via batch win-rate reports.

Everything remains deterministic: identical seed → identical season. The sim stays engine-independent and headless-testable.

## Functional Requirements

### FR1 — SeasonFlow (replaces SliceFlow)
- New pure-logic class `SeasonFlow` (RefCounted, no scene-tree deps) owning: bracket state, stocks, per-round matchups, reward drafts, and run-end state.
- 7 rounds: rounds 1–4 are solo 1v1; rounds 5–7 are 2v2 (player + stablemate vs 2 opponents).
- Stocks: player starts with **2 stocks**. On a round loss, the same round is retried and **1 stock is spent**. The run ends when: stocks reach 0 after a loss, **or** the player loses the championship match (round 7).
- Win a round → advance to next round; winning round 7 → season champion, run ends in victory.
- `slice_flow.gd` is retired (deleted); `slice_flow_panel.gd` is migrated onto `SeasonFlow`. Existing slice-specific tests are replaced by season equivalents.
- Determinism: season state transitions derive from the seed and player inputs only; same seed + same actions → identical season.

### FR2 — Seeded opponent generation (ghost stat budget)
- Opponent stats are generated from a **stat budget relative to the player pet's BASE juvenile stats** (see amendment below) multiplied by a per-round growth factor (round 1 ≈ ×1.0 → round 7 ≈ ×1.6), configured in the season JSON config.
- Budget-to-stat conversion is deterministic (seeded RNG, same seeded-RNG conventions as the sim) and distributes the budget into HP / attack / cooldown / speed / range / armor / dodge per archetype.
- The budget envelope keeps opponents plausible as "a real player's week-N pet"; AI-filler composition is invisible to the player.
- **Amendment 2026-10-06 (user, twice):** (1) the budget anchors to the pet's BASE stats, not effective stats — anchoring to effective stats scaled enemies up with every training session and evolution, making raising mathematically irrelevant ("i always win without doing anything"). (2) The ramp is an early-pressure curve (t^0.4, configurable `stat_budget.power`) reaching base parity by round 3: a never-raised pet dies around rounds 2-3 (500-season batch: R2 76%, R3 19% attempt win rates, 0% champions), so raising is mandatory; a trained/evolved pet rides well above the knee. Stablemates stay relative to effective stats.
- Difficulty pacing target: round 1 a near-guaranteed win, ramping to a hard, roughly coin-flip championship. Verified with the season CLI (FR8) batch reports.

### FR3 — 2v2 team fights & stablemate
- Rounds 5–7 spawn the player's pet plus a **seeded stablemate** (same species as the player's pet, recolor variant for visual distinction, temperament that complements the player's, stats slightly below the player's tier) vs 2 seeded opponents.
- Team logic uses the existing `BattleConfig` team arrays and the existing targeting model (Clever picks weakest enemy; others pick by distance).

### FR4 — Deterministic collision separation (sim)
- Add pet-vs-pet collision separation to the simulator: pets exert deterministic repulsion when overlapping or within a minimum body radius, so creatures jostle and can surround targets in 2v2 without stacking on one point.
- Pure deterministic math (no physics engine, no randomness beyond the seeded RNG); replay-identical and headless-testable.
- Existing movement AI (chase, ranged kiting, Timid retreat, Clever targeting) and range-gated attacks are unchanged.
- Spawn placement offsets the two teams in depth (team A on a northern line, team B on a southern line, deterministic — no RNG) so 1v1 engagements run diagonally across the arena and depth-wise temperament behavior is visible in the bird's-eye view. (Amended 2026-10-06 at user request.)

### FR5 — Data-driven season config
- Season tuning lives in a versioned JSON config (e.g. `godot/samples/season_config.json`): bracket shape, rounds, stat-budget base + per-round growth factors, stablemate stat/tier offsets, reward drafts, stocks count.
- Sim/logic consume the config at runtime; defaults are sane if fields are absent; the file is committed and documented.

### FR6 — Reward draft
- After each round win (before the next round), present a deterministic **3-option food-only draft**:
  - Option A: 2 units of one food type.
  - Option B: 1 + 1 units of two food types.
  - Option C: 3 units of one food type with a deterministic rarer-type twist.
- Options are derived from the seed; picking one restocks `FoodInventory`; picking is a one-shot (no double-dip), mirroring the existing `claim_reward` contract.
- Items / shed-treat reward pools are explicitly deferred until those systems exist.

### FR7 — Full-loop UI (no placeholders)
- Cozy pixel-game theme (chunky borders, rounded panels, game-y buttons) built with Godot StyleBoxes/theme — code-drawn, matching the procedural creature art.
- Season hub: round progress (1–7), stocks display, diet/branch summary of the pet.
- Matchup screen per round: opponent name(s) + recolor portrait, arena name, stocks reminder.
- **In-battle HUD**: name + HP bar per pet, round indicator; readable at 1× speed.
- Reward draft: 3 clickable cards with food icons and amounts.
- Run-end summary: rounds won, stocks left/lost, final diet branch; distinct champion vs defeat treatment.
- Arena backdrops: AI-painted bird's-eye floors for Backyard Meadow + Tournament Hall (ComfyUI local pipeline; arenas/UI only, creatures stay procedural), mapped to early/late bracket stages; clean horizontal battle-line floor.

### FR8 — Season CLI
- New headless CLI `godot/scripts/cli/season_cli_main.gd` following the battle CLI pattern:
  - `run --seed N [--config res://samples/season_config.json]` — simulates a full AI-vs-AI season, printing per-round reports (winner, ticks, KO counts, stocks state).
  - `batch --count N --seed-base N` — aggregate season win-rate reports (rounds 1–7 player win rates) for difficulty verification.

## Non-Functional Requirements

- **Determinism:** same seed → identical season and battle replays; sim never touches engine RNG; no nondeterministic container/dict iteration in generated or sim code.
- **Engine independence:** SeasonFlow, opponent generation, reward drafts, collision logic stay in engine-independent GDScript classes, unit-testable headless (`scripts/sim` conventions).
- **Testability/coverage:** >80% coverage on all new sim/logic code; TDD per workflow.md (tests precede implementation); every acceptance criterion maps to at least one test or scripted verification.
- **Performance:** 2v2 battles with collision separation must complete within the current per-battle tick budget used by batch runs (no pathological tick inflation).
- **Style:** pass `gd-tools lint` and `gd-tools format --check`; public functions documented; parse-check new scripts before suite runs.
- **Art provenance:** creature art stays 100% procedural; ComfyUI used only for arena/UI art per product.md.

## Acceptance Criteria

- **AC1** — A full season runs headlessly from a seed: `season_cli_main.gd run --seed 42` completes 7 rounds (with retries consuming stocks) and prints per-round reports; running it twice produces byte-identical output.
- **AC2** — Stocks: a defeat at any round decrements a stock and retries the same round; the 2nd post-start loss ends the run with a defeat summary; a round-7 loss ends the run as champion-failed (distinct outcome recorded).
- **AC3** — Opponent stats are a deterministic function of (seed, round, player effective stats, config); round-1 opponents are beatable by a fresh pet in ~all batch runs; championship rounds hover near the target win-rate band in batch reports.
- **AC4** — Rounds 5–7 are 2v2: player + same-species recolored stablemate with complementary temperament vs 2 opponents; battle reports show 4 combatants and correct team attribution.
- **AC5** — Collision separation: two pets whose pathing would overlap are deterministically pushed apart (no position overlap at any tick); replays are identical before/after the same input sequence; existing sim tests still pass.
- **AC6** — Reward draft: each round win yields exactly 3 deterministic options in the specified A/B/C shapes; claiming exactly one restocks inventory; options cannot be re-claimed; draft content is stable for the same seed/round.
- **AC7** — SliceFlow is fully replaced: no `slice_flow.gd` in the tree; the panel runs the full season loop; all former slice coverage has a season equivalent; the full suite passes with the coverage gate.
- **AC8** — UI is placeholder-free: season hub, matchup screen, in-battle HP/name HUD, 3-card reward draft, and run-end summary are all present, themed, and driven by real state (no mock data paths).
- **AC9** - Arena presentation: battles render on a bird's-eye painted floor that fills the screen (Digimon World Championship style; amended 2026-10-06 from side-view parallax bands at user request): one full-screen top-down floor texture per arena (meadow for early rounds, hall for late/championship), no sky or horizon; each combatant stands on a code-drawn team ring (team A blue, team B red); pets are placed by depth (world y maps down the floor) and z-sorted by depth; the battle log renders in a framed box at the top; creatures remain procedural art. Spawn lines are offset in depth (team A north, team B south) so temperament-driven movement — retreat, kiting, chase — is visibly directional.
- **AC10** — Season config JSON drives bracket shape/budgets/rewards; editing a value in the config changes season behavior (verified by a config-parsing test and a CLI spot-check).
- **AC11** — Difficulty tuning report: batch CLI output showing round-by-round player win rates consistent with the ramp target, archived in `reports/`.

## Out of Scope

- Items and shed-treat reward pools (until items exist).
- Shed / retirement / career records / breeding / persistence (later meta tracks).
- Aging / life stages / interval action economy / injury ladder (separate track).
- Temperament behaviors beyond existing Timid/Clever (separate track); stance lever.
- New species, new arenas beyond the two, mobile, multiplayer, ranked.
- Rigid-body physics, knockback impulses, obstacles/terrain in the arena.
- Audio/music (later polish track).
