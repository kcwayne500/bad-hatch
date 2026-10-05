# Product Definition — Battle Pets (working codename)

> Final consumer title TBD before the Steam page goes live.

## Vision

**Battle Pets** is a premium PC autobattler where strategy lives in *raising* and
spectacle lives in *battle*. Players collect cute critters, raise them through
diet-based evolution and personality development, then watch them autonomously
fight in real-time tournament arenas — the battle spectacle of *Digimon World
Championship* fused with the pick-up-and-play autobattler loop of *Super Auto Pets*.

**One-liner:** *Digimon World Championship meets Super Auto Pets* — raise cute
critters, then watch them actually fight.

## Market Positioning

- **Genre:** Auto battler / creature raiser hybrid (underserved: no autobattler
  has made breeding/raising its core build mechanic).
- **Platform:** Steam-first (PC), $10–15 premium price. Mobile port potential
  evaluated post-launch.
- **Target player:** Millennial monster-fans (25–40) — raised on Pokémon/Digimon,
  play strategy games after work. The *Backpack Battles* buyer profile.
- **Market rationale (Oct 2026):** Auto-battler genre is $2.3B+ and growing;
  roguelike/hybrid indie autobattlers are the hot segment (Guildrun: 100K
  wishlists in 4 days). Super Auto Pets proved the cute-pets niche (90% positive,
  5M+ downloads) but under-monetized as F2P — the premium indie path
  (Backpack Battles: 1M+ copies at $19) is the validated alternative.
- **Differentiators:** real-time creature-fight spectacle (vs static formation
  trades), raising sim as the strategic layer, deterministic readable battles,
  persistent pet collection meta.

## Core Gameplay

### Session Loop (20–30 min runs)
- **Run rhythm:** Adopt → [Raise → Battle] × 7 intervals → Shed/Legacy. One
  raising interval precedes each tournament round; the bracket is the run.
- **Raising intervals (~2–3 min each):** the connective tissue between fights
  and where most playtime is spent.
- **Tournament phase:** fight through an escalating bracket (6–8 rounds) toward
  the championship cup; raising beats and rounds grow together so pacing stays
  even.
- **Retirement:** pets age across fights; favorites retire to the persistent
  pet shed between runs.

### The Run & Tournament Loop (strategic spine)
- **Stocks system:** a run allows up to 2 round losses; a 3rd loss (or losing
  the championship match) ends the run. Stocks are visible and countable — one
  bad matchup never kills a season, but pressure compounds.
- **Injury ladder:** Fine → Hurt (−stats next round) → Badly Hurt (must Rest
  one interval or risk permanent wear) → KO'd (misses next battle). Injuries
  heal by Rest, not items — Rest competes with Feed/Train/Scout for slots.
- **Opponent curve — ghost stat budget:** each round's ghost opponents are
  drawn from a stat budget anchored to the pet's **base juvenile stats** and
  rising fast after round 1 (early-pressure curve): an unraised pet is
  eliminated around rounds 2–3, so raising — training and diet evolution —
  is the mandatory strategic edge, not a cosmetic bonus. The ramp mirrors
  "a real player's week-N pet" and the AI-filler system stays invisible
  inside it. (Amended 2026-10-06 via the Tournament Season Loop track.)
- **Round rewards — draft pick:** each round win offers 3 reward options
  (items, food stock, shed treats); the player picks 1. Post-battle becomes a
  build decision.
- **End of run — always retire:** win or lose the championship, the pet
  retires to the shed with its career record. The run is the pet's whole
  story; the shed and breeding pool stay fresh.

The tension model: a fixed heartbeat (aging) + finite stocks (losses) + no
retry grinding = pressure from the *season*, not repetition.

