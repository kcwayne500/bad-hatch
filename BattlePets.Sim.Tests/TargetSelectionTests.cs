using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Target selection tests (spec FR3). Contract: nearest alive enemy by
/// default, Clever temperament targets the weakest (lowest current HP)
/// enemy, dead enemies are never targeted, ties break by pet id. The
/// selection logic shipped with the movement task as a dependency; these
/// tests pin the contract (including the KO re-target rule the Phase 4
/// damage tests will exercise end-to-end).
/// </summary>
public class TargetSelectionTests
{
    private static readonly PetStats DefaultStats =
        new(MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static Simulator Sim(Temperament aTemperament = Temperament.Bold)
    {
        var config = new BattleConfig(
            Seed: 9,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: new List<PetConfig> { new("Solo", DefaultStats, Temperament: aTemperament) },
            TeamB: new List<PetConfig> { new("B1", DefaultStats), new("B2", DefaultStats) });
        return new Simulator(config);
    }

    [Fact]
    public void TargetsNearestAliveEnemy_ByDefault()
    {
        var sim = Sim();
        var solo = sim.Pets.First(p => p.Team == Team.A);

        sim.Step();

        Assert.Equal(Team.B, solo.Target?.Team);
        // Both B pets spawn equidistant; the tie must break deterministically
        // by id, so the first B pet is chosen.
        Assert.Equal(sim.Pets.Where(p => p.Team == Team.B).Min(p => p.Id.Value), solo.Target!.Id.Value);
    }

    [Fact]
    public void CleverTemperament_TargetsWeakestEnemy()
    {
        var sim = Sim(Temperament.Clever);
        var solo = sim.Pets.First(p => p.Team == Team.A);
        var bPets = sim.Pets.Where(p => p.Team == Team.B).OrderBy(p => p.Id.Value).ToList();

        bPets[1].CurrentHp = 40f;

        Assert.Same(bPets[1], sim.SelectTarget(solo));
    }

    [Fact]
    public void DeadEnemies_AreNeverTargeted()
    {
        var sim = Sim();
        var solo = sim.Pets.First(p => p.Team == Team.A);
        var first = sim.Pets.First(p => p.Team == Team.B && p.Id.Value == sim.Pets.Where(p2 => p2.Team == Team.B).Min(p2 => p2.Id.Value));
        var second = sim.Pets.First(p => p.Team == Team.B && p.Id.Value != first.Id.Value);

        first.CurrentHp = 0f;

        Assert.Equal(second, sim.SelectTarget(solo));
    }

    [Fact]
    public void LockedTarget_IsKept_WhileAlive()
    {
        var sim = Sim();
        var solo = sim.Pets.First(p => p.Team == Team.A);
        sim.Step();
        var locked = solo.Target;

        sim.Step();

        Assert.Same(locked, solo.Target);
    }
}
