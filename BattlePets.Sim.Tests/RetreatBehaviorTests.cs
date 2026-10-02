using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Temperament retreat behavior tests (spec FR3 + product.md temperament
/// rules). Timid pets flee below 30% HP (regardless of archetype), Bold
/// pets never retreat first, Aggressive pets keep chasing a fleeing target.
/// Damage is not simulated yet, so HP is set directly to drive state.
/// </summary>
public class RetreatBehaviorTests
{
    private static readonly PetStats DefaultStats =
        new(MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static Simulator Sim(Temperament a, Temperament b) =>
        new(new BattleConfig(
            Seed: 11,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: new List<PetConfig> { new("Alpha", DefaultStats, Temperament: a) },
            TeamB: new List<PetConfig> { new("Beta", DefaultStats, Temperament: b) }));

    private static SimPet Pet(Simulator sim, Team team) => sim.Pets.First(p => p.Team == team);

    [Fact]
    public void Timid_Flees_WhenBelowHpThreshold()
    {
        var sim = Sim(Temperament.Timid, Temperament.Bold);
        var coward = Pet(sim, Team.A);
        coward.CurrentHp = 20f; // below the 30% retreat threshold
        var spawnX = coward.Position.X;

        for (var i = 0; i < 5; i++) sim.Step();

        Assert.True(coward.Position.X < spawnX, $"coward X {coward.Position.X}");
    }

    [Fact]
    public void Timid_DoesNotFlee_AboveHpThreshold()
    {
        var sim = Sim(Temperament.Timid, Temperament.Bold);
        var coward = Pet(sim, Team.A);
        coward.CurrentHp = 50f; // above threshold: normal approach behavior
        var spawnX = coward.Position.X;

        for (var i = 0; i < 5; i++) sim.Step();

        Assert.True(coward.Position.X > spawnX, $"coward X {coward.Position.X}");
    }

    [Fact]
    public void Bold_NeverRetreats_EvenWhenWounded()
    {
        var sim = Sim(Temperament.Bold, Temperament.Bold);
        var brave = Pet(sim, Team.A);
        brave.CurrentHp = 5f;
        var spawnX = brave.Position.X;

        for (var i = 0; i < 5; i++) sim.Step();

        Assert.True(brave.Position.X > spawnX, $"brave X {brave.Position.X}");
    }

    [Fact]
    public void Aggressive_Chases_FleeingTarget()
    {
        var sim = Sim(Temperament.Aggressive, Temperament.Timid);
        var pursuer = Pet(sim, Team.A);
        var fleeing = Pet(sim, Team.B);
        fleeing.CurrentHp = 10f; // the Beta pet turns and runs
        var startGap = Vec2.Distance(pursuer.Position, fleeing.Position);

        for (var i = 0; i < 600; i++) sim.Step();

        // The fleeing pet is cornered at the far wall; an aggressive pursuer
        // closes the gap to attack range instead of letting it escape.
        Assert.True(Vec2.Distance(pursuer.Position, fleeing.Position) < startGap - 3f);
    }
}