### The Raising Sim (strategic depth — three interlocked systems)
1. **Diet-based evolution (accumulating points):** each food group adds hidden
   diet points to a track (meat → power, fish → speed, grain → tank…). At
   life-stage transitions the pet evolves along the branch its accumulated
   diet dictates — organic discovery ("I raised him on fish; of course he's an
   eel-knight"), rewarding commitment to a raising idea.
2. **Personality shaped by choices:** training/play choices directly shift
   temperament stats (hard training → bold/aggressive, cuddles → calm,
   puzzles → clever). Transparent cause-and-effect: players engineer a
   temperament to fit their battle plan. Temperament stats are the parameter
   hooks the battle sim consumes.
3. **Lifespan/aging (ages per round):** the pet ages exactly once per raising
   interval through scheduled life stages (juvenile → prime → senior →
   retirement). Prime windows are stat peaks; the readable countdown ("4
   intervals left in his prime") forces roster/stakes decisions. Battle
   consequences land here: injury tokens block or degrade training actions;
   Rest clears them.

**Interval action economy:** 3 action slots per interval, chosen from
🍲 Feed / 🏋️ Train / 🎲 Play / 😴 Rest / 🔭 Scout. Slots compete — builds
emerge from what you can't do.

The interlock — *what you feed decides what it becomes, how you train decides
how it fights, and the aging clock decides how long you have to do both* — is
the core design bet of the game.

### The Shed & Legacy Meta (between-runs layer)
- **The shed:** every run ends with a retired pet deposited here, career
  record attached (tournaments fought, stocks lost, KO scars, diet history) —
  a growing archive of champions and their stories.
- **Breeding — two parents, same family:** pick 2 retired pets as parents →
  1 offspring; families must match (critter × critter, bird × bird,
  blob/snake × blob/snake — mirroring the rig families). Enables dynasties
  across runs.
- **Inheritance — pick 1 + small head start:** the player chooses exactly 1
  inheritable (a diet-point bias, a temperament tilt, or a cosmetic trait),
  plus a small stat head start scaled to the parents' career records. Enough
  control to plan dynasties, capped enough to preserve run tension.
- **Legacy bonus — starter kit + unlocks:** offspring begins the run with
  items/food stock for early intervals; long-term legacy unlocks starter
  variety (new starting pets, food types). Balance-pure: power comes from
  smarter raising, not stronger pets — the fixed heartbeat and ghost-budget
  race stay untouched.

The complete loop: *Adopt → Raise → Fight the season → Retire to shed →
Breed a dynasty heir → Adopt again, one decision smarter.*

### The Battle (spectacle + readability)
- **Real-time arena sim:** pets move, chase, dodge, and attack like living
  creatures. No mid-battle player input.
- **Pre-battle agency (three levers, decided at the matchup screen):**
  1. **Lineup & order** — which pets fight, in what order.
  2. **Consumable items** — snacks, charms, battle aids.
  3. **Stance per pet** — Aggressive / Neutral / Defensive, layered on top of
     temperament. Overriding nature (e.g., forcing a timid pet Aggressive)
     works but visibly strains the pet — a real, readable tradeoff.
- **Battle sizes escalate across the bracket:** early rounds are solo 1v1
  duels; late rounds graduate to 2v2/3v3 team fights (synergy + roster depth).
- **Temperament → explicit behavior rules** (the sim's parameter hooks):
  - *Timid:* retreats below an HP threshold; kites, hit-and-run.
  - *Bold:* holds ground, never retreats first, presses attacks.
  - *Aggressive:* chases fleeing enemies past safe distance (over-extension).
  - *Calm:* maintains range discipline, disengages cleanly.
  - *Clever:* targets the weakest enemy instead of the nearest.
  Every rule is plan-around-able and visible in the arena.
- **Stat model (lean core + defense):** HP, Attack Damage, Attack
  Speed/Cooldown, Move Speed, Range, plus Armor and Dodge. Build identity
  (glass cannon ↔ tank ↔ speedster) emerges from weighting these; diet and
  raising feed the numbers.
- **Fully deterministic:** same pets + same seed = same fight. Enables:
  - Speed controls (1x / 2x / skip)
  - Rewatches and replays
  - Practice simulation before committing
- Bird's-eye arena in the *Digimon World Championship* style: full-screen
  top-down painted floors, colored team rings under combatants, depth-based
  movement so temperament (retreat, kite, chase) reads on the floor, and
  z-sorted sprites. (Amended 2026-10-06 via the Tournament Season Loop
  track; replaces the earlier side-view camera intent.)

### Competition & Meta
- **Async ghost battles:** opponents are snapshots of other players' raised pets.
- **AI-filler opponents** seed the bracket when the player pool is thin
  (cold-start protection — must feel human-raised).
- **Persistent pet shed:** retired favorites live on; breeding retired pets
  grants run-start bonuses. Between-run progression anchor.

## Tone & Presentation
- **Cozy but real stakes:** cute presentation; pets can be knocked out, retire,
  or suffer if pushed too hard. Tension drives engagement and streaming.
- **Art direction:** pixel art. Creatures are generated procedurally by a
  deterministic pixel-art generator and baked offline to sprite atlases
  (nearest-neighbour; smooth magnification was tested and rejected because the
  renderer has no anti-aliasing, so interpolation only blurs). The generator's
  creature families map onto the rig families below, and its baked clips replace
  the frame-sequence question — creature motion is owned by the generator, so the
  Godot Skeleton2D vs Spine choice never arises for creatures.
- **AI art pipeline:** locally generated BACKDROP and UI art (local ComfyUI
  Desktop, RTX 3070 Ti 8 GB — turbo-quant models, no cloud generation), with
  style enforced by prompt discipline + DINOv3 reference conditioning,
  BiRefNet cutouts to layers, and hand-tuned rigs where needed. Steam
  AI-content disclosure at launch; commercial-safe generation only. Creature
  art is **not** generated here: it comes from the procedural generator, which
  needs no AI spend, no GPU, and is fully deterministic.

## Art Pipeline (milestone zero design)

> **Superseded for creatures (Oct 2026).** The ComfyUI pipeline below was the
> milestone-zero design and proved out end to end, but the art direction has
> since moved to procedural pixel art: creatures are generated by a
> deterministic pixel-art generator, curated by hand in its gene system, and
> baked offline to sprite atlases (see Tone & Presentation, and the
> procedural-art-bake track). What follows remains authoritative for ARENAS and
> UI art, and as the record of why the pipeline is the way it is.

- **View scope:** profile-only side view, all pets face RIGHT (mirror flip
  covers the other team). No turnaround generation for the demo.
- **Style anchor:** 4-model local bake-off — Qwen-Image 2.1 int8, Z-Image
  Turbo, FLUX.2-Krea 2 turbo int8, SDXL Turbo — same critter prompt × N seeds,
  pick one anchor; consistency via prompt discipline + DINOv3 reference.
- **Part strategy (hybrid):** generate the whole critter as design authority,
  then regenerate each part (body, head, legs, tail) using the whole as
  style/structure reference — deformation-safe overlap AND coherent silhouette.
  Evolution branches become part recombinations, not full regenerations.
- **Cutout:** BiRefNet background removal to layered parts.
- **Rigging:** rig milestone-zero (shared ~25-bone critter rig template,
  ~90% manual; paid once per family, retargeted across species) — engine
  choice (Godot Skeleton2D vs Spine) deferred; rig designed
  for the full 12-anim list (idle, idle-breathe, walk, run, melee-attack,
  ranged/special-attack, hurt, KO/faint, victory, eat, sleep, train);
  milestone zero keys only idle/walk/attack/hurt/KO as the retarget proof.
- **Conventions:** 1024px generation canvas height, cut/layer at native res,
  never upscale AI output; per-species world-scale normalization at import
  time
  (hamster ≈ 0.5u, badger ≈ 0.7u, owl ≈ 0.6u); ComfyUI workflow JSONs +
  prompt templates + seeds versioned in-repo (regeneration must be
  reproducible); `bakeoff/` git-ignored, approved masters committed.
- **Repo layout:** `art/workflows/` (versioned workflows + prompts),
  `art/bakeoff/` (throwaway), `art/species/<name>/` (masters + part layers,
  `hamster_base_<part>.png` naming), `art/ui/` (portraits, icons).
- **Arenas:** Backyard Meadow + Tournament Hall — AI-painted full-screen
  top-down floors (one seamless edge-to-edge texture per arena, generated
  via the ComfyUI pipeline), team rings drawn in code. UI: portraits are
  crops from approved masters; icons are minimal flat vector,
  hand-finished. (Amended 2026-10-06 from the earlier side-view parallax
  bands via the Tournament Season Loop track.)

## Species Roster (v0)

Real animals only — charm comes from personality and raising, not fantasy
anatomy. Rig families: 4 critter / 2 bird / 2 blob (critter-heavy: the first,
hardest rig gets the most reuse). Every species carries all three diet themes
so the diet-points system works universally; branch visuals are ADDITIONS to
the juvenile — the body the player raised survives into every branch, and a
branch is expressed as markings, accessories and proportion, never a
redesign. A branch also keeps its juvenile's colour, so the player's pet stays
recognisably theirs. Temperament lean = starting bias only.

| # | Species | Rig family | Archetype | Temperament lean | Branch flavor (power/speed/tank) |
|---|---------|-----------|-----------|------------------|----------------------------------|
| 1 | Hamster (starter) | critter | melee | calm | brawler · zoomer · armored-ball |
| 2 | Fox | critter | melee | bold/aggressive | feral · swiftpaw · bristlecoat |
| 3 | Badger | critter | melee | aggressive | crusher · digger · slabhide |
| 4 | Cat | critter | melee | clever | hunter · shadow · puffball |
| 5 | Owl | bird | ranged | calm/clever | talon · gale · great-horn |
| 6 | Songbird | bird | ranged | timid | warbler · dart · fluffball |
| 7 | Frog | blob | ranged | calm | bullfrog · springleg · toadstall |
| 8 | Axolotl | blob | ranged | timid/clever | regrower · newt-wave · muddweller |

## Scope

### Vertical Slice → Demo (target: ~5–6 months)
- 8 species × 2–3 evolution branches
- 2 arenas
- Full 8-pet tournament bracket
- Raising sim: all three systems present
- Ghost + AI-filler opponents

### Explicitly Out of Scope (for demo)
- Live real-time multiplayer / shared-draft lobbies
- Mobile versions
- F2P monetization (battle passes, cosmetics)
- Ranked seasons and esports features
- 15+ species roster (Early Access scope, not demo)

## Success Criteria
- **Fun question #1 (prototype gate):** is watching deterministic real-time pet
  fights genuinely exciting without player input?
- **Fun question #2 (slice gate):** does the diet→evolution→personality→behavior
  interlock produce builds players can plan around and talk about?
- **Business (launch):** Steam wishlist trajectory consistent with premium indie
  success (benchmark: Backpack Battles 1M+ units), Mostly Positive or better.

## Engine & Team
- **Engine:** Godot 4.7.2 (GDScript; agent-first tooling via gd-tools).
- **Approach:** prototype-first; prove the riskiest element (arena sim + art
  pipeline) before committing to production scale.
