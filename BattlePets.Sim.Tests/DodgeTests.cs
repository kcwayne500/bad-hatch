using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Dodge resolution tests (spec FR2/FR3). The dodge check consumes one roll
/// from the seeded RNG stream per attack: DodgeChance 1.0 avoids all
/// damage, 0.0 never dodges, fractional chances are fully deterministic for
/// a given seed. The dodge mechanic itself shipped with the melee attack
/// task; these tests pin its contract.
/// </summary>
public class DodgeTests
{
    private static PetStats Stats(float dodge, int cooldown = 1) => new(
        MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: cooldown,
        MoveSpeed: 0f, Range: 10f, Armor: 0f, DodgeChance: dodge);

    private static Simulator Sim(ulong seed, float betaDodge)
    {
        var config = new BattleConfig(
            Seed: seed,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: new List<PetConfig> { new("Alpha", Stats(dodge: 0f)) },
            TeamB: new List<PetConfig> { new("Beta", Stats(dodge: betaDodge)) });
        return new Simulator(config);
    }

    private static void RunSteps(Simulator sim, int steps)
    {
        for (var i = 0; i < steps; i++) sim.Step();
    }

    [Fact]
    public void DodgeChanceOne_AvoidsAllDamage()
    {
        var sim = Sim(seed: 21, betaDodge: 1f);
        RunSteps(sim, 10);

        Assert.Equal(100f, sim.Pets.First(p => p.Team == Team.B).CurrentHp);
        Assert.Equal(10, sim.Events.Count(e => e is DodgedEvent));
    }

    [Fact]
    public void DodgeChanceZero_NeverDodges()
    {
        var sim = Sim(seed: 21, betaDodge: 0f);
        RunSteps(sim, 10);

        Assert.Equal(0f, sim.Pets.First(p => p.Team == Team.B).CurrentHp);
        Assert.DoesNotContain(sim.Events, e => e is DodgedEvent);
    }

    [Fact]
    public void SameSeed_FractionalDodge_IsBitIdentical()
    {
        var sim1 = Sim(seed: 99, betaDodge: 0.5f);
        var sim2 = Sim(seed: 99, betaDodge: 0.5f);
        RunSteps(sim1, 20);
        RunSteps(sim2, 20);

        Assert.Equal(
            sim1.Pets.First(p => p.Team == Team.B).CurrentHp,
            sim2.Pets.First(p => p.Team == Team.B).CurrentHp);
        Assert.Equal(
            sim1.Events.Count(e => e is DodgedEvent),
            sim2.Events.Count(e => e is DodgedEvent));
    }

    [Fact]
    public void DifferentSeeds_DodgeOutcomes_Differ()
    {
        var sim1 = Sim(seed: 1, betaDodge: 0.5f);
        var sim2 = Sim(seed: 4, betaDodge: 0.5f);
        RunSteps(sim1, 20);
        RunSteps(sim2, 20);

        var dodges1 = sim1.Events.Count(e => e is DodgedEvent);
        var dodges2 = sim2.Events.Count(e => e is DodgedEvent);

        Assert.NotEqual(dodges1, dodges2);
    }
}
