using System;

namespace BattlePets.Sim;

/// <summary>
/// SplitMix64 — a small, fully deterministic 64-bit PRNG.
/// Chosen over System.Random because its output is specified by the algorithm
/// itself, guaranteeing bit-identical streams on every runtime version —
/// a hard requirement for replays and ghost battles.
/// </summary>
public sealed class SeededRng
{
    private ulong _state;

    public SeededRng(ulong seed) => _state = seed;

    public ulong NextUInt64()
    {
        _state += 0x9E3779B97F4A7C15UL;
        var z = _state;
        z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL;
        z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL;
        return z ^ (z >> 31);
    }

    /// <summary>Uniform double in [0, 1).</summary>
    public double NextDouble() => (NextUInt64() >> 11) * (1.0 / (1UL << 53));

    /// <summary>Uniform int in [0, exclusiveMax). Modulo bias is negligible
    /// at gameplay scales; revisit only if ranges grow large.</summary>
    public int NextInt(int exclusiveMax)
    {
        if (exclusiveMax <= 0)
        {
            throw new ArgumentOutOfRangeException(nameof(exclusiveMax));
        }

        return (int)(NextUInt64() % (ulong)exclusiveMax);
    }
}
