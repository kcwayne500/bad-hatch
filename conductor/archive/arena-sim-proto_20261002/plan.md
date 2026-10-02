# Plan: Arena Sim Prototype

**Track:** arena-sim-proto_20261002
**Architecture:** .NET solution with three projects — `BattlePets.Sim` (pure
C# sim library, zero Unity deps), `BattlePets.Sim.Tests` (xUnit),
`BattlePets.Cli` (batch runner). Every functional task follows
Red → Green → Refactor per workflow.md.

## Phase 1 — Solution Scaffold

- [x] Task: Scaffold .NET solution and projects (e062649)
  - [ ] Create `BattlePets.sln` with `BattlePets.Sim` (class library),
        `BattlePets.Sim.Tests` (xUnit), `BattlePets.Cli` (console) —
        targeting current .NET LTS
  - [ ] Verify `dotnet test` runs a trivial smoke test headlessly; wire
        coverage collector (`dotnet-coverage` / `coverlet`)
- [ ] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: aba04e4 — approved by user]

## Phase 2 — Determinism Foundation & Tick Loop

- [x] Task: Write failing tests for deterministic RNG and world state (Red)
      (f498474)
  - [x] Seeded RNG produces identical sequences for identical seeds across
        runs
  - [x] World initializes from battle config (pets, teams, arena bounds,
        seed)
- [x] Task: Implement deterministic RNG, config models, tick loop skeleton
      (Green) (efc985a)
  - [x] `BattleConfig`, `PetConfig` (stats incl. armor/dodge, archetype,
        stance field, temperament preset, behavior parameters), immutable
        world state
  - [x] `Simulator.Step()` advances one tick; run-to-completion helper;
        tick-limit draw
- [x] Task: Write failing tests for event stream (Red) → implement
      tick-ordered event log (Green) (c91f150)
- [x] Task: Refactor + verify >80% coverage on new code (c91f150 — 87.6%
      line / 90% branch, no refactor needed)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 1d57757 — approved by user]

## Phase 3 — Movement & Targeting

- [x] Task: Write failing tests for movement behaviors (Red) (6894f1d)
  - [x] Melee approaches target into attack range; ranged holds kiting
        threshold
  - [x] Pets clamp to arena bounds
- [x] Task: Implement steering/movement (Green) (6894f1d)
- [x] Task: Write failing tests for target selection (Red) (characterization
      — logic shipped with movement commit 6894f1d; tests pin the contract)
  - [x] Nearest-enemy default; re-target on target KO; clever temperament
        targets weakest (lowest HP) enemy — all deterministic
- [x] Task: Implement target selection (Green) (6894f1d — pre-existing,
      verified by characterization tests)
- [x] Task: Write failing tests for temperament retreat behavior (Red)
      (0ee58a1)
  - [x] Timid pets retreat below HP threshold; bold pets never retreat
        first; aggressive pets chase fleeing enemies past safe distance
- [x] Task: Implement retreat/hold-ground behavior (Green) (0ee58a1)
- [x] Task: Refactor + coverage check (93.6% line / 86.8% branch on
      BattlePets.Sim, no refactor needed)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 208aa49 — approved by user]

## Phase 4 — Attacks, Damage & Battle Resolution

- [x] Task: Write failing tests for melee attacks (Red) — cooldown timing,
      contact-range hit, damage mitigated by armor (384ec99)
- [x] Task: Implement melee attack resolution (Green) (384ec99)
- [x] Task: Write failing tests for ranged attacks (Red) — projectile spawn,
      deterministic travel time, hit (d712d10)
- [x] Task: Implement projectile resolution (Green) (d712d10)
- [x] Task: Write failing tests for dodge resolution (Red) — dodge stat
      deterministically avoids hits from the seeded RNG stream
      (characterization, 2986f37)
- [x] Task: Implement dodge resolution (Green) (384ec99 — shipped with
      melee attack resolution)
- [x] Task: Write failing tests for KO & battle end (Red) — HP→0 removes pet
      + emits KO event; team wipe ends battle; tick cap → draw (deb4dc1)
- [x] Task: Implement KO/battle-end resolution (Green) (deb4dc1)
- [x] Task: Refactor + coverage check (97.7% line / 93.6% branch on
      BattlePets.Sim, no refactor needed)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: f568377 — approved by user]

## Phase 5 — CLI Batch Runner & Balance Insight

- [x] Task: Write failing CLI tests (Red) — `battle run --config --seed`
      produces readable report from event stream (6ba2006)
- [x] Task: Implement single-battle report (Green) (6ba2006; CLI wiring
      03c1fbb)
- [x] Task: Write failing batch tests (Red) —
      `battle batch --matchups --count N` aggregates win rates, avg battle
      length, KO distribution (6ba2006)
- [x] Task: Implement batch aggregation (Green) (6ba2006; CLI wiring 03c1fbb)
- [x] Task: Perf smoke: 1,000 battles complete in seconds; investigate any
      pathology (03c1fbb — 1.8s incl. build; armor-tank melee 100% counters
      equal-speed kiting ranged, cornering quirk noted)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 9512240 — approved by user]

## Phase 6 — Acceptance Verification & Track Close

- [x] Task: Run all spec acceptance criteria checks; record results in
      plan notes (criterion 1 determinism: DeterministicRngTests +
      Batch_IsDeterministic + Movement_IsDeterministic; criterion 2 melee
      closes / ranged kites: MovementTests; criterion 3 seed variation:
      DifferentSeeds tests + CLI sample run; criterion 4 suite green: 59/59;
      criterion 5 temperament differentiation: AcceptanceTests)
- [x] Task: Update `workflow.md` Development Commands with real dotnet
      commands (setup/daily/pre-commit) — amends placeholder section
- [x] Task: Final coverage report (>80%) + full test suite green
      (59/59; 97.0% line / 89.4% branch on BattlePets.Sim)
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  [checkpoint: 2bcee0f — approved by user, track closed]

## Phase: Review Fixes

- [x] Task: Apply review suggestions (4e6001f)
