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
- **Raising phase:** acquire pets, feed them (diet drives evolution branch),
  train and manage their condition — with enough depth between fights to get
  attached.
- **Tournament phase:** fight through an escalating bracket (6–8 rounds) toward
  the championship cup; raising beats and rounds grow together so pacing stays
  even.
- **Retirement:** pets age across fights; favorites retire to the persistent
  pet shed between runs.

### The Raising Sim (strategic depth — three interlocked systems)
1. **Diet-based evolution:** what pets eat determines their evolution branch
   (e.g., meat → brawler, fish → speedster).
2. **Personality traits:** evolution shapes temperament; temperament drives
   arena behavior (aggressive, protective, cowardly…).
3. **Lifespan/aging:** a peak-performance window forces roster decisions;
   aging paces the run.

The interlock — diet → evolution → personality → arena behavior, bounded by
lifespan — is the core design bet of the game.

### The Battle (spectacle + readability)
- **Real-time arena sim:** pets move, chase, dodge, and attack like living
  creatures. No mid-battle player input.
- **Fully deterministic:** same pets + same seed = same fight. Enables:
  - Speed controls (1x / 2x / skip)
  - Rewatches and replays
  - Practice simulation before committing
- 2D side-view arena with skeletal-animated pets and dynamic 2D camera.

### Competition & Meta
- **Async ghost battles:** opponents are snapshots of other players' raised pets.
- **AI-filler opponents** seed the bracket when the player pool is thin
  (cold-start protection — must feel human-raised).
- **Persistent pet shed:** retired favorites live on; breeding retired pets
  grants run-start bonuses. Between-run progression anchor.

## Tone & Presentation
- **Cozy but real stakes:** cute presentation; pets can be knocked out, retire,
  or suffer if pushed too hard. Tension drives engagement and streaming.
- **Art direction:** 2D skeletal animation (Spine/Unity Skeleton2D), 2–3 rig
  families (critter, bird, blob/snake), shared animation libraries retargeted
  across species.
- **AI art pipeline:** locally generated creature art (Flux/SDXL) with a style
  LoRA, AI segmentation to layers, hand-tuned rigs on shared bone templates.
  Steam AI-content disclosure at launch; commercial-safe generation only.
  Milestone zero: art pipeline proven end-to-end on ONE pet before any systems work.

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
- **Engine:** Unity (best-in-class 2D skeletal animation ecosystem, C#).
- **Approach:** prototype-first; prove the riskiest element (arena sim + art
  pipeline) before committing to production scale.
