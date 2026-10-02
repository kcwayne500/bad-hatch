namespace BattlePets.Sim;

public sealed record BattleResult(Team? Winner, int TicksElapsed);

/// <summary>
/// Fixed-tick battle simulator (spec FR1). Phase 2 skeleton: advances the
/// tick counter and records the tick-ordered event stream; combat behaviors
/// arrive in Phases 3–4.
/// </summary>
public sealed class Simulator
{
    public int Tick { get; private set; }

    public IReadOnlyList<BattleEvent> Events { get; }

    public IReadOnlyList<SimPet> Pets { get; }

    private readonly BattleConfig _config;
    private readonly SeededRng _rng;
    private readonly List<BattleEvent> _events = [];
    private readonly List<SimPet> _pets;
    private readonly List<Projectile> _projectiles = [];

    public Simulator(BattleConfig config)
    {
        _config = config;
        _rng = new SeededRng(config.Seed);
        Events = _events.AsReadOnly();
        _pets = World.Create(config).Pets.Select(sp => new SimPet(sp)).ToList();
        Pets = _pets.AsReadOnly();
    }

    public void Step()
    {
        Tick++;

        foreach (var pet in _pets.Where(p => p.IsAlive))
        {
            if (pet.Target is null || !pet.Target.IsAlive)
            {
                pet.Target = SelectTarget(pet);
            }

            MovePet(pet);
            TryAttack(pet);
            pet.TicksSinceLastAttack++;
        }

        AdvanceProjectiles();
    }

    /// <summary>
    /// Attack resolution (spec FR3): when in range and off cooldown, the pet
    /// attacks. Each attack consumes one roll from the seeded RNG stream for
    /// the target's dodge check — damage = max(0, attack − armor).
    /// </summary>
    private void TryAttack(SimPet pet)
    {
        var target = pet.Target;
        if (target is null || !target.IsAlive)
        {
            return;
        }

        if (pet.TicksSinceLastAttack < pet.Config.Stats.AttackCooldownTicks
            || Vec2.Distance(pet.Position, target.Position) > pet.Config.Stats.Range)
        {
            return;
        }

        pet.TicksSinceLastAttack = 0;

        var damage = MathF.Max(0f, pet.Config.Stats.AttackDamage - target.Config.Stats.Armor);

        if (_rng.NextDouble() < target.Config.Stats.DodgeChance)
        {
            _events.Add(new DodgedEvent(Tick, pet, target));
            return;
        }

        if (pet.Config.Archetype == Archetype.Ranged)
        {
            LaunchProjectile(pet, target, damage);
            return;
        }

        target.CurrentHp -= damage;
        _events.Add(new AttackedEvent(Tick, pet, target, damage));
    }

    /// <summary>Projectile travel speed in arena units per tick.</summary>
    private const float ProjectileSpeed = 5f;

    private void LaunchProjectile(SimPet attacker, SimPet target, float damage)
    {
        var travelTicks = (int)MathF.Ceiling(Vec2.Distance(attacker.Position, target.Position) / ProjectileSpeed);
        _projectiles.Add(new Projectile(target, damage, Tick + travelTicks));
        _events.Add(new ProjectileSpawnedEvent(Tick, attacker, target, damage, Tick + travelTicks));
    }

    private void AdvanceProjectiles()
    {
        for (var i = _projectiles.Count - 1; i >= 0; i--)
        {
            var projectile = _projectiles[i];
            if (projectile.ArrivalTick != Tick)
            {
                continue;
            }

            _projectiles.RemoveAt(i);
            if (projectile.Target.IsAlive)
            {
                projectile.Target.CurrentHp -= projectile.Damage;
                _events.Add(new ProjectileHitEvent(Tick, projectile.Target, projectile.Damage));
            }
        }
    }

    private sealed record Projectile(SimPet Target, float Damage, int ArrivalTick);

    /// <summary>
    /// Target selection (spec FR3): nearest alive enemy by default; Clever
    /// temperament targets the weakest enemy (lowest current HP). Ties break
    /// deterministically by pet id.
    /// </summary>
    internal SimPet? SelectTarget(SimPet pet) =>
        _pets.Where(e => e.Team != pet.Team && e.IsAlive)
             .Select(e => (Pet: e, Score: pet.Config.Temperament == Temperament.Clever
                 ? e.CurrentHp
                 : Vec2.Distance(pet.Position, e.Position)))
             .OrderBy(x => x.Score)
             .ThenBy(x => x.Pet.Id.Value)
             .Select(x => x.Pet)
             .FirstOrDefault();

    /// <summary>Timid pets flee when below this fraction of max HP.</summary>
    private const float TimidRetreatHpFraction = 0.3f;

    /// <summary>
    /// Archetype movement (spec FR3): melee approaches until within attack
    /// range; ranged holds its kiting range (backs away when the target is
    /// inside it, approaches when outside). Temperament layer: a Timid pet
    /// below the retreat threshold flees from its target instead. Bold never
    /// retreats. All movement clamps to arena bounds; movement never
    /// overshoots the equilibrium distance in one tick.
    /// </summary>
    private void MovePet(SimPet pet)
    {
        var target = pet.Target;
        if (target is null)
        {
            return;
        }

        var offset = target.Position - pet.Position;
        var dist = offset.Length();
        if (dist < 1e-6f)
        {
            return;
        }

        var dir = offset * (1f / dist);
        var range = pet.Config.Stats.Range;
        var speed = pet.Config.Stats.MoveSpeed;

        var fleeing = pet.Config.Temperament == Temperament.Timid
                      && pet.CurrentHp < TimidRetreatHpFraction * pet.Config.Stats.MaxHp;

        Vec2 newPos;
        if (fleeing)
        {
            newPos = pet.Position - dir * speed;
        }
        else if (pet.Config.Archetype == Archetype.Ranged)
        {
            var step = MathF.Min(speed, MathF.Abs(dist - range));
            newPos = dist < range ? pet.Position - dir * step : pet.Position + dir * step;
        }
        else
        {
            newPos = dist > range ? pet.Position + dir * MathF.Min(speed, dist - range) : pet.Position;
        }

        newPos = new Vec2(
            Math.Clamp(newPos.X, 0f, _config.Bounds.Width),
            Math.Clamp(newPos.Y, 0f, _config.Bounds.Height));

        if (newPos != pet.Position)
        {
            _events.Add(new MovedEvent(Tick, pet.Id, pet.Position, newPos));
            pet.Position = newPos;
        }
    }

    /// <summary>
    /// Advances until the tick limit is reached. Phase 2: the only outcome
    /// at the limit is a draw; team-wipe victory detection arrives in Phase 4.
    /// </summary>
    public BattleResult RunToCompletion(int tickLimit)
    {
        var world = World.Create(_config);

        foreach (var pet in world.Pets)
        {
            _events.Add(new SpawnedEvent(Tick, pet));
        }

        while (Tick < tickLimit)
        {
            Step();
        }

        _events.Add(new BattleEndedEvent(Tick, Winner: null));
        return new BattleResult(Winner: null, TicksElapsed: Tick);
    }
}
