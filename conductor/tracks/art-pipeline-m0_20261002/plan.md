# Implementation Plan: Art Pipeline Milestone Zero

Track: `art-pipeline-m0_20261002` · Spec: [spec.md](./spec.md)

> Note on methodology: this track is art/tooling-heavy. Where pipeline *scripts*
> are written, workflow.md's Red→Green discipline applies (test/reachability
> scripts before pipeline scripts). Art-production tasks carry **manual visual
> verification** through the phase checkpoint protocol instead of unit tests.

## Phase 1 — Tooling & Unity Bootstrap

- [ ] Task: Install comfy-cli and verify the ComfyUI API path (Red→Green:
      reachability script first)
  - [ ] Install `comfy-cli` via `py -m pip install comfy-cli`; verify
        `comfy --version` on PATH
  - [ ] Write ComfyUI API reachability script (drives the local Desktop
        instance headlessly, saves a test render into `art/`)
  - [ ] Script runs green against the local instance
- [ ] Task: Verify Unity CLI agent bridge (tech-stack primary path)
  - [ ] Unity CLI installed; `unity command`/`unity eval` executes against a
        project
- [ ] Task: Create Unity 6.3 LTS 2D project (`unity/BattlePets`)
  - [ ] 2D Animation + 2D PSD Importer packages installed
  - [ ] Unity-appropriate .gitignore in place
  - [ ] Layered-sprite import path verified (PSD import smoke test)
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 2 — Style Bake-off

- [ ] Task: Write the hamster critter prompt brief (cozy real-animal,
      right-facing profile, 1024px canvas)
- [ ] Task: Write bake-off grid script — same prompt × 4 local models
      (Qwen-Image 2.1 int8, Z-Image Turbo, Krea2 turbo int8, SDXL Turbo) ×
      4 seeds; outputs into `art/bakeoff/` with model/seed metadata
- [ ] Task: Generate gallery; present side-by-side to user for anchor pick
- [ ] Task: Lock anchor model + style prompt into
      `art/workflows/style-anchor.json`; commit
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 3 — Hamster Master & Parts

- [ ] Task: Generate style-locked whole master — right-facing profile,
      DINOv3 reference conditioning; iterate until user approves
- [ ] Task: Hybrid part generation — regenerate body, head, legs, tail with
      the whole master as style/structure reference; user approves each part
      set
- [ ] Task: BiRefNet cutout → layered PNGs (`hamster_base_<part>.png`);
      commit approved masters to `art/species/hamster/`
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 4 — Rig & Proof Animations

- [ ] Task: Import layered hamster into Unity; build the shared ~25-bone
      critter Skeleton2D rig template + mesh deform weights (bone set
      designed for the full 12-anim list)
- [ ] Task: Hand-key the 5 proof animations (idle, walk, melee-attack, hurt,
      KO); wire Animator state machine
- [ ] Task: Proof scene — hamster plays all 5 anims; user reviews in-editor
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 5 — Fox Retarget Proof

- [ ] Task: Fox master + parts through the locked pipeline (same workflows,
      fox prompt/reference; user approves visuals)
- [ ] Task: Retarget fox onto the shared critter rig — zero re-rigging;
      adjust weights only where proportions differ
- [ ] Task: Fox plays all 5 anims; document retarget friction/learnings for
      the pipeline doc
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 6 — Acceptance Verification & Track Close

- [ ] Task: Run all 7 spec acceptance criteria checks; record results in
      plan notes
- [ ] Task: Update `workflow.md` Development Commands with real comfy/unity
      commands
- [ ] Task: Reproducibility audit — every committed master regenerates from
      its versioned workflow
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)
