using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// SliceFlow drives the playable slice's 3-battle ladder (spec FR2/FR5):
/// hamster → fox variant → champion. Wins advance the ladder; defeats
/// retry the same battle; raising stats between battles via RaiseState.
/// </summary>
public class SliceFlowTests
{
    private static readonly PetStats BaseStats = new(
        MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
        MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static SliceFlow NewFlow() => new(BaseStats);

    [Fact]
    public void FreshFlow_StartsAtHamsterWithDefaultName()
    {
        var flow = NewFlow();
        Assert.Equal(0, flow.BattleIndex);
        Assert.Equal("Rusty", flow.Raise.Name);
        Assert.Equal("Nibbles", flow.OpponentName);
        Assert.False(flow.SliceComplete);
    }

    [Fact]
    public void NextBattle_TeamAUsesEffectiveStats_TeamBIsOpponent()
    {
        var flow = NewFlow();
        flow.Raise.Train();
        var config = flow.NextBattle();
        Assert.Equal(BaseStats.AttackDamage + RaiseState.PowerPerTrain,
            config.TeamA[0].Stats.AttackDamage);
        Assert.Equal("Nibbles", config.TeamB[0].Name);
    }

    [Fact]
    public void Win_AdvancesLadder()
    {
        var flow = NewFlow();
        Assert.True(flow.ReportResult(Team.A));
        Assert.Equal(1, flow.BattleIndex);
        Assert.Equal("Frost", flow.OpponentName);
    }

    [Fact]
    public void Defeat_RetriesSameBattle()
    {
        var flow = NewFlow();
        Assert.False(flow.ReportResult(Team.B));
        Assert.Equal(0, flow.BattleIndex);
        Assert.Equal("Nibbles", flow.OpponentName);
    }

    [Fact]
    public void ThreeWins_CompletesSlice()
    {
        var flow = NewFlow();
        flow.ReportResult(Team.A);
        flow.ReportResult(Team.A);
        flow.ReportResult(Team.A);
        Assert.Equal("Champion", flow.OpponentName);
        Assert.False(flow.SliceComplete);
        flow.ReportResult(Team.A);
        Assert.True(flow.SliceComplete);
    }
}
