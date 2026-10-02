using BattlePets.Sim;

namespace BattlePets.Sim.Tests;

public class WorldStateTests
{
    private static readonly PetStats DefaultStats =
        new(MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private static BattleConfig TwoPetConfig() => new(
        Seed: 99,
        Bounds: new ArenaBounds(Width: 20f, Height: 10f),
        TeamA: new List<PetConfig> { new("Nugget", DefaultStats) },
        TeamB: new List<PetConfig> { new("Biscuit", DefaultStats) });

    [Fact]
    public void World_FromConfig_PlacesTeamAOnLeftHalf()
    {
        var world = World.Create(TwoPetConfig());

        var pet = world.Pets.Single(p => p.Config.Name == "Nugget");
        Assert.True(pet.Position.X < world.Bounds.Width / 2f);
    }

    [Fact]
    public void World_FromConfig_PlacesTeamBOnRightHalf()
    {
        var world = World.Create(TwoPetConfig());

        var pet = world.Pets.Single(p => p.Config.Name == "Biscuit");
        Assert.True(pet.Position.X > world.Bounds.Width / 2f);
    }

    [Fact]
    public void World_FromConfig_AssignsUniqueIdsAndCorrectTeams()
    {
        var config = TwoPetConfig();

        var world = World.Create(config);

        Assert.Equal(2, world.Pets.Count);
        Assert.Equal(2, world.Pets.Select(p => p.Id).Distinct().Count());
        Assert.All(world.Pets.Where(p => p.Config.Name == "Nugget"),
            p => Assert.Equal(Team.A, p.Team));
        Assert.All(world.Pets.Where(p => p.Config.Name == "Biscuit"),
            p => Assert.Equal(Team.B, p.Team));
    }

    [Fact]
    public void World_FromConfig_StoresBoundsAndSeed()
    {
        var config = TwoPetConfig();

        var world = World.Create(config);

        Assert.Equal(config.Bounds, world.Bounds);
        Assert.Equal(config.Seed, world.Seed);
    }
}
