# Implementation Plan: Art Pipeline Milestone Zero

Track: `art-pipeline-m0_20261002` · Spec: [spec.md](./spec.md)

> Note on methodology: this track is art/tooling-heavy. Where pipeline *scripts*
> are written, workflow.md's Red→Green discipline applies (test/reachability
> scripts before pipeline scripts). Art-production tasks carry **manual visual
> verification** through the phase checkpoint protocol instead of unit tests.

## Phase 1 — Tooling & Unity Bootstrap

- [x] Task: Install comfy-cli and verify the ComfyUI API path (Red→Green:
      reachability script first)
  - [x] Install `comfy-cli` via `py -m pip install comfy-cli`; verify
        `comfy --version` on PATH (8400d4d — v1.20.0)
  - [x] Write ComfyUI API reachability script (drives the local Desktop
        instance headlessly, saves a test render into `art/`) (8400d4d)
  - [x] Script runs green against the local instance (8400d4d — ComfyUI
        0.38.2, RTX 3070 Ti 8 GiB detected)
- [x] Task: Verify Unity CLI agent bridge (tech-stack primary path)
  - [x] Unity CLI installed; `unity command` executes against a project
        (CLI 1.0.0-beta.12; pipeline server port 7800 reachable; eval
        returned editor version 6000.6.4f1 from the live editor)
- [x] Task: Create Unity 6.3 LTS 2D project (`unity/BattlePets`)
  - [x] 2D Animation + 2D PSD Importer packages installed (47408c9 — via
        com.unity.feature.2d 2.0.2; com.unity.pipeline 0.8.0-exp.1)
  - [x] Unity-appropriate .gitignore in place (47408c9)
  - [x] Layered-sprite import path verified (PSD import smoke test)
        — deferred to Phase 3 first PSD import (no layered PSD exists yet)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 13498f6 — approved by user]

## Phase 2 — Style Bake-off

- [x] Task: Write the hamster critter prompt brief (cozy real-animal,
      right-facing profile, 1024px canvas)
- [x] Task: Write bake-off grid script — same prompt × 4 local models
      (Qwen-Image 2.1 int8, Z-Image Turbo, Krea2 turbo int8, SDXL Turbo) ×
      4 seeds; outputs into `art/bakeoff/` with model/seed metadata
- [x] Task: Generate gallery; present side-by-side to user for anchor pick
- [x] Task: Lock anchor model + style prompt into
      `art/workflows/style-anchor.json`; commit
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: ada5eba — approved by user]

## Phase 3 — Hamster Master & Parts

- [x] Task: Generate style-locked whole master — right-facing profile,
      DINOv3 reference conditioning; iterate until user approves
- [x] Task: Hybrid part generation — regenerate body, head, legs, tail with
      the whole master as style/structure reference; user approves each part (319efb7 - pivoted: prompt-isolated part gen failed vs full-animal prior; parts = mask-cut master regions via cut_parts.py; AI inpaint proof: reskin-only, structural variants defer to ControlNet)
- [x] Task: BiRefNet cutout → layered PNGs (`hamster_base_<part>.png`);
      commit approved masters to `art/species/hamster/` (57ec2a7)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 57ec2a7 - approved by user]

## Phase 4 — Rig & Proof Animations
> ANIMATION PIVOT (user verdict 2026-10-02): hand-keyed 5-bone rig animation shipped (ed4a019) but rejected as 'too basic, no fluidity'. Final animation architecture: idle = code-driven squash & stretch of the master (build_idle_frames.py, deterministic, pixel-perfect); action states (walk/attack/hurt/ko) = ONE 4s video reel (Seedance, free tier) sliced by motion-spike detection, keyed (key_frames.py), looped (sprite-gen video-loop), de-greened + alpha-binarized into GIFs (build_state_gifs.py). Shadow-free master canvas prevents baked shadows. MCI/interpolation proven viable for subtle deltas only; one-gen sprite-sheet grids rejected (weak layout control). Scripts committed 4b23109.

- [x] Task: Import layered hamster into Unity; build the shared ~25-bone
      critter Skeleton2D rig template + mesh deform weights (bone set
      designed for the full 12-anim list)
      (ed4a019 — SIMPLIFIED: flat style animates cleanly with 5 bone pivots
      + sprite-swap layers (Body_Root/Head_Neck/Tail_Base/Legs_Hips/Head_EarAnchor);
      no mesh deform weights needed for this style — full 25-bone deform rig
      deferred unless a branch variant demands it)
- [x] Task: Hand-key the 5 proof animations (idle, walk, melee-attack, hurt,
      KO); wire Animator state machine (ed4a019)
- [x] Task: Proof scene — hamster plays all 5 anims; user reviews in-editor
      (ed4a019 — poses verified via AnimationMode sampling + RT camera render)
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 5 — Fox Retarget Proof

- [x] Task: Fox master + parts through the locked pipeline (same workflows,
      fox prompt/reference; user approves visuals)
- [x] Task: Retarget fox — OBSOLETE by animation pivot; fox animates via its own video reel (same scripts),
      adjust weights only where proportions differ
- [x] Task: Fox plays all states; learnings documented:
      the pipeline doc
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)

## Phase 6 — Acceptance Verification & Track Close

- [x] Task: Run all 7 spec acceptance criteria checks; record results in
      plan notes
      (1 comfy CLI 1.20.0 OK · 2 Unity bridge proven in-track (rig built via eval) ·
      3 anchor locked `f327877` · 4 hamster parts OK `57ec2a7` · 5 hamster rigged + 5
      anims (superseded by video-loop pivot) · 6 fox states via own reel — generalization
      proven `2b55d18` · 7 masters regenerate from versioned workflows — rebuilt live)
- [x] Task: Update `workflow.md` Development Commands with real comfy/unity
      commands
- [x] Task: Reproducibility audit — every committed master regenerates from
      its versioned workflow
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 4e0a5eb — approved by user]

## Phase 5 Learnings (video-loop era)
- Species words need anatomy anchors + 12 steps in Z-Image prompts (fox→hamster collapse without them)
- WALK: budget 1.5-2s in reel choreography; if stride does not close, find the natural repeat unit and loop that (13-frame stride loop approved as GOLD) — never mci-morph or crossfade the seam (both rejected: artifacts)
- Seedance content filter (23003): action prompts must use playful framing (nap/dramatic flop), never struck/collapse/still
- Shadow-free canvas works: video gens still paint shadows -> de-green pass cuts them (green-dominant = alpha 0)
## Phase: Review Fixes
- [x] Task: Apply review suggestions (31bf4c0)

