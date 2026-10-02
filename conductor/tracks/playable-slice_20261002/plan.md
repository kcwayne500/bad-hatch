# Plan: Playable Vertical Slice — "Raise & Arena" (MVP)

*Track ID: `playable-slice_20261002`*

## Phase 1 — Raise Model (TDD, headless)

- [x] Task: Write failing tests: `RaiseState` in `BattlePets.Sim`
      (hunger/energy meters, feed restores, train boosts stat + costs energy,
      day advances on actions, floor/ceiling rules)
- [x] Task: Implement `RaiseState` until green
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 2 — Art Prep & Unity Import

- [x] Task: Export fox + hamster state frame sequences → Unity-ready sprite
      strips (pipeline scripts)
- [x] Task: Write `art/scripts/recolor_variant.py` (hue-shift fox → 2
      opponents) — visual check
- [x] Task: `SliceAnimBuilder.cs` (editor script): builds AnimationClips +
      prefab per pet from strips
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 3 — Raise Scene

- [ ] Task: Unity scene: fox display (squash-idle + action feedback), meters,
      feed/train buttons, day indicator
- [ ] Task: Bridge eval round-trip: Unity consumes `RaiseState` updates (no
      logic in Unity scripts)
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 4 — Battle Presentation

- [ ] Task: Write failing tests: sim battle → event stream mapping
      (attack→attack anim, hp drop→hurt, ko→ko) in sim tests
- [ ] Task: Implement event stream mapping until green
- [ ] Task: Battle scene: health bars both sides, battle log line, blob
      shadows, event-driven animation playback
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 5 — Ladder Flow

- [ ] Task: 3 opponent configs (hamster / fox variant / champion stats) wired
      to `BattlePets.Sim`
- [ ] Task: Name screen (default "Rusty"), victory screen, defeat → retry,
      slice-complete screen
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 6 — Acceptance & Track Close

- [ ] Task: Run all 5 spec acceptance criteria checks; record results in
      plan notes
- [ ] Task: Update `workflow.md` Development Commands with slice build/run
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)
