# Specification: Art Pipeline Milestone Zero

- **Track ID:** `art-pipeline-m0_20261002`
- **Type:** MVP / Bootstrap
- **Status:** Approved (v1 — drafted from the art-pipeline design session; design decisions recorded in `conductor/product.md` "Art Pipeline (milestone zero design)" and "Species Roster (v0)")

## Overview

Prove the entire AI-art-to-Unity pipeline end-to-end on one critter (hamster),
establishing the repeatable production path every demo species will follow.
This is the project's milestone zero: no further content production continues
until one pet is alive, animated, and the process is demonstrably repeatable
on a second species (fox) with zero re-rigging.

## Functional Requirements

- **FR1 — Tooling bootstrap:** Install `comfy-cli` (currently absent; `pip`
  also absent — install via `py -m pip`), and verify it can drive the local
  ComfyUI Desktop instance (HTTP API, localhost) headlessly. Verify the Unity
  CLI agent bridge (`unity command`/`unity eval`) per `tech-stack.md`.
- **FR2 — Unity project bootstrap:** Create the Unity 6.3 LTS 2D project
  (`unity/BattlePets`) with the 2D Animation and 2D PSD Importer packages;
  verify the layered-sprite import path.
- **FR3 — Style bake-off:** Generate the same hamster critter prompt × 4
  local models (Qwen-Image 2.1 int8, Z-Image Turbo, FLUX.2-Krea 2 turbo int8,
  SDXL Turbo) × N seeds into `art/bakeoff/`. Present a side-by-side gallery.
  **The user picks the style anchor.** Anchor model + style prompt are locked
  into `art/workflows/style-anchor.json`.
- **FR4 — Style-locked hamster master:** Whole-body right-facing profile of
  the hamster base form generated with the anchor model + DINOv3 reference
  conditioning; reproducible (workflow JSON + prompt + seed committed).
- **FR5 — Hybrid part generation:** Regenerate parts (body, head, legs, tail)
  using the approved whole master as style/structure reference; cut out with
  BiRefNet into layered PNGs; naming `hamster_base_<part>.png`.
- **FR6 — Shared critter rig:** Build the shared ~25-bone critter Skeleton2D
  rig template in Unity; rig the hamster with mesh deform weights; the bone
  set must be designed for the full 12-anim list (product.md), not just the
  5 proof animations.
- **FR7 — Proof animations:** Hand-key idle, walk, melee-attack, hurt, and
  KO on the rig; wire an Animator state machine; hamster plays all five in a
  Unity proof scene.
- **FR8 — Retarget proof:** Generate the fox through the same locked pipeline
  (master → parts → cutout) and retarget it onto the shared critter rig with
  **zero re-rigging** (weight/adjustment tweaks allowed, no bone rebuilds);
  all 5 anims play on the fox.
- **FR9 — Conventions:** `art/` repo tree (`workflows/`, `bakeoff/`,
  `species/<name>/`, `ui/`); workflow JSONs + prompt templates + seeds
  versioned in-repo; `bakeoff/` git-ignored; approved masters committed.

## Non-Functional Requirements

- **Reproducibility:** every committed master must be regenerable from its
  versioned workflow + prompt + seed.
- **Commercial-safe generation:** local models only, no cloud generation;
  Steam AI-content disclosure implication noted for launch.
- **8 GB VRAM respected:** turbo/quant model variants; offloading settings
  documented where used.
- Unity-side C# follows `conductor/code_styleguides/csharp.md`.

## Acceptance Criteria

1. `comfy` CLI installed and drives the local ComfyUI instance headlessly.
2. Unity CLI bridge executes commands against the project.
3. Bake-off gallery delivered; user-picked anchor locked and committed.
4. Hamster parts exist as BiRefNet-cut layered PNGs per naming convention.
5. Hamster is rigged in Unity and all 5 proof animations play.
6. Fox is retargeted onto the shared rig with zero re-rigging and all 5
   proof animations play.
7. Every committed master regenerates from its versioned workflow.

## Out of Scope

- Remaining 7 animations (run, idle-breathe, ranged/special-attack, victory,
  eat, sleep, train)
- Bird and blob/snake rig families
- Arena backdrops and UI art
- Evolution branch variants (part recombinations)
- Diet/temperament stat feed-in from the raising systems
- Gameplay code beyond the proof scene
- Style-LoRA training stack
