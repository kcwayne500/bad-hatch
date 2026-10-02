namespace BattlePets.Sim;

/// <summary>
/// Base record for all battle events (spec FR4). Every event is stamped with
/// the simulation tick it occurred on; the stream is the future input for
/// rendering, replays, and ghost battles. Later phases add Moved, Attacked,
/// ProjectileHit and Koed events.
/// </summary>
public abstract record BattleEvent(int Tick);

public sealed record SpawnedEvent(int Tick, WorldPet Pet) : BattleEvent(Tick);

public sealed record MovedEvent(int Tick, PetId Pet, Vec2 From, Vec2 To) : BattleEvent(Tick);

public sealed record AttackedEvent(int Tick, SimPet Attacker, SimPet Target, float Damage) : BattleEvent(Tick);

public sealed record ProjectileSpawnedEvent(int Tick, SimPet Attacker, SimPet Target, float Damage, int ArrivalTick) : BattleEvent(Tick);

public sealed record ProjectileHitEvent(int Tick, SimPet Target, float Damage) : BattleEvent(Tick);

public sealed record DodgedEvent(int Tick, SimPet Attacker, SimPet Target) : BattleEvent(Tick);

public sealed record KoedEvent(int Tick, SimPet Pet) : BattleEvent(Tick);

public sealed record BattleEndedEvent(int Tick, Team? Winner) : BattleEvent(Tick);
