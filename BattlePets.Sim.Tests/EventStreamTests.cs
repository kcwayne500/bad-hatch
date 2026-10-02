using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

public class EventStreamTests
{
    private static readonly PetStats DefaultStats =
        new(MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static BattleConfig TwoPetConfig() => new(
        Seed: 99,
        Bounds: new ArenaBounds(20f, 10f),
        TeamA: new List<PetConfig> { new("Nugget", DefaultStats) },
        TeamB: new List<PetConfig> { new("Biscuit", DefaultStats) });

    [Fact]
    public void RunToCompletion_EmitsSpawnedEventPerPet_AtTickZero()
    {
        var sim = new Simulator(TwoPetConfig());

        sim.RunToCompletion(tickLimit: 10);

        var spawned = sim.Events.OfType<SpawnedEvent>().ToList();
        Assert.Equal(2, spawned.Count);
        Assert.All(spawned, e => Assert.Equal(0, e.Tick));
    }

    [Fact]
    public void SpawnedEvents_CarryTeamAndSpawnPosition()
    {
        var sim = new Simulator(TwoPetConfig());

        sim.RunToCompletion(tickLimit: 10);

        var nugget = sim.Events.OfType<SpawnedEvent>().Single(e => e.Pet.Config.Name == "Nugget");
        Assert.Equal(Team.A, nugget.Pet.Team);
        var biscuit = sim.Events.OfType<SpawnedEvent>().Single(e => e.Pet.Config.Name == "Biscuit");
        Assert.Equal(Team.B, biscuit.Pet.Team);
        Assert.True(nugget.Pet.Position.X < biscuit.Pet.Position.X);
    }

    [Fact]
    public void RunToCompletion_EmitsBattleEndedEvent_AtFinalTick()
    {
        var sim = new Simulator(TwoPetConfig());

        sim.RunToCompletion(tickLimit: 25);

        var ended = sim.Events.OfType<BattleEndedEvent>().Single();
        Assert.Equal(25, ended.Tick);
        Assert.Null(ended.Winner);
    }

    [Fact]
    public void Events_AreOrderedByTick()
    {
        var sim = new Simulator(TwoPetConfig());

        sim.RunToCompletion(tickLimit: 25);

        var ticks = sim.Events.Select(e => e.Tick).ToList();
        Assert.Equal(ticks.OrderBy(t => t), ticks);
    }
}
