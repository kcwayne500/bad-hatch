using BattlePets.Sim;
using Xunit;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Phase 5 Red: readable single-battle report rendered from the event
/// stream (spec FR4).
/// </summary>
public class BattleReportTests
{
    private static PetStats Stats(
        float maxHp = 100f,
        float attackDamage = 10f,
        int cooldown = 15,
        float speed = 0f,
        float range = 10f) => new(maxHp, attackDamage, cooldown, speed, range, Armor: 0f, DodgeChance: 0f);

    /// <summary>Alpha one-shots Beta on tick 1 (both cooldown-ready).</summary>
    private static Simulator LethalSim() => new(new BattleConfig(
        Seed: 23,
        Bounds: new ArenaBounds(20, 10),
        TeamA: [new PetConfig("Alpha", Stats(attackDamage: 100f))],
        TeamB: [new PetConfig("Biscuit", Stats())]));

    private static Simulator DrawSim() => new(new BattleConfig(
        Seed: 1,
        Bounds: new ArenaBounds(20, 10),
        TeamA: [],
        TeamB: []));

    [Fact]
    public void Render_ReportsWinningTeam_AndTicks()
    {
        var sim = LethalSim();
        var result = sim.RunToCompletion(100);

        var report = BattleReport.Render(result, sim.Events);

        Assert.Contains("Winner: Team A", report);
        Assert.Contains("Ticks: 1", report);
    }

    [Fact]
    public void Render_ReportsDraw_AtTickCap()
    {
        var sim = DrawSim();
        var result = sim.RunToCompletion(10);

        var report = BattleReport.Render(result, sim.Events);

        Assert.Contains("Draw", report);
        Assert.Contains("Ticks: 10", report);
    }

    [Fact]
    public void Render_ListsKoedPets()
    {
        var sim = LethalSim();
        var result = sim.RunToCompletion(100);

        var report = BattleReport.Render(result, sim.Events);

        Assert.Contains("Biscuit", report);
        Assert.Contains("KO", report);
    }
}

/// <summary>
/// Phase 5 Red: batch aggregation over N seeded battles — win rates, average
/// length, KO distribution (spec FR4).
/// </summary>
public class BatchRunnerTests
{
    private static PetStats Stats(
        float maxHp = 100f,
        float attackDamage = 10f,
        int cooldown = 15,
        float speed = 0f,
        float range = 10f) => new(maxHp, attackDamage, cooldown, speed, range, Armor: 0f, DodgeChance: 0f);

    /// <summary>Alpha one-shots Beta every battle; seeds 500..504.</summary>
    private static BattleConfig Template() => new(
        Seed: 500,
        Bounds: new ArenaBounds(20, 10),
        TeamA: [new PetConfig("Alpha", Stats(attackDamage: 100f))],
        TeamB: [new PetConfig("Biscuit", Stats())]);

    [Fact]
    public void Batch_WinCounts_SumToBattleCount()
    {
        var summary = BatchRunner.Run(Template(), count: 5, tickLimit: 100);

        Assert.Equal(5, summary.Count);
        Assert.Equal(5, summary.TeamAWins + summary.TeamBWins + summary.Draws);
        Assert.Equal(5, summary.TeamAWins);
        Assert.Equal(0, summary.TeamBWins);
        Assert.Equal(0, summary.Draws);
    }

    [Fact]
    public void Batch_AverageTicks_IsPositive_AndWithinCap()
    {
        var summary = BatchRunner.Run(Template(), count: 5, tickLimit: 100);

        Assert.True(summary.AverageTicks > 0);
        Assert.True(summary.AverageTicks <= 100);
    }

    [Fact]
    public void Batch_TracksKoDistribution_PerPet()
    {
        var summary = BatchRunner.Run(Template(), count: 5, tickLimit: 100);

        Assert.Equal(5, summary.KoCounts["Biscuit"]);
        Assert.False(summary.KoCounts.ContainsKey("Alpha"));
    }

    [Fact]
    public void Batch_IsDeterministic_ForSameTemplate()
    {
        var a = BatchRunner.Run(Template(), count: 5, tickLimit: 100);
        var b = BatchRunner.Run(Template(), count: 5, tickLimit: 100);

        Assert.Equal(a.TeamAWins, b.TeamAWins);
        Assert.Equal(a.AverageTicks, b.AverageTicks);
        Assert.Equal(a.KoCounts, b.KoCounts);
    }
}
