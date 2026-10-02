using System;

namespace BattlePets.Sim;

/// <summary>
/// Raise-phase state for the playable slice (spec FR1). Pure state +
/// rules: feed restores hunger, train boosts BonusPower and costs energy,
/// every successful action advances the day. No-op actions change nothing.
/// EffectiveStats feeds the battle config so training visibly raises the
/// pet's starting AttackDamage.
/// </summary>
public sealed class RaiseState
{
    public const float HungerPerFeed = 30f;
    public const float EnergyPerTrain = 20f;
    public const int PowerPerTrain = 5;

    public const float HungerMax = 100f;
    public const float EnergyMax = 100f;

    private readonly PetStats _baseStats;

    public string Name { get; }
    public int Day { get; private set; } = 1;
    public float Hunger { get; private set; } = 70f;
    public float Energy { get; private set; } = EnergyMax;
    public int BonusPower { get; private set; }

    public RaiseState(PetStats baseStats, string name = "Rusty")
    {
        _baseStats = baseStats;
        Name = name;
    }

    /// <summary>Restore hunger. No-op (returns false) when already full.</summary>
    public bool Feed()
    {
        if (Hunger >= HungerMax) return false;
        Hunger = MathF.Min(HungerMax, Hunger + HungerPerFeed);
        Day++;
        return true;
    }

    /// <summary>Boost power at an energy cost. No-op (returns false) when
    /// there is not enough energy.</summary>
    public bool Train()
    {
        if (Energy < EnergyPerTrain) return false;
        Energy -= EnergyPerTrain;
        BonusPower += PowerPerTrain;
        Day++;
        return true;
    }

    /// <summary>Base stats with the trained power bonus folded into
    /// AttackDamage; everything else untouched.</summary>
    public PetStats EffectiveStats => _baseStats with
    {
        AttackDamage = _baseStats.AttackDamage + BonusPower
    };
}
