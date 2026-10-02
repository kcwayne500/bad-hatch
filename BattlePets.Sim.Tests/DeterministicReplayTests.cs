using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Slice acceptance criterion 2 (spec): the same seed must produce an
/// identical battle transcript. ViewCommand records have structural
/// equality, so two replays must map to equal command lists.
/// </summary>
public class DeterministicReplayTests
{
    private static readonly PetStats DefaultStats = new(
        MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
        MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    [Fact]
    public void SameSeed_ProducesIdenticalTranscripts()
    {
        var config = new BattleConfig(
            Seed: SliceFlow.BaseSeed,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: [new PetConfig("Rusty", DefaultStats with { AttackDamage = 35f })],
            TeamB: [new PetConfig("Champion", SliceFlow.Ladder[2].Stats)]);

        var first = BattleDirector.Map(Run(config).Events);
        var second = BattleDirector.Map(Run(config).Events);

        Assert.Equal(first.Count, second.Count);
        for (int i = 0; i < first.Count; i++)
            Assert.Equal(first[i], second[i]);
    }

    private static Simulator Run(BattleConfig config)
    {
        var sim = new Simulator(config);
        sim.RunToCompletion(10_000);
        return sim;
    }
}
