using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

public class DeterministicRngTests
{
    [Fact]
    public void SameSeed_ProducesIdenticalSequences()
    {
        var a = new SeededRng(12345);
        var b = new SeededRng(12345);

        var seqA = Enumerable.Range(0, 100).Select(_ => a.NextUInt64());
        var seqB = Enumerable.Range(0, 100).Select(_ => b.NextUInt64());

        Assert.Equal(seqA, seqB);
    }

    [Fact]
    public void DifferentSeeds_ProduceDifferentSequences()
    {
        var a = new SeededRng(1);
        var b = new SeededRng(2);

        var seqA = Enumerable.Range(0, 10).Select(_ => a.NextUInt64());
        var seqB = Enumerable.Range(0, 10).Select(_ => b.NextUInt64());

        Assert.NotEqual(seqA, seqB);
    }

    [Fact]
    public void ReplayedInstances_ProduceBitIdenticalStreams()
    {
        const ulong seed = 0xDEADBEEF;
        var first = new SeededRng(seed);
        var second = new SeededRng(seed);

        // Interleave different draw types in both instances the same way.
        for (var i = 0; i < 10; i++)
        {
            Assert.Equal(first.NextUInt64(), second.NextUInt64());
            Assert.Equal(first.NextDouble(), second.NextDouble());
            Assert.Equal(first.NextInt(6), second.NextInt(6));
        }
    }

    [Fact]
    public void NextDouble_IsWithinUnitInterval()
    {
        var rng = new SeededRng(42);

        var values = Enumerable.Range(0, 1000).Select(_ => rng.NextDouble());

        Assert.All(values, v => Assert.InRange(v, 0.0, 1.0));
    }

    [Fact]
    public void NextInt_IsWithinExclusiveMax()
    {
        var rng = new SeededRng(7);

        var values = Enumerable.Range(0, 1000).Select(_ => rng.NextInt(6));

        Assert.All(values, v => Assert.InRange(v, 0, 5));
    }
}
