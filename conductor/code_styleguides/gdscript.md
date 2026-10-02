# GDScript Style Guide

Replaces the retired C# guide after the Unity → Godot migration (2026-10-02).
Formatting and linting are enforced mechanically by `gd-tools`; the rules below
are the ones a reviewer cannot infer from `gd-tools lint`.

## 1. Naming

-   `PascalCase` for class names (`Simulator`), inner classes
    (`BattleEvents.KoedEvent`) and constants (`PROJECTILE_SPEED`).
-   `snake_case` for methods and local variables (`select_target`, `best_score`).
-   `_leading_underscore` for private members (`_rng`, `_battle_over`).
-   Enums are `UPPER_SNAKE` members inside a holder class (`BattleEnums.Team`).
-   Class name and `extends` order: `class_name` first, then `extends`
    (`gdlint` rule `class-definitions-order`).
-   Members in order: docstring, constants, public vars, private vars, static
    funcs, `_init`, public funcs, private funcs.

## 2. Types

-   Always type declarations: `var damage: float = 0.0`, `func f(x: int) -> bool:`.
-   Never use named arguments — GDScript has none, and
    `f(param = value)` is a parse error ("Assignment is not allowed inside an
    expression"). Positional calls must therefore pass every earlier optional
    argument explicitly; when porting a C# named argument, pass the whole
    prefix (`PetConfig.new(name, stats, archetype, stance, temperament)`).
-   `RefCounted` values (stats, configs, events) are **references**, unlike C#
    records. Copy on hand-out when a caller could mutate a shared instance.
-   Functions that may return "no value" leave the return type off and check
    `== null`; an untyped result forces `var x = ...` at the call site (`:=`
    cannot infer from it).

## 3. Godot 4.7 specifics that bite

-   Ints are **signed 64-bit**. `>>` on a negative value raises "Only positive
    operands are supported" — use a logical-shift helper (`_shr_u64` in
    `seeded_rng.gd`). `+` and `*` do wrap modulo 2^64.
-   `AnimationPlayer`/`AnimatedSprite2D` signal and property names use snake_case
    (`animation_finished`, `sprite_frames`, `max_value`), not `C#` PascalCase.
-   Keep loop semantics in `manifest.json`, applied by `SpriteFramesBuilder`, and
    read them back from the `SpriteFrames` resource instead of duplicating the
    list in presentation code.
-   Freeing: `remove_child()` then `queue_free()`, so the node stops drawing in
    the same frame.

## 4. Tooling

-   Format with `gd-tools format`, lint with `gd-tools lint`, both from `godot/`.
-   **Do not wrap an expression across lines inside parentheses.** `gdformat`
    will, and the coverage tracker then fails to inject into the file
    ("Trackers could not be injected"). Use a single-line expression or an
    intermediate variable instead.
    The failure is **silent and deceptively reassuring**: the instrumented
    source fails to parse, the script never reloads, and the file drops out of
    the coverage plan while the headline coverage percentage goes *up* (the
    unmeasured file leaves the denominator). `gd-tools lint` and
    `gd-tools format --check` both pass. Detect it by comparing the
    "N/M targets instrumented" count against the previous run — if that count
    drops, a file was silently excluded.
-   **`gd-tools lint` and `gd-tools format --check` do not prove a file
    parses.** They accept invalid GDScript; e.g. `[DietPoints.FoodType.MEAT] * 3`
    (array repeat is not allowed for enum values) passes both, and
    `gd-tools test` then reports only a bare `Unable to load suite script` with
    no line number. Locate the error with
    `godot --headless --check-only --script res://<path>.gd`.
-   Test suites extend `GdToolsTest`, live in `godot/tests/test_*.gd`, and use
    `fail()` / `assert_*` — a `push_error` inside code under test fails the suite
    with "Godot engine errors were reported", so error reporting in library code
    that tests exercise deliberately uses `printerr`.
-   Deterministic sim code must not call `randi()`, `randf()` or
    `RandomNumberGenerator`; all randomness goes through `SeededRng`.
