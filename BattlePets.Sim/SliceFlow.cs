using System.Collections.Generic;

namespace BattlePets.Sim;

/// <summary>
/// One rung of the slice ladder: fixed opponent identity + stats (spec
/// FR2). Difficulty rises per battle.
/// </summary>
public sealed record LadderOpponent(string Name, PetStats Stats);

/// <summary>
/// Playable-slice game flow (spec FR2/FR5): a 3-battle ladder for a single
/// raised pet. The player's battle config always uses RaiseState's
/// EffectiveStats, so feeding/training between battles is visible in
/// combat. A win advances; a defeat retries the same rung; three wins
/// complete the slice. Pure state + rules, no Unity types.
/// </summary>
public sealed class SliceFlow
{
    public static readonly IReadOnlyList<LadderOpponent> Ladder =
    [
        new("Nibbles", new PetStats(
            MaxHp: 80f, AttackDamage: 8f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f)),
        new("Frost", new PetStats(
            MaxHp: 110f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1.1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f)),
        new("Champion", new PetStats(
            MaxHp: 140f, AttackDamage: 13f, AttackCooldownTicks: 14,
            MoveSpeed: 1.2f, Range: 0.5f, Armor: 1f, DodgeChance: 0.05f)),
    ];

    public const ulong BaseSeed = 20261002;

    private readonly PetStats _baseStats;

    public RaiseState Raise { get; }
    public int BattleIndex { get; private set; }
    public bool SliceComplete { get; private set; }
    public string OpponentName => Ladder[BattleIndex].Name;

    public SliceFlow(PetStats baseStats, string name = "Rusty")
    {
        _baseStats = baseStats;
        Raise = new RaiseState(baseStats, name);
    }

    /// <summary>Deterministic battle config for the current rung. The seed
    /// is derived from the rung so every battle is a stable replay.</summary>
    public BattleConfig NextBattle()
    {
        var opponent = Ladder[BattleIndex];
        return new BattleConfig(
            Seed: BaseSeed + (ulong)BattleIndex,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: [new PetConfig(Raise.Name, Raise.EffectiveStats)],
            TeamB: [new PetConfig(opponent.Name, opponent.Stats)]);
    }

    /// <summary>Feed the battle outcome back. Returns true when the win
    /// advanced the ladder (false for a defeat — same rung retries).</summary>
    public bool ReportResult(Team? winner)
    {
        if (SliceComplete || winner is not Team.A) return false;
        BattleIndex++;
        SliceComplete = BattleIndex >= Ladder.Count;
        return true;
    }
}
