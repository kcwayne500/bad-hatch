namespace BattlePets.Sim;

public sealed record BattleResult(Team? Winner, int TicksElapsed);

/// <summary>
/// Fixed-tick battle simulator (spec FR1). Phase 2 skeleton: advances the
/// tick counter; combat behaviors arrive in Phases 3–4.
/// </summary>
public sealed class Simulator
{
    public int Tick { get; private set; }

    private readonly BattleConfig _config;

    public Simulator(BattleConfig config) => _config = config;

    public void Step() => Tick++;

    /// <summary>
    /// Advances until the tick limit is reached. Phase 2: the only outcome
    /// at the limit is a draw; team-wipe victory detection arrives in Phase 4.
    /// </summary>
    public BattleResult RunToCompletion(int tickLimit)
    {
        while (Tick < tickLimit)
        {
            Step();
        }

        return new BattleResult(Winner: null, TicksElapsed: Tick);
    }
}
