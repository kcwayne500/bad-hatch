# Procedural Art Pipeline — Offline Creature Baking

## Overview

Eliminate ongoing art spend by replacing AI-generated player-pet sprites with
procedurally generated pixel-art creatures, baked offline from a vendored copy of
[Procedural Pixel Creatures](https://github.com/idlerunner00/procedural-pixel-creatures)
(PPC, MIT © 2026 idlerunner00).

The player's pet gains a **juvenile form and three diet-evolution branch forms**,
making the diet→evolution system visible as a change in silhouette rather than only
a name and a stat multiplier. This is the payoff that justified procedural art in
the first place; `diet-evolution_20261003` deliberately shipped stat-and-name only.

PPC is a C# / .NET 8 project. **It is a build-time tool and nothing more.** It does
not run in-game, is not linked into the Godot project, and the game stays 100%
GDScript with no .NET dependency at runtime. Battle-pets' sim determinism is
untouched.

PPC covers eight of the five required states natively (`Idle`, `Walk`, `Action`,
`Hit`, `RestEnter`, `Sleep`, `RestExit`, `Run`). **There is no KO clip**, so this
track adds one to the vendored copy rather than faking it from a sleep animation.

### Roster (8 bakes)

| Creature | Genome |
|---|---|
| Fox — juvenile | curated quadruped |
| Fox — Feral | quadruped, POWER |
| Fox — Swiftpaw | quadruped, SPEED |
| Fox — Bristlecoat | quadruped, TANK |
| Hamster — juvenile | curated quadruped |
| Hamster — Brawler | quadruped, POWER |
| Hamster — Zoomer | quadruped, SPEED |
| Hamster — Armored-Ball | quadruped, TANK |

Fox and hamster are both `QuadrupedFamily` genomes; species is carried by curated
gene ranges (canine muzzle, pointed ears, long tail / round body, short legs,
small ears), and branch by silhouette and proportion.

## Functional Requirements

**FR1 — Vendored generator.** A pinned copy of PPC Core lives at `tools/ppc/`,
outside `godot/` so Godot never scans the C# tree. It builds offline with .NET 8
and its core harness must stay green (17/17). The upstream pin is recorded in-tree
along with `THIRD_PARTY_NOTICES.md` carrying PPC's MIT notice, the fdlibm notice
and the PCG notice — vendoring inherits those obligations.

**FR2 — KO clip.** The vendored copy gains a `ClipKind.Down` plus a collapse
behavior, so `ko` is a real animation distinct from `RestEnter` / `Sleep`.

**FR3 — Bake tool.** A bake command takes a genome JSON, a clip list and an output
directory, and emits a pixel-art atlas plus `manifest.json`. Clips: `idle`, `walk`,
`attack` (`Action`), `hurt` (`Hit`), `ko` (`Down`). Direction 0 (east) only — left
facing is a `scale.x = -1` flip in-engine. 12 fps. Output is deterministic: the same
genome must produce byte-identical atlas and manifest.

**FR4 — Atlas-backed `SpriteFramesBuilder`.** `SpriteFramesBuilder` builds
`AtlasTexture` sub-regions of an atlas rather than loading loose PNGs, and honours
per-frame `durationMs` where present. **It must retain its existing loose-PNG
directory behaviour**, because the current ComfyUI art depends on it and its tests
must stay green.

**FR5 — Curated genomes.** Each of the 8 creatures is tuned by hand in the PPC
Workshop until it reads correctly, and the resulting genome JSON is committed
in-tree beside its baked art. Genomes are the source of truth; the atlas is a
build product.

**FR6 — Species/branch art lookup.** `SliceFlowPanel` resolves the player's sprite
from `raise.species` and `raise.evolution_branch` instead of the hardcoded
`PLAYER_ART` constant. Juvenile art before `has_evolved()`, branch art after.

> **Decision: the ladder is NOT gated on evolution.** The player may fight before
> their pet evolves, and does so in juvenile art. This is what makes the two
> juvenile art sets worth baking.
>
> The alternative was to refuse `begin_battle()` until `has_evolved()`, which
> would have saved 2 of the 8 art sets and closed the degenerate "skip the raising"
> line. Rejected: early fights are a legitimate build choice, and the player is
> better served by being allowed to rush and live with it than by a gate.
>
> Two consequences accepted knowingly:
> 1. The slice is completable without ever evolving, so the diet system is
>    optional rather than load-bearing. A cheap non-art mitigation exists if that
>    proves wrong — require one evolved fight before the slice counts as complete —
>    and it is deliberately not built now.
> 2. An unevolved pet fights at base stats: `effective_stats()` applies branch
>    modifiers only once `has_evolved()` is true.

**FR7 — In-engine scaling.** Native-resolution atlases are displayed at 640×640 by
scaling `Sprite2D` by `640 / native` with `TEXTURE_FILTER_NEAREST`. Committed art
stays small and no atlas page approaches Godot's 16,384 texture limit.

**FR8 — Art quality gate.** A written per-creature checklist (reads as its species
at arena distance; the three branches are mutually distinguishable by silhouette;
scale is consistent across the roster) with a named human sign-off recorded in the
track.

## Non-Functional Requirements

- The game runtime remains 100% GDScript. No .NET, no C# interop, no runtime
  procedural generation.
- Battle-pets' sim determinism and its 224-test GDScript suite are unaffected.
- Committed art for all 8 creatures stays under 5 MB.
- Existing ComfyUI art is untouched and remains loadable as a fallback.
- New GDScript code follows TDD per `conductor/workflow.md`; suite coverage stays
  above the 80% gate; lint and format stay clean.
- Bake reproducibility is verifiable from the command line.

## Acceptance Criteria

1. **Generator builds.** `tools/ppc` compiles offline and its core harness reports
   17/17 passing.
2. **KO exists and is distinct.** The vendored copy exports a `Down` clip whose
   frames differ from `RestEnter` and `Sleep` for the same genome.
3. **Bake is reproducible.** Baking one genome twice yields byte-identical atlas
   and manifest.
4. **Atlas loading works and stays compatible.** `SpriteFramesBuilder` loads an
   atlas + manifest into a `SpriteFrames` with correct per-clip frame counts, and
   still loads the existing ComfyUI directory layout — the pre-existing art-pipeline
   tests stay green.
5. **Roster is complete.** 8 creature directories exist, each containing an atlas, a
   manifest and its committed genome JSON.
6. **Lookup and evolution work.** The player's sprite resolves by species and
   branch: fox juvenile → fox branch, hamster juvenile → hamster branch, and the
   displayed sprite changes at evolution.
7. **No layout shift.** A baked creature occupies the same on-screen footprint as
   the current 640×640 art in the arena.
8. **Art is signed off.** The per-creature checklist exists and carries a named
   human sign-off.
9. **The gate is green.** Full suite passes, coverage ≥ 80%, lint and format clean,
   and the CLI battle regression is unchanged.

## Out of Scope

- **Runtime procedural generation.** Explicitly rejected; bake-only. Revisit only if
  baked opponent variety becomes a felt problem.
- **Opponent art.** Nibbles, Frost and Champion keep their ComfyUI sprites.
- Porting PPC Core to GDScript, or any other runtime use of the C# code.
- Any change to the battle sim, diet system, or game logic beyond art resolution.
- Species beyond fox and hamster; branches beyond the existing three.
- Replacing or deleting the ComfyUI art.
- Upgrading PPC from its pinned version, or contributing the KO clip back to the
  upstream repository.
- CI integration for the .NET bake step.
- Audio, and any other polish not named above.
