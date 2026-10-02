using System.Text;

namespace BattlePets.Sim;

/// <summary>
/// Final outcome summary of one simulated battle (spec FR4).
/// </summary>
public record BattleSummary(Team? Winner, int Ticks, IReadOnlyList<string> KoedPetNames);

/// <summary>
/// Aggregated statistics over N seeded battles run from one config template
/// (spec FR4): battle i uses seed template.Seed + i.
/// </summary>
public record BatchSummary(
    int Count,
    int TeamAWins,
    int TeamBWins,
    int Draws,
    double AverageTicks,
    IReadOnlyDictionary<string, int> KoCounts);

/// <summary>
/// Renders a single battle's outcome as a readable text report, and batches
/// many seeded battles into aggregate balance statistics.
/// </summary>
public static class BattleReport
{
    public static string Render(BattleResult result, IReadOnlyList<BattleEvent> events, IReadOnlyList<SimPet> pets)
    {
        var sb = new StringBuilder();
        sb.AppendLine(result.Winner is null ? "Draw" : $"Winner: Team {result.Winner}");
        sb.AppendLine($"Ticks: {result.TicksElapsed}");

        var koed = events.OfType<KoedEvent>().Select(e => e.Pet.Config.Name).ToList();
        if (koed.Count > 0)
        {
            sb.AppendLine($"KO'd: {string.Join(", ", koed)}");
        }

        return sb.ToString().TrimEnd();
    }
}

public static class BatchRunner
{
    public static BatchSummary Run(BattleConfig template, int count, int tickLimit)
    {
        int aWins = 0, bWins = 0, draws = 0;
        long totalTicks = 0;
        var koCounts = new Dictionary<string, int>();

        for (var i = 0; i < count; i++)
        {
            var config = template with { Seed = template.Seed + (ulong)i };
            var sim = new Simulator(config);
            var result = sim.RunToCompletion(tickLimit);

            switch (result.Winner)
            {
                case Team.A: aWins++; break;
                case Team.B: bWins++; break;
                default: draws++; break;
            }

            totalTicks += result.TicksElapsed;

            foreach (var ko in sim.Events.OfType<KoedEvent>())
            {
                var name = ko.Pet.Config.Name;
                koCounts[name] = koCounts.GetValueOrDefault(name) + 1;
            }
        }

        return new BatchSummary(
            Count: count,
            TeamAWins: aWins,
            TeamBWins: bWins,
            Draws: draws,
            AverageTicks: count == 0 ? 0 : (double)totalTicks / count,
            KoCounts: koCounts);
    }
}
