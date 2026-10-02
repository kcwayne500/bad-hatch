using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Ranged attack tests (spec FR3/FR4). Ranged pets spawn homing projectiles
/// instead of hitting instantly: damage is locked at spawn (dodge rolled
/// then), the projectile travels a deterministic number of ticks
/// (ceil(distance / 5 units per tick)) and hits on arrival unless the
/// target already died mid-flight.
/// </summary>
public class ProjectileTests
{
    private static PetStats Ranged(float attackDamage = 10f, int cooldown = 3, float dodge = 0f) => new(
        MaxHp: 100f, AttackDamage: attackDamage, AttackCooldownTicks: cooldown,
        MoveSpeed: 0f, Range: 10f, Armor: 0f, DodgeChance: dodge);

    private static Simulator Sim(PetStats a, PetStats b) => new(new BattleConfig(
        Seed: 17,
        Bounds: new ArenaBounds(20f, 10f),
        TeamA: new List<PetConfig> { new("Alpha", a, Archetype.Ranged) },
        TeamB: new List<PetConfig> { new("Beta", b) }));

    [Fact]
    public void RangedAttack_SpawnsProjectile_NoInstantDamage()
    {
        var sim = Sim(Ranged(), Ranged());

        sim.Step();

        Assert.Contains(sim.Events, e => e is ProjectileSpawnedEvent);
        // Distance 10 / speed 5 = 2 travel ticks: the hit has not landed yet.
        Assert.Equal(100f, sim.Pets.First(p => p.Team == Team.B).CurrentHp);
    }

    [Fact]
    public void Projectile_TravelsDeterministically_ThenHits()
    {
        var sim = Sim(Ranged(), Ranged());

        // Spawn on tick 1, travel 2 ticks, hit on tick 3.
        for (var i = 0; i < 3; i++) sim.Step();

        Assert.Equal(90f, sim.Pets.First(p => p.Team == Team.B).CurrentHp);
        var hit = Assert.IsType<ProjectileHitEvent>(sim.Events.Single(e => e is ProjectileHitEvent));
        Assert.Equal(3, hit.Tick);
    }

    [Fact]
    public void ProjectileSpawn_CarriesArrivalTick()
    {
        var sim = Sim(Ranged(), Ranged());

        sim.RunToCompletion(tickLimit: 1);

        var spawn = Assert.IsType<ProjectileSpawnedEvent>(sim.Events.Single(e => e is ProjectileSpawnedEvent));
        Assert.Equal(1, spawn.Tick);
        Assert.Equal(3, spawn.ArrivalTick);
        Assert.Equal(10f, spawn.Damage);
    }

    [Fact]
    public void Projectile_Fizzles_IfTargetDiesMidFlight()
    {
        var sim = Sim(Ranged(), Ranged(cooldown: 3));
        var beta = sim.Pets.First(p => p.Team == Team.B);
        beta.CurrentHp = 1f;

        // Beta dies from an earlier source before the projectile arrives;
        // simulate by zeroing HP directly after the spawn tick.
        sim.Step();
        beta.CurrentHp = 0f;
        for (var i = 0; i < 3; i++) sim.Step();

        Assert.DoesNotContain(sim.Events, e => e is ProjectileHitEvent);
    }

    private static SimPet Pet(Simulator sim, Team team) => sim.Pets.First(p => p.Team == team);
}
