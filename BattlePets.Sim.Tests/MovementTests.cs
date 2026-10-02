using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Movement behavior tests (spec FR3). Movement rules: melee pets approach
/// into attack range; ranged pets maintain their kiting threshold (back away
/// when too close, approach when too far, hold at range); all pets clamp to
/// arena bounds; movement is deterministic per seed.
/// </summary>
public class MovementTests
{
    private static PetStats Stats(
        float range = 0.5f, float moveSpeed = 1f, float maxHp = 100f,
        Archetype archetype = Archetype.Melee) => new(
        MaxHp: maxHp, AttackDamage: 10f, AttackCooldownTicks: 15,
        MoveSpeed: moveSpeed, Range: range, Armor: 0f, DodgeChance: 0f);

    private static Simulator Sim(ArenaBounds bounds, PetConfig a, PetConfig b) =>
        new(new BattleConfig(Seed: 5, Bounds: bounds, TeamA: [a], TeamB: [b]));

    private static float Gap(Simulator sim)
    {
        var a = sim.Pets.First(p => p.Team == Team.A);
        var b = sim.Pets.First(p => p.Team == Team.B);
        return Vec2.Distance(a.Position, b.Position);
    }

    [Fact]
    public void Melee_ClosesDistance_OverTime()
    {
        var sim = Sim(new ArenaBounds(20f, 10f),
            new PetConfig("Bruiser", Stats(range: 0.5f), Archetype.Melee),
            new PetConfig("Rascal", Stats(range: 0.5f), Archetype.Melee));

        var start = Gap(sim);
        for (var i = 0; i < 10; i++) sim.Step();

        Assert.True(Gap(sim) < start - 5f, $"expected real closing, gap only {start - Gap(sim)}");
    }

    [Fact]
    public void Melee_StopsOnceWithinAttackRange()
    {
        var sim = Sim(new ArenaBounds(20f, 10f),
            new PetConfig("Bruiser", Stats(range: 0.5f), Archetype.Melee),
            new PetConfig("Rascal", Stats(range: 0.5f), Archetype.Melee));

        for (var i = 0; i < 600; i++) sim.Step();

        Assert.True(Gap(sim) <= 0.5f + 1e-3f, $"final gap {Gap(sim)}");
    }

    [Fact]
    public void Ranged_ApproachesUntilKitingRange_ThenHolds()
    {
        // Ranged vs ranged: both close from 10 to the 4-unit kiting range,
        // then hold (neither is inside the other's range).
        var sim = Sim(new ArenaBounds(20f, 10f),
            new PetConfig("Archer", Stats(range: 4f, archetype: Archetype.Ranged), Archetype.Ranged),
            new PetConfig("Slinger", Stats(range: 4f, archetype: Archetype.Ranged), Archetype.Ranged));

        for (var i = 0; i < 600; i++) sim.Step();

        Assert.True(Math.Abs(Gap(sim) - 4f) <= 1e-2f, $"final gap {Gap(sim)}");
    }

    [Fact]
    public void Ranged_BacksAway_WhenTargetTooClose()
    {
        // Narrow arena: spawn distance is 4 (x=2 vs x=6), well inside the 6
        // range — the archer backs away toward the far wall. Equal speed
        // means the melee pursuer eventually corners it; the contract here
        // is only that the archer retreats from its spawn.
        var sim = Sim(new ArenaBounds(8f, 10f),
            new PetConfig("Archer", Stats(range: 6f, archetype: Archetype.Ranged), Archetype.Ranged),
            new PetConfig("Target", Stats(range: 0.5f), Archetype.Melee));

        for (var i = 0; i < 600; i++) sim.Step();

        var archer = sim.Pets.First(p => p.Team == Team.A);
        // Team A spawns at x=2; backing away from the target means retreating
        // toward the left wall, where it is eventually cornered.
        Assert.True(archer.Position.X <= 1e-2f, $"archer X {archer.Position.X}");
    }

    [Fact]
    public void Movement_ClampsToArenaBounds()
    {
        var sim = Sim(new ArenaBounds(8f, 10f),
            new PetConfig("Archer", Stats(range: 6f, archetype: Archetype.Ranged), Archetype.Ranged),
            new PetConfig("Target", Stats(range: 0.5f), Archetype.Melee));

        for (var i = 0; i < 600; i++) sim.Step();

        Assert.All(sim.Pets, p =>
        {
            Assert.InRange(p.Position.X, 0f, 8f);
            Assert.InRange(p.Position.Y, 0f, 10f);
        });
    }

    [Fact]
    public void Movement_IsDeterministic_ForSameSeed()
    {
        var config = new BattleConfig(Seed: 777, Bounds: new ArenaBounds(20f, 10f),
            TeamA: new List<PetConfig> { new("Bruiser", Stats()) },
            TeamB: new List<PetConfig> { new("Archer", Stats(range: 4f, archetype: Archetype.Ranged), Archetype.Ranged) });

        var sim1 = new Simulator(config);
        var sim2 = new Simulator(config);
        for (var i = 0; i < 100; i++) { sim1.Step(); sim2.Step(); }

        Assert.Equal(
            sim1.Pets.Select(p => p.Position).ToList(),
            sim2.Pets.Select(p => p.Position).ToList());
    }
}
