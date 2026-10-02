using System.Collections.Generic;

namespace BattlePets.Sim;

public enum Team { A, B }

public enum Archetype { Melee, Ranged }

public enum Stance { Aggressive, Neutral, Defensive }

public enum Temperament { Timid, Bold, Aggressive, Calm, Clever }

/// <summary>The full product stat model (spec FR2). MoveSpeed and Range are
/// in world units per tick / world units.</summary>
public sealed record PetStats(
    float MaxHp,
    float AttackDamage,
    int AttackCooldownTicks,
    float MoveSpeed,
    float Range,
    float Armor,
    float DodgeChance);

/// <summary>
/// Declarative pet description (spec FR2). Stance is the pre-battle agency
/// hook (hardcoded Neutral for now); Temperament is one of the five product
/// presets whose behavior parameters drive the sim — the raising-system
/// hook point.
/// </summary>
public sealed record PetConfig(
    string Name,
    PetStats Stats,
    Archetype Archetype = Archetype.Melee,
    Stance Stance = Stance.Neutral,
    Temperament Temperament = Temperament.Bold);

public readonly record struct ArenaBounds(float Width, float Height);

public sealed record BattleConfig(
    ulong Seed,
    ArenaBounds Bounds,
    IReadOnlyList<PetConfig> TeamA,
    IReadOnlyList<PetConfig> TeamB);
