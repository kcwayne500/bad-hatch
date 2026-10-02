using BattlePets.Sim;
using Xunit;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Phase 6 acceptance verification (spec v2). Criterion 5: the same battle
/// config with only the temperament changed must produce measurably
/// different event streams — this is the contract the raising system plugs
/// into.
/// </summary>
public class AcceptanceTests
{
    private static PetStats Stats() => new(
        MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
        MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static BattleConfig Config(Temperament temperament) => new(
        Seed: 7,
        Bounds: new ArenaBounds(20, 10),
        TeamA: [new PetConfig("Alpha", Stats(), Temperament: temperament)],
        TeamB: [new PetConfig("Beta", Stats())]);

    /// <summary>Event stream fingerprint: (tick, event type) pairs.</summary>
    private static string Fingerprint(Simulator sim) =>
        string.Join(";", sim.Events.Select(e => $"{e.Tick}:{e.GetType().Name}"));

    [Fact]
    public void SameConfig_DifferentTemperament_ProducesDifferentEventStreams()
    {
        var bold = new Simulator(Config(Temperament.Bold));
        var timid = new Simulator(Config(Temperament.Timid));

        bold.RunToCompletion(300);
        timid.RunToCompletion(300);

        Assert.NotEqual(Fingerprint(bold), Fingerprint(timid));
    }

    [Fact]
    public void SameConfig_TemperamentIsTheOnlyVariable_StreamsAreIndividuallyStable()
    {
        var a1 = new Simulator(Config(Temperament.Timid));
        var a2 = new Simulator(Config(Temperament.Timid));

        a1.RunToCompletion(300);
        a2.RunToCompletion(300);

        Assert.Equal(Fingerprint(a1), Fingerprint(a2));
    }
}
