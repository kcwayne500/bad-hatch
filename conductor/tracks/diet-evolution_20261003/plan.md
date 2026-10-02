# Plan: Diet-Based Evolution System

*Track ID: `diet-evolution_20261003`*

## Phase 1 — Diet System Core (TDD, headless) [checkpoint: e65bdb2]

- [x] Task: Write failing tests: `DietPoints` accumulation in `BattlePets.Sim`
      (food type enum, +10 points per feed, deterministic, no decay) [869a143]
- [x] Task: Implement `DietPoints` until green [869a143]
- [x] Task: Write failing tests: `FoodInventory` stock tracking
      (start with 3 of each, consume on feed, no negative stock) [e65bdb2]
- [x] Task: Implement `FoodInventory` until green [e65bdb2]
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 2 — Evolution Branch Determination (TDD, headless) [checkpoint: a03a91e]

- [x] Task: Write failing tests: branch determination logic
      (dominant diet wins, tie-break toward species lean, all 3 branches per species) [a03a91e]
- [x] Task: Implement `EvolutionBranch` enum + `determine_branch()` until green [a03a91e]
- [x] Task: Write failing tests: branch stat modifiers
      (Power: +30% atk/−10% spd, Speed: +30% spd/−10% hp, Tank: +30% hp+armor/−10% atk) [a03a91e]
- [x] Task: Implement `apply_branch_modifiers()` until green [a03a91e]
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 3 — RaiseState Integration (TDD, headless) [checkpoint: 3cff3d0]

- [x] Task: Write failing tests: `RaiseState` extended with diet points + food inventory
      (feed with food type consumes stock, adds diet points, advances day) [9159cb5]
- [x] Task: Extend `RaiseState` with diet system until green [9159cb5]
- [x] Task: Write failing tests: evolution trigger at juvenile→prime
      (after 3rd interval, pet evolves based on diet points, stats modified) [3cff3d0]
- [x] Task: Implement evolution trigger in `RaiseState` until green [3cff3d0]
- [x] Task: Write failing tests: `effective_stats()` includes branch modifiers
      (training bonus + branch modifier stack correctly) [3cff3d0]
- [x] Task: Update `effective_stats()` until green [3cff3d0]
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 4 — Slice Flow & Rewards (TDD, headless) [checkpoint: 0d7edfd]

- [x] Task: Write failing tests: `SliceFlow` grants food rewards after round wins
      (draft-pick reward includes food stock, player picks 1 of 3)
- [x] Task: Implement food reward in `SliceFlow` until green [0d7edfd]
- [x] Task: Write failing tests: diet points persist across battles in a run
      (feeding between rounds accumulates, evolution happens once)
- [x] Task: Implement diet persistence in `SliceFlow` until green [0d7edfd]
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md) [0d7edfd]

## Phase 5 — UI Integration [checkpoint: 651a5cb]

- [x] Task: Food inventory display (3 food types with stock counts) [012c9b7]
- [x] Task: Three feed buttons (meat/fish/grain), disabled when out of stock [012c9b7]
- [x] Task: Lean indicator (subtle text when one diet group >50% of total) [012c9b7]
- [x] Task: Evolution reveal moment (branch name + stat changes at juvenile→prime) [012c9b7]
- [x] Task: Battle screen shows evolved form name and stats [651a5cb]
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md) [651a5cb]

## Phase 6 — Acceptance & Track Close [checkpoint: 96b0bd7]

- [x] Task: Run all 8 spec acceptance criteria checks; record results in plan notes [96b0bd7]
- [x] Task: Update `workflow.md` Development Commands if needed [af2c11e]
- [x] Task: Strengthen `code_styleguides/gdscript.md` with the coverage-injection
      and parse-check rules this track hit [see note]
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md) [af2c11e]

## Phase: Review Fixes

Raised by `conductor-review` after the track was closed. Findings and
suggested diffs are in the git note on the review commit.

- [x] Task: Critical — close the raising interval from the action count so a
      player can actually reach prime (`advance_interval` was test-only)
- [x] Task: High — thread species from the panel so the hamster the player sees
      is not named a Feral Fox [3752bd5]
- [x] Task: Medium — give the starter non-zero armor so TANK's +30% is real [3752bd5]
- [x] Task: Medium — add `Branch.NONE` so `evolution_branch` has no lying default [b6be11e]
- [ ] Task: Medium — normalize LF endings and add `.gitattributes` (**deferred**:
      398 tracked files contain CRLF and 494 are LF-only, so this is a
      repo-wide diff unrelated to this track and needs its own decision)
- [x] Task: Low — drop the unreachable early return in `determine_branch` [b6be11e]
- [x] Task: Low — remove the never-read `PetConfig.species` field [b6be11e]
- [x] Task: Low — correct the `restock_food` docstring [b6be11e]
- [x] Task: Low — document that `advance_interval` is a boundary marker, not a
      time step (deliberately does NOT advance the day) [3752bd5]
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
