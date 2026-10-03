# Implementation Plan — Procedural Art Pipeline

Phases are ordered so that every risky unknown is retired before work depends on
it. Phases 1–3 build and modify the vendored C# generator; Phase 4 is the only
phase that changes battle-pets' own runtime code; Phase 5 is manual art direction;
Phase 6 wires the art into the game; Phase 7 closes the track against the spec.

TDD applies per `conductor/workflow.md` wherever code is written. Phases 1–3 are
C#, so their tests live in the PPC core harness rather than `gd-tools`; Phase 5
is curation and has no test cycle, which is called out in its phase.

## Phase 1 — Vendored Generator

- [~] Task: Vendor PPC Core at `tools/ppc/` pinned to a known upstream commit
  - [ ] Copy `addons/procedural_creatures/Core` and `tools/core_harness` into
        `tools/ppc/`, recording the upstream commit sha and source URL in-tree
  - [ ] Add `THIRD_PARTY_NOTICES.md` carrying PPC's MIT notice, the fdlibm notice
        and the PCG notice (vendoring inherits all three)
  - [ ] Extend `.gitignore` to exclude `tools/ppc/bin` and `tools/ppc/obj`
- [ ] Task: Prove the vendored copy builds and is self-contained
  - [ ] `dotnet build -c Release` succeeds offline with no reference to the
        original checkout
  - [ ] Core harness reports 17/17 passing from `tools/ppc/`
- [ ] Task: Add a bake entry point to the vendored harness
  - [ ] A CLI verb that accepts a genome JSON path, a clip list and an output
        directory, and reports what it produced
  - [ ] Fails loudly on a missing or malformed genome rather than emitting
        partial art
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 2 — KO Clip

The one piece of genuine uncertainty in the track, done before anything depends
on it. PPC has no death animation; a real one is added rather than faking `ko`
from a sleep animation.

- [ ] Task: Failing test — a `Down` clip distinct from `RestEnter` and `Sleep`
  - [ ] Assert `ClipKind.Down` exists and exports frames
  - [ ] Assert its frame hashes differ from `RestEnter` and `Sleep` for one genome
  - [ ] Confirm the test fails to compile or fails, for the right reason
- [ ] Task: Implement `ClipKind.Down` and the collapse behavior
  - [ ] Add the enum member and a collapse behavior in the motor, reusing the
        existing one-shot anticipation/strike/hold/recovery envelope
  - [ ] Collapse is terminal: it does not return to idle on its own
  - [ ] Re-run the harness — 17/17 plus the new test
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 3 — Bake Tool

- [ ] Task: Bake one genome to an atlas and manifest
  - [ ] Clips `idle`, `walk`, `attack` (`Action`), `hurt` (`Hit`), `ko` (`Down`)
  - [ ] Direction 0 (east) only; left facing is an in-engine flip
  - [ ] 12 fps, frames derived from clip duration
  - [ ] Manifest records per-clip `fps`, `loop`, `frameCount` and per-frame
        `durationMs`, plus the native frame size
- [ ] Task: Failing test — bake reproducibility
  - [ ] Bake one genome twice; assert the atlas bytes and manifest bytes are
        identical
  - [ ] Confirm red before any determinism work
- [ ] Task: Make the bake deterministic
  - [ ] No time, hash-order or environment input may reach the render path
  - [ ] Confirm green, then re-run the full harness
- [ ] Task: Confirm atlas pages stay well under Godot's 16,384 texture limit
  - [ ] Record the chosen native resolution and the resulting page dimensions
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 4 — Atlas-Backed SpriteFramesBuilder

The only phase that changes battle-pets' runtime code. Backward compatibility is
mandatory: the existing ComfyUI art and its tests must keep working untouched.

- [ ] Task: Failing tests — atlas loading
  - [ ] `SpriteFramesBuilder` builds a `SpriteFrames` from an atlas + manifest with
        the correct per-clip frame counts
  - [ ] Per-frame `durationMs` is honoured where present, with a flat `fps`
        fallback
  - [ ] Pre-existing loose-PNG directory behaviour is unchanged — the current
        art-pipeline tests stay green unmodified
- [ ] Task: Implement the `AtlasTexture` path
  - [ ] Detect an atlas layout from the manifest and build sub-regions rather than
        loading per-frame files
  - [ ] Keep the loose-PNG path intact behind the same entry point
  - [ ] Tests green; lint and format clean
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 5 — Genome Curation and Bake

Manual art direction. There is no test cycle here and pretending otherwise would
be dishonest; the gate is the checklist plus human sign-off.

- [ ] Task: Run the Workshop and curate 8 genomes
  - [ ] Fox juvenile, then Feral / Swiftpaw / Bristlecoat
  - [ ] Hamster juvenile, then Brawler / Zoomer / Armored-Ball
  - [ ] Commit each genome JSON to `godot/art/procedural/<Creature>/`
- [ ] Task: Bake all 8 creatures
  - [ ] Output to `godot/art/procedural/<Creature>/` as atlas + manifest
  - [ ] Re-run the bake for one creature and confirm byte-identical output
  - [ ] Record total committed art size; must stay under 5 MB
- [ ] Task: Write the per-creature art checklist and sign it off
  - [ ] Reads as its species at arena distance
  - [ ] The three branches of a species are mutually distinguishable by silhouette
  - [ ] Scale is consistent across the roster
  - [ ] Named human sign-off recorded in the track
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 6 — In-Game Wiring

- [ ] Task: Failing tests — species and branch art resolution
  - [ ] Fox juvenile resolves to fox juvenile art; fox evolved resolves to its
        branch art
  - [ ] Hamster juvenile and all three hamster branches resolve correctly
  - [ ] The displayed sprite changes when `has_evolved()` flips
  - [ ] Confirm red for the right reason
- [ ] Task: Replace the hardcoded player-art constant with a lookup
  - [ ] Resolve from `raise.species` and `raise.evolution_branch`
  - [ ] Opponent art paths are untouched
- [ ] Task: In-engine nearest-neighbour scaling
  - [ ] `Sprite2D` scale is `640 / native` with `TEXTURE_FILTER_NEAREST`
  - [ ] Confirm a baked creature occupies the same on-screen footprint as the
        current 640×640 art — no arena layout shift
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 7 — Acceptance & Track Close

- [ ] Task: Encode the spec's acceptance criteria as tests where they are automatable
  - [ ] Criteria 1–4 and 6–7 as automated checks
  - [ ] Criteria 3 and 5 via the CLI reproducibility and roster checks
  - [ ] Criteria 8 and 9 confirmed by sign-off and the final gate
- [ ] Task: Run the final gate
  - [ ] Full suite passes, coverage ≥ 80%, lint and format clean
  - [ ] CLI battle regression unchanged
  - [ ] Confirm the ComfyUI art is untouched and still loads as a fallback
- [ ] Task: Update `metadata.json`, `tracks.md`, and write the close-out note
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)
