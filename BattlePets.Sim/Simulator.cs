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

    private readonly BattleConfig _config;
    private readonly List<BattleEvent> _events = [];

    public Simulator(BattleConfig config)
    {
        _config = config;
        Events = _events.AsReadOnly();
    }

    public void Step() => Tick++;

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
