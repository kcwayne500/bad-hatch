using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

public class SimulatorTests
{
    private static BattleConfig Config() => new(
        Seed: 1,
        Bounds: new ArenaBounds(20f, 10f),
        TeamA: new List<PetConfig>(),
        TeamB: new List<PetConfig>());

    [Fact]
    public void NewSimulator_StartsAtTickZero()
    {
        var sim = new Simulator(Config());

        Assert.Equal(0, sim.Tick);
    }

    [Fact]
    public void Step_AdvancesExactlyOneTick()
    {
        var sim = new Simulator(Config());

        sim.Step();

        Assert.Equal(1, sim.Tick);
    }

    [Fact]
    public void RunToCompletion_StopsAtTickLimit_AndReportsDraw()
    {
        var sim = new Simulator(Config());

        var result = sim.RunToCompletion(tickLimit: 300);

        Assert.Equal(300, sim.Tick);
        Assert.Equal(300, result.TicksElapsed);
        Assert.Null(result.Winner); // tick limit reached = draw (team-wipe win checks arrive in Phase 4)
    }
}
