using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// KO and battle resolution tests (spec FR3/FR4). Damage that reduces HP to
/// 0 emits a KoedEvent; a KO'd pet stops acting; when a whole team is wiped
/// the battle ends immediately with the surviving team as winner
/// (BattleEndedEvent carries it); the tick cap still produces a draw.
/// </summary>
public class BattleResolutionTests
{
    private static PetStats Stats(float attackDamage = 10f, int cooldown = 1, float maxHp = 100f) => new(
        MaxHp: maxHp, AttackDamage: attackDamage, AttackCooldownTicks: cooldown,
        MoveSpeed: 0f, Range: 10f, Armor: 0f, DodgeChance: 0f);

    private static Simulator Sim((string name, PetStats stats) a, (string name, PetStats stats) b) => new(
        new BattleConfig(
            Seed: 23,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: new List<PetConfig> { new(a.name, a.stats) },
            TeamB: new List<PetConfig> { new(b.name, b.stats) }));

    [Fact]
    public void LethalHit_EmitsKoedEvent()
    {
        var sim = Sim(("Alpha", Stats(attackDamage: 100f)), ("Beta", Stats()));

        sim.RunToCompletion(tickLimit: 5);

        var ko = Assert.IsType<KoedEvent>(sim.Events.Single(e => e is KoedEvent));
        Assert.Equal(Team.B, ko.Pet.Team);
    }

    [Fact]
    public void KoedPet_StopsActing()
    {
        var sim = Sim(("Alpha", Stats(attackDamage: 100f)), ("Beta", Stats()));

        sim.RunToCompletion(tickLimit: 5);

        var beta = sim.Pets.First(p => p.Team == Team.B);
        Assert.False(beta.IsAlive);
        // No events after the KO tick may originate from the dead pet.
        var koTick = sim.Events.OfType<KoedEvent>().Single().Tick;
        Assert.DoesNotContain(sim.Events.OfType<AttackedEvent>(), e =>
            e.Tick > koTick && (e.Attacker.Team == Team.B || e.Target.Team == Team.A));
    }

    [Fact]
    public void TeamWipe_EndsBattleImmediately_WithSurvivingTeamWinner()
    {
        var sim = Sim(("Alpha", Stats(attackDamage: 100f)), ("Beta", Stats()));

        var result = sim.RunToCompletion(tickLimit: 100);

        Assert.Equal(Team.A, result.Winner);
        var ended = Assert.IsType<BattleEndedEvent>(sim.Events.Last());
        Assert.Equal(Team.A, ended.Winner);
        // Battle ended long before the tick cap.
        Assert.True(ended.Tick < 100);
        // No simulated actions after the battle ended.
        Assert.All(sim.Events, e => Assert.True(e.Tick <= ended.Tick));
    }

    [Fact]
    public void TickCap_StillProducesDraw()
    {
        var sim = Sim(("Alpha", Stats(attackDamage: 1f, cooldown: 50)), ("Beta", Stats(attackDamage: 1f, cooldown: 50)));

        var result = sim.RunToCompletion(tickLimit: 25);

        Assert.Null(result.Winner);
    }

    [Fact]
    public void SurvivingPet_KeepsWoundedHp_AfterVictory()
    {
        var sim = Sim(("Alpha", Stats(attackDamage: 1f, cooldown: 50)), ("Beta", Stats(attackDamage: 1f, cooldown: 50)));

        sim.RunToCompletion(tickLimit: 25);

        // Each pet lands exactly one 1-damage hit (tick 1, cooldown 50).
        Assert.Equal(99f, sim.Pets.First(p => p.Team == Team.A).CurrentHp);
    }
}
