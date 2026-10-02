using System;
using System.Collections.Generic;
using System.Linq;

namespace BattlePets.Sim;

/// <summary>
/// Presentation commands produced from the battle event stream (slice
/// Phase 4). Pure data: Unity maps each command to an animation trigger,
/// a health-bar update or a log line. Carries the source tick so playback
/// can stay synchronized with deterministic replays.
/// </summary>
public abstract record ViewCommand(int Tick);

public sealed record PlayAnimCommand(int Tick, PetId Pet, string Anim) : ViewCommand(Tick);

public sealed record HpCommand(int Tick, PetId Pet, float Hp, float MaxHp) : ViewCommand(Tick);

public sealed record LogCommand(int Tick, string Message) : ViewCommand(Tick);

public sealed record BattleEndCommand(int Tick, Team? Winner) : ViewCommand(Tick);

/// <summary>
/// Stateless mapper: event stream in, presentation commands out. No battle
/// logic lives here — damage tracking is bookkeeping for display only.
/// </summary>
public static class BattleDirector
{
    public static List<ViewCommand> Map(IReadOnlyList<BattleEvent> events)
    {
        var commands = new List<ViewCommand>();
        var hp = new Dictionary<PetId, float>();
        var maxHp = new Dictionary<PetId, float>();

        foreach (var e in events)
        {
            switch (e)
            {
                case SpawnedEvent s:
                    hp[s.Pet.Id] = s.Pet.Config.Stats.MaxHp;
                    maxHp[s.Pet.Id] = s.Pet.Config.Stats.MaxHp;
                    commands.Add(new HpCommand(e.Tick, s.Pet.Id, s.Pet.Config.Stats.MaxHp, s.Pet.Config.Stats.MaxHp));
                    commands.Add(new PlayAnimCommand(e.Tick, s.Pet.Id, "idle"));
                    break;
                case MovedEvent m:
                    commands.Add(new PlayAnimCommand(e.Tick, m.Pet, "walk"));
                    break;
                case AttackedEvent a:
                    commands.Add(new PlayAnimCommand(e.Tick, a.Attacker.Id, "attack"));
                    ApplyDamage(commands, e.Tick, a.Target, a.Damage, hp, maxHp);
                    break;
                case ProjectileSpawnedEvent p:
                    commands.Add(new PlayAnimCommand(e.Tick, p.Attacker.Id, "attack"));
                    break;
                case ProjectileHitEvent h:
                    ApplyDamage(commands, e.Tick, h.Target, h.Damage, hp, maxHp);
                    break;
                case DodgedEvent d:
                    commands.Add(new LogCommand(e.Tick, $"{d.Target.Config.Name} dodges {d.Attacker.Config.Name}!"));
                    break;
                case KoedEvent k:
                    hp[k.Pet.Id] = 0f;
                    commands.Add(new HpCommand(e.Tick, k.Pet.Id, 0f, maxHp.GetValueOrDefault(k.Pet.Id, k.Pet.Config.Stats.MaxHp)));
                    commands.Add(new PlayAnimCommand(e.Tick, k.Pet.Id, "ko"));
                    commands.Add(new LogCommand(e.Tick, $"{k.Pet.Config.Name} is knocked out!"));
                    break;
                case BattleEndedEvent end:
                    commands.Add(new LogCommand(e.Tick, end.Winner is Team w ? $"Team {w} wins!" : "Draw!"));
                    commands.Add(new BattleEndCommand(e.Tick, end.Winner));
                    break;
            }
        }

        return commands;
    }

    private static void ApplyDamage(List<ViewCommand> commands, int tick, SimPet target,
        float damage, Dictionary<PetId, float> hp, Dictionary<PetId, float> maxHp)
    {
        float max = maxHp.GetValueOrDefault(target.Id, target.Config.Stats.MaxHp);
        float next = MathF.Max(0f, hp.GetValueOrDefault(target.Id, max) - damage);
        hp[target.Id] = next;
        commands.Add(new HpCommand(tick, target.Id, next, max));
        commands.Add(new PlayAnimCommand(tick, target.Id, "hurt"));
        commands.Add(new LogCommand(tick, $"{target.Config.Name} takes {damage:0} damage."));
    }
}
