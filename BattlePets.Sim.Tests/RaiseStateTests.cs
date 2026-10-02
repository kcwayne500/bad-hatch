using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>Raise-state model for the playable slice (spec FR1): hunger /
/// energy meters, feed restores, train boosts a battle stat and costs energy,
/// day advances on actions.</summary>
public class RaiseStateTests
{
    private static readonly PetStats BaseStats =
        new(MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static RaiseState NewRusty() => new(BaseStats, "Rusty");

    [Fact]
    public void NewState_StartsAtDay1WithBaselineMeters()
    {
        var raise = NewRusty();

        Assert.Equal(1, raise.Day);
        Assert.Equal(70f, raise.Hunger);
        Assert.Equal(100f, raise.Energy);
        Assert.Equal(0, raise.BonusPower);
        Assert.Equal("Rusty", raise.Name);
    }

    [Fact]
    public void Feed_RestoresHunger()
    {
        var raise = NewRusty();

        bool fed = raise.Feed();

        Assert.True(fed);
        Assert.Equal(100f, raise.Hunger); // 70 + 30
    }

    [Fact]
    public void Feed_AdvancesDay()
    {
        var raise = NewRusty();

        raise.Feed();

        Assert.Equal(2, raise.Day);
    }

    [Fact]
    public void Feed_AtFullHunger_IsNoOp()
    {
        var raise = NewRusty();
        raise.Feed(); // hunger full now

        bool fedAgain = raise.Feed();

        Assert.False(fedAgain);
        Assert.Equal(100f, raise.Hunger);
        Assert.Equal(2, raise.Day); // day unchanged by no-op
    }

    [Fact]
    public void Train_CostsEnergyAndBoostsPower()
    {
        var raise = NewRusty();

        bool trained = raise.Train();

        Assert.True(trained);
        Assert.Equal(80f, raise.Energy);
        Assert.Equal(5, raise.BonusPower);
    }

    [Fact]
    public void Train_AdvancesDay()
    {
        var raise = NewRusty();

        raise.Train();

        Assert.Equal(2, raise.Day);
    }

    [Fact]
    public void Train_WithInsufficientEnergy_IsNoOp()
    {
        var raise = NewRusty();
        // Drain energy: 5 trains leave 0.
        for (int i = 0; i < 5; i++) raise.Train();
        var day = raise.Day;
        var power = raise.BonusPower;

        bool trained = raise.Train();

        Assert.False(trained);
        Assert.Equal(0f, raise.Energy);
        Assert.Equal(power, raise.BonusPower);
        Assert.Equal(day, raise.Day); // day unchanged by no-op
    }

    [Fact]
    public void EffectiveStats_IncludesPowerBonusInAttackDamage()
    {
        var raise = NewRusty();
        raise.Train();

        var stats = raise.EffectiveStats;

        Assert.Equal(BaseStats.AttackDamage + raise.BonusPower, stats.AttackDamage);
        Assert.Equal(BaseStats.MaxHp, stats.MaxHp); // untouched
    }
}
