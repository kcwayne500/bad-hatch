#nullable enable
namespace BattlePets.Sim;

/// <summary>
/// Mutable per-battle state of one pet inside the Simulator (positions,
/// HP, current target). Created from a WorldPet spawn; never shared with
/// configs, which stay immutable.
/// </summary>
public sealed class SimPet
{
    public PetId Id { get; }
    public PetConfig Config { get; }
    public Team Team { get; }
    public Vec2 Position { get; set; }
    public float CurrentHp { get; set; }
    public SimPet? Target { get; set; }

    /// <summary>Ticks since this pet last attacked; initialized to the
    /// cooldown so the first in-range tick attacks immediately.</summary>
    public int TicksSinceLastAttack { get; set; }

    public bool IsAlive => CurrentHp > 0;

    public SimPet(WorldPet spawn)
    {
        Id = spawn.Id;
        Config = spawn.Config;
        Team = spawn.Team;
        Position = spawn.Position;
        CurrentHp = spawn.Config.Stats.MaxHp;
        TicksSinceLastAttack = spawn.Config.Stats.AttackCooldownTicks;
    }
}
