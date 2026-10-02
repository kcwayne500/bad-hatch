# Hamster Critter — Bake-off Prompt Brief (Phase 2)

Subject: **Hamster** (starter species, `Species Roster v0` — critter rig family,
melee archetype, calm temperament lean).

## What we are testing

Four local models generating the *same* prompt with the *same* seeds. We are
picking a **style anchor**: the model + style wording whose output becomes the
art direction every future pet is generated against (via DINOv3 reference
conditioning). Judged on:

1. **Cozy-but-real readability** — soft, appealing critter silhouette; readable
   at battle zoom from a side view.
2. **Part separability** — body/head/legs/tail visually distinct enough to
   regenerate as parts later (hybrid part strategy).
3. **Style stability across seeds** — we need a direction we can lock, not a
   one-off lucky image.

## Core prompt (shared)

Right-facing side profile of a chubby hamster standing upright, cute pet game
character art, soft rounded shapes, clean readable silhouette, warm friendly
expression, simple fur shading, flat neutral light-grey background, full body
in frame, centered, game-ready character illustration.

Negative: text, watermark, complex background, human, photorealistic grit,
hard outlines unless the style calls for them.

## Variables

- **Model (4):** Qwen-Image 2.1 (int8), Z-Image Turbo, FLUX.2-Krea 2 (turbo,
  int8), SDXL Turbo (fp16)
- **Seeds (4):** fixed, identical across models — recorded per grid row
- **Canvas:** 1024 px height, 1:1 or taller per model's native aspect

## Deliverables

- Grid gallery `art/bakeoff/` (git-ignored) named `<model>_seed<seed>.png`
- Side-by-side presentation for the user; user picks the anchor
- Anchor locked into `art/workflows/style-anchor.json` (model, sampler/steps
  settings, style prompt, reference seeds) and committed
