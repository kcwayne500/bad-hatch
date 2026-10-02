# Plan: Playable Vertical Slice — "Raise & Arena" (MVP)

*Track ID: `playable-slice_20261002`*

## Phase 1 — Raise Model (TDD, headless)

- [x] Task: Write failing tests: `RaiseState` in `BattlePets.Sim`
      (hunger/energy meters, feed restores, train boosts stat + costs energy,
      day advances on actions, floor/ceiling rules)
- [x] Task: Implement `RaiseState` until green
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 2 — Art Prep & Unity Import

- [x] Task: Export fox + hamster state frame sequences → Unity-ready sprite
      strips (pipeline scripts)
- [x] Task: Write `art/scripts/recolor_variant.py` (hue-shift fox → 2
      opponents) — visual check
- [x] Task: `SliceAnimBuilder.cs` (editor script): builds AnimationClips +
      prefab per pet from strips
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 3 — Raise Scene

- [x] Task: Unity scene: fox display (squash-idle + action feedback), meters,
      feed/train buttons, day indicator
- [x] Task: Bridge eval round-trip: Unity consumes `RaiseState` updates (no
      logic in Unity scripts)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 4 — Battle Presentation

- [x] Task: Write failing tests: sim battle → event stream mapping
      (attack→attack anim, hp drop→hurt, ko→ko) in sim tests
- [x] Task: Implement event stream mapping until green
- [x] Task: Battle scene: health bars both sides, battle log line, blob
      shadows, event-driven animation playback
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 5 — Ladder Flow

- [x] Task: 3 opponent configs (hamster / fox variant / champion stats) wired
      to `BattlePets.Sim`
- [x] Task: Name screen (default "Rusty"), victory screen, defeat → retry,
      slice-complete screen
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 6 — Acceptance & Track Close

- [x] Task: Run all 5 spec acceptance criteria checks; record results in
      plan notes
- [x] Task: Update `workflow.md` Development Commands with slice build/run
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Acceptance Criteria Results (2026-10-02)
1. UI-only raise->ladder playthrough: PASS (FlowSceneBuilder headless: 'OK: playthrough complete, player=Rusty')
2. Same seed = identical transcripts: PASS (DeterministicReplayTests, structural ViewCommand equality)
3. Fox idle/walk/attack/hurt/ko in-scene + hamster opponent: PASS (5 Fox anims + 4 prefabs built; triggers fired in playthrough)
4. Feed/train visibly change state + battle stats: PASS (SliceSceneBuilder round-trip + NextBattle EffectiveStats test)
5. Win -> slice-complete, loss -> retry: PASS (SliceFlowTests + EndPanel/Retry wired)

Sim tests: 78/78 green. Commits: 711e5fd, 961eddb, b7026b3, 136d244, cfd3c63, 7e494f8, 7024d2e, bc07853, fb124f6.

## Review Fixes (post-close review)
- [x] High: SliceFlowController.Update double-advance — ladder skipped a battle in play mode (guard: finished battle only consumed while BattlePanel active).
- [x] Medium: BattleController one-shot anim dedup — attack/hurt/ko now always retrigger (auto-return to idle was never reflected in LastAnim).
