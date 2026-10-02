using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

/// <summary>
/// Melee attack tests (spec FR3/FR4). Pets are frozen at exact contact
/// distance (MoveSpeed 0, Range 10 = spawn gap) so attack timing is fully
/// deterministic. Rules: attack the moment in range, then every
/// AttackCooldownTicks; damage = max(0, attack − armor); every attack is an
/// AttackedEvent on the tick it lands.
/// </summary>
public class MeleeAttackTests
{
    private static PetStats Stats(float attackDamage = 10f, int cooldown = 3, float armor = 0f) => new(
        MaxHp: 100f, AttackDamage: attackDamage, AttackCooldownTicks: cooldown,
        MoveSpeed: 0f, Range: 10f, Armor: armor, DodgeChance: 0f);

    private static Simulator Sim(PetStats a, PetStats b) => new(new BattleConfig(
        Seed: 13,
        Bounds: new ArenaBounds(20f, 10f),
        TeamA: new List<PetConfig> { new("Alpha", a) },
        TeamB: new List<PetConfig> { new("Beta", b) }));

    [Fact]
    public void InRange_PetAttacks_OnFirstTick()
    {
        var sim = Sim(Stats(), Stats());

        sim.Step();

        Assert.Equal(90f, Pet(sim, Team.B).CurrentHp);
    }

    [Fact]
    public void Cooldown_SpacesAttacks()
    {
        var sim = Sim(Stats(cooldown: 3), Stats());

        for (var i = 0; i < 7; i++) sim.Step();

        // Attacks land on ticks 1, 4 and 7 (first attack immediate, then
        // every 3 ticks): three hits total.
        Assert.Equal(70f, Pet(sim, Team.B).CurrentHp);
    }

    [Fact]
    public void BothPets_ExchangeAttacks()
    {
        var sim = Sim(Stats(cooldown: 3), Stats(cooldown: 5));

        for (var i = 0; i < 5; i++) sim.Step();

        // Alpha (cooldown 3) hits on ticks 1 and 4; Beta (cooldown 5) on
        // tick 1 only.
        Assert.Equal(80f, Pet(sim, Team.B).CurrentHp);
        Assert.Equal(90f, Pet(sim, Team.A).CurrentHp);
    }

    [Fact]
    public void Armor_MitigatesDamage()
    {
        var sim = Sim(Stats(attackDamage: 10f), Stats(armor: 4f));

        sim.Step();

        // Alpha's hit: 10 − 4 armor = 6 damage. (Beta also lands its own
        // hit on Alpha, which doesn't affect Beta's HP.)
        Assert.Equal(94f, Pet(sim, Team.B).CurrentHp);
    }

    [Fact]
    public void OutOfRange_PetsNeverAttack()
    {
        var sim = new Simulator(new BattleConfig(
            Seed: 13,
            Bounds: new ArenaBounds(40f, 10f),
            TeamA: new List<PetConfig> { new("Alpha", Stats()) },
            TeamB: new List<PetConfig> { new("Beta", Stats()) }));

        for (var i = 0; i < 20; i++) sim.Step();

        Assert.DoesNotContain(sim.Events, e => e is AttackedEvent);
        Assert.Equal(100f, Pet(sim, Team.B).CurrentHp);
    }

    [Fact]
    public void AttackedEvent_CarriesTickAttackerTargetAndDamage()
    {
        var sim = Sim(Stats(attackDamage: 10f), Stats(armor: 4f));

        sim.RunToCompletion(tickLimit: 1);

        // Both pets start off cooldown, so both attack on tick 1; isolate
        // Alpha's hit on Beta.
        var attacked = Assert.IsType<AttackedEvent>(sim.Events.Single(e =>
            e is AttackedEvent a && a.Attacker.Team == Team.A));
        Assert.Equal(1, attacked.Tick);
        Assert.Equal(Team.B, attacked.Target.Team);
        Assert.Equal(6f, attacked.Damage);
    }

    private static SimPet Pet(Simulator sim, Team team) => sim.Pets.First(p => p.Team == team);
}
