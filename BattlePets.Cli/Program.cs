using System.Text.Json;
using System.Text.Json.Serialization;
using BattlePets.Sim;

// Thin arg-parser/printer over the pure sim logic (BattleReport/BatchRunner).
// Spec FR4: `battle run --config <json> --seed <n>` renders one readable
// report; `battle batch --config <json> --count <n>` aggregates stats.
// (The CLI binary is invoked as `dotnet run --project BattlePets.Cli -- <cmd> ...`.)

// Enums (Archetype, Temperament, ...) are spelled as strings in JSON.
var jsonOptions = new JsonSerializerOptions
{
    Converters = { new JsonStringEnumConverter() },
};

if (args.Length == 0)
{
    PrintUsage();
    return 1;
}

try
{
    switch (args[0])
    {
        case "run":
            return RunBattle(args, jsonOptions);
        case "batch":
            return RunBatch(args, jsonOptions);
        default:
            PrintUsage();
            return 1;
    }
}
catch (Exception ex)
{
    Console.Error.WriteLine($"error: {ex.Message}");
    return 1;
}

static int RunBattle(string[] args, JsonSerializerOptions jsonOptions)
{
    var configPath = RequireOption(args, "--config");
    var seed = ulong.Parse(RequireOption(args, "--seed"));
    var tickLimit = int.TryParse(GetOption(args, "--ticks"), out var t) ? t : 300;

    var template = JsonSerializer.Deserialize<BattleConfig>(File.ReadAllText(configPath), jsonOptions)
                   ?? throw new InvalidOperationException($"Could not parse config '{configPath}'.");
    var config = template with { Seed = seed };

    var sim = new Simulator(config);
    var result = sim.RunToCompletion(tickLimit);
    Console.WriteLine(BattleReport.Render(result, sim.Events, sim.Pets));
    return 0;
}

static int RunBatch(string[] args, JsonSerializerOptions jsonOptions)
{
    var configPath = RequireOption(args, "--config");
    var count = int.Parse(GetOption(args, "--count") ?? "1");
    var tickLimit = int.TryParse(GetOption(args, "--ticks"), out var t) ? t : 300;

    var template = JsonSerializer.Deserialize<BattleConfig>(File.ReadAllText(configPath), jsonOptions)
                   ?? throw new InvalidOperationException($"Could not parse config '{configPath}'.");

    var summary = BatchRunner.Run(template, count, tickLimit);

    Console.WriteLine($"Battles:      {summary.Count}");
    Console.WriteLine($"Team A wins:  {summary.TeamAWins} ({100.0 * summary.TeamAWins / summary.Count:F1}%)");
    Console.WriteLine($"Team B wins:  {summary.TeamBWins} ({100.0 * summary.TeamBWins / summary.Count:F1}%)");
    Console.WriteLine($"Draws:        {summary.Draws}");
    Console.WriteLine($"Avg ticks:    {summary.AverageTicks:F1}");
    Console.WriteLine("KO distribution:");
    foreach (var (name, kos) in summary.KoCounts.OrderByDescending(kv => kv.Value))
    {
        Console.WriteLine($"  {name}: {kos}");
    }

    return 0;
}

static string? GetOption(string[] args, string name)
{
    var index = Array.IndexOf(args, name);
    return index >= 0 && index + 1 < args.Length ? args[index + 1] : null;
}

static string RequireOption(string[] args, string name)
{
    return GetOption(args, name)
           ?? throw new ArgumentException($"Missing required option {name}.");
}

static void PrintUsage()
{
    Console.Error.WriteLine("""
        usage:
          run   --config <json> --seed <n> [--ticks <n>]
          batch --config <json> --count <n> [--ticks <n>]
        """);
}
