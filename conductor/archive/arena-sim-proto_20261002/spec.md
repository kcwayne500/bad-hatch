# Spec: Deterministic Arena Battle Simulation Prototype

**Track Type:** MVP / Bootstrap
**Status:** Approved (v2 — aligned with product.md Battle & Arena v1)

## Overview

Build the deterministic, fixed-tick real-time battle simulation as a pure C#
library — no Unity dependencies, no visuals. This is the strategic core of the
game ("determinism is a feature" per product.md): every later system (raising,
ghosts, replay, UI rendering) consumes this sim's output. The deliverable is a
testable, seeded battle engine plus a CLI batch runner that lets us judge
whether the "fun math" — creatures chasing, targeting, and fighting to a
readable KO — is actually interesting.

## Functional Requirements

### FR1 — Fixed-Tick Simulation Core
- The sim advances in discrete, configurable ticks (default 15/sec; 1 tick =
  1 simulation step).
- Given identical seeds and identical battle configurations, the sim produces
  bit-identical outcomes (positions, events, result).
- The full battle is replayable from `(seed, battle config)` — no hidden state.

### FR2 — Battle Entities & Configuration
- Pets are configured declaratively: stats (HP, attack damage, attack
  speed/cooldown, move speed, range, **armor, dodge** — the full product stat
  model), an archetype (`melee` or `ranged`), a **stance** (`aggressive`,
  `neutral`, `defensive` — the pre-battle agency hook; hardcoded `neutral`
  for now), and a **temperament** from the five product-defined presets
  (`timid`, `bold`, `aggressive`, `calm`, `clever`). Each preset maps to
  documented behavior parameters (retreat threshold, chase distance, target
  preference) — this mapping is the raising-system hook point.
- A battle config defines: two opposing teams (up to N pets each, prototype
  target: 1v1 and 2v2), the arena bounds, and the seed.

### FR3 — Core Combat Loop
- **Movement:** pets steer toward their target within arena bounds; melee pets
  approach into attack range, ranged pets attempt to maintain distance
  (kiting threshold). Temperament drives retreat behavior: timid pets retreat
  when HP falls below their threshold; bold pets never retreat first;
  aggressive pets chase fleeing enemies past their safe distance (per the
  product temperament rule table; stance layers on top as a modifier hook).
- **Target selection:** nearest-enemy by default; clever-temperament pets
  target the weakest (lowest current HP) enemy instead; re-evaluated on
  target death. All rules deterministic.
- **Attacks:** cooldown-driven; melee hits on contact range, ranged spawns a
  travel-time projectile; damage mitigated by armor, hits may be avoided via
  dodge (both resolved deterministically from the seed).
- **Resolution:** HP reaches 0 → pet is KO'd (removed from sim, event
  emitted); battle ends when one team has no living pets; hard cap tick limit
  → draw.

### FR4 — Deterministic Battle Events & Report
- The sim emits a tick-ordered event stream (spawned, moved, attacked,
  projectile-hit, KO'd, battle-ended) — this is the future input for
  rendering, replays, and the AI-ghost system.
- The batch runner consumes this: `battle run --config <file> --seed N` runs
  a single battle and prints a readable report;
  `battle batch --matchups <dir> --count N` runs N seeded battles across
  matchups and prints aggregate stats (win rate per side, avg battle length
  in ticks, KO distribution).

## Non-Functional Requirements

- **NFR1 — No UnityEngine dependency** in the sim library; plain C# (.NET
  class library), compiled and tested headlessly.
- **NFR2 — Determinism verified by tests:** seeded unit tests assert
  identical event streams across repeated runs.
- **NFR3 — Performance headroom:** batch of 1,000 battles completes in
  seconds on a dev machine (no premature optimization, but no accidental
  O(n²) pathologies).

## Acceptance Criteria

1. Same seed + same config → identical battle report on every run
   (unit-proven).
2. A 1v1 melee vs ranged battle produces sensible behavior: melee closes
   distance, ranged kites and fires, one side KOs the other, battle ends with
   a valid event stream.
3. Batch runner output shows *variation* across seeds (not one side always
   winning; battle lengths distributed, not degenerate).
4. All tests pass headlessly via CLI (`dotnet test`).
5. Two battles with identical configs except temperament (e.g., a timid
   frontline vs a bold frontline) produce measurably different event streams
   (retreat behavior, target choices) — proving temperament visibly drives
   fights, the game's core design bet.

## Out of Scope (deferred to later tracks)

- Unity rendering/visuals of any kind (greybox arena comes later)
- Special abilities, status effects, elemental types
- Multiple evolution branches / species-specific behavior
- Raising systems feeding real values into temperament parameters (hooks
  only)
- Ghost recording/storage format for async PvP (event stream design
  anticipates it, but persistence is out of scope)
- Tournament bracket, meta progression, pet shed
