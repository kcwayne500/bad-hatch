using System;
using System.Collections.Generic;

namespace BattlePets.Sim;

public readonly record struct Vec2(float X, float Y)
{
    public static Vec2 operator +(Vec2 a, Vec2 b) => new(a.X + b.X, a.Y + b.Y);
    public static Vec2 operator -(Vec2 a, Vec2 b) => new(a.X - b.X, a.Y - b.Y);
    public static Vec2 operator *(Vec2 v, float s) => new(v.X * s, v.Y * s);

    public static float Distance(Vec2 a, Vec2 b)
    {
        var d = a - b;
        return MathF.Sqrt(d.X * d.X + d.Y * d.Y);
    }

    public float Length() => MathF.Sqrt(X * X + Y * Y);

    public Vec2 Normalized() => Length() is var len && len < 1e-6f ? this : this * (1f / len);
}

public sealed record PetId(int Value);

public sealed record WorldPet(PetId Id, PetConfig Config, Team Team, Vec2 Position);

/// <summary>
/// Immutable starting state of a battle, created from a BattleConfig.
/// Team A spawns on the left half, Team B on the right half, spread
/// vertically centered. Deterministic placement — no RNG involved yet.
/// </summary>
public sealed class World
{
    public ulong Seed { get; }
    public ArenaBounds Bounds { get; }
    public IReadOnlyList<WorldPet> Pets { get; }

    private World(ulong seed, ArenaBounds bounds, IReadOnlyList<WorldPet> pets)
    {
        Seed = seed;
        Bounds = bounds;
        Pets = pets;
    }

    public static World Create(BattleConfig config)
    {
        var pets = new List<WorldPet>();
        var nextId = 0;

        pets.AddRange(PlaceTeam(config.TeamA, Team.A, config.Bounds, () => new PetId(nextId++)));
        pets.AddRange(PlaceTeam(config.TeamB, Team.B, config.Bounds, () => new PetId(nextId++)));

        return new World(config.Seed, config.Bounds, pets);
    }

    private static IEnumerable<WorldPet> PlaceTeam(
        IReadOnlyList<PetConfig> configs, Team team, ArenaBounds bounds,
        Func<PetId> nextId)
    {
        var x = team == Team.A ? bounds.Width * 0.25f : bounds.Width * 0.75f;
        var spacing = bounds.Height / (configs.Count + 1);

        for (var i = 0; i < configs.Count; i++)
        {
            var y = spacing * (i + 1);
            yield return new WorldPet(nextId(), configs[i], team, new Vec2(x, y));
        }
    }
}
