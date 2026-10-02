using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// BattleDirector maps the tick-ordered event stream into presentation
/// commands (slice Phase 4): animation triggers, HP updates and log lines.
/// Unity consumes commands only — no battle logic crosses the boundary.
/// </summary>
public class BattleDirectorTests
{
    private static readonly PetStats DefaultStats = new(
        MaxHp: 100f,
        AttackDamage: 10f,
        AttackCooldownTicks: 15,
        MoveSpeed: 1f,
        Range: 0.5f,
        Armor: 0f,
        DodgeChance: 0f);

    private static List<ViewCommand> MappedCommands()
    {
        var config = new BattleConfig(
            Seed: 99,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: [new PetConfig("Nugget", DefaultStats with { AttackDamage = 12f })],
            TeamB: [new PetConfig("Biscuit", DefaultStats)]);
        var sim = new Simulator(config);
        while (true)
        {
            sim.Step();
            if (sim.Events.OfType<BattleEndedEvent>().Any()) break;
            Assert.True(sim.Tick < 10_000, "battle did not terminate");
        }
        return BattleDirector.Map(sim.Events);
    }

    [Fact]
    public void Map_ProducesWalkCommandsForMovement()
    {
        var commands = MappedCommands();
        Assert.Contains(commands, c => c is PlayAnimCommand { Anim: "walk" });
    }

    [Fact]
    public void Map_ProducesAttackCommandsForAttacker()
    {
        var commands = MappedCommands();
        Assert.Contains(commands, c => c is PlayAnimCommand { Anim: "attack" });
    }

    [Fact]
    public void Map_HpCommandsTrackDamage()
    {
        var commands = MappedCommands();
        var hp = commands.OfType<HpCommand>().ToList();
        Assert.NotEmpty(hp);
        Assert.Contains(hp, c => c.Hp < c.MaxHp);
    }

    [Fact]
    public void Map_KoProducesKoAnimAndZeroHp()
    {
        var commands = MappedCommands();
        Assert.Contains(commands, c => c is PlayAnimCommand { Anim: "ko" });
        Assert.Contains(commands, c => c is HpCommand { Hp: 0f });
    }

    [Fact]
    public void Map_EndCarriesWinnerAndLog()
    {
        var commands = MappedCommands();
        var end = Assert.Single(commands.OfType<BattleEndCommand>());
        Assert.Equal(Team.A, end.Winner);
        Assert.Contains(commands, c => c is LogCommand);
    }
}
