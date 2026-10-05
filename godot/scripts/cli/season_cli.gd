class_name SeasonCli
extends RefCounted
## Headless season CLI core (FR8): simulates complete AI-vs-AI seasons with a
## canonical probe pet, one compact report line per round, and batch
## difficulty aggregation over a seed range. Thin arg parsing lives in
## main(); run_season, run_batch and the render/write helpers hold the
## testable logic, mirroring BattleCli.

const PROBE_STATS := "PetStats.new(100, 10, 15, 1.0, 0.5, 0, 0)"

const USAGE := """usage:
  run   --seed <n> [--config <json>] [--ticks <n>]
  batch --count <n> --seed-base <n> [--config <json>] [--ticks <n>] [--report <path>]"""


## Simulates one full season with the canonical probe pet ("Rusty"). The only
## automatic decisions: retry defeats while stocks last, and claim reward
## option 0 after every win. Returns a plain Dictionary so reports and batch
## aggregation stay testable without Godot types.
static func run_season(season_seed: int, config: SeasonConfig, tick_limit: int) -> Dictionary:
	var raise := RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0), "Rusty")
	var flow := SeasonFlow.new(raise, season_seed, config)
	var rounds: Array = []
	var stocks_used := 0
	while not flow.season_over:
		var round_index := flow.round_index
		var battle := flow.next_battle()
		var sim := Simulator.new(battle)
		var result := sim.run_to_completion(tick_limit)
		var won: bool = result.winner == BattleEnums.Team.A
		var opponents: Array[String] = []
		for pet in battle.team_b:
			opponents.append(pet.name)
		var stocks_before := flow.stocks
		# A tick-cap draw counts as a loss for the probe run: the pet did not
		# win the round, so the season spends a stock (or ends) exactly as on
		# an outright defeat.
		var winner: int = result.winner if result.winner != null else BattleEnums.Team.B
		flow.report_result(winner)
		if not won and flow.stocks < stocks_before:
			stocks_used += 1
		(
			rounds
			. append(
				{
					"round": round_index,
					"won": won,
					"ticks": result.ticks_elapsed,
					"stocks": flow.stocks,
					"opponents": "+".join(opponents),
				}
			)
		)
		if won and flow.can_claim_reward():
			flow.claim_reward(0)
	var rounds_won := 0
	for round_entry in rounds:
		if round_entry.won:
			rounds_won += 1
	return {
		"seed": season_seed,
		"champion": flow.champion,
		"defeated": flow.season_over and not flow.champion,
		"rounds": rounds,
		"rounds_won": rounds_won,
		"stocks_used": stocks_used,
	}


## Compact human-readable season transcript, deterministic per seed.
static func render_run_report(result: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("Season seed: %d" % result.seed)
	for round_entry in result.rounds:
		(
			lines
			. append(
				(
					"Round %d: %s vs %s (ticks %d, stocks %d)"
					% [
						round_entry.round,
						"WIN" if round_entry.won else "LOSS",
						round_entry.opponents,
						round_entry.ticks,
						round_entry.stocks,
					]
				)
			)
		)
	if result.champion:
		lines.append(
			(
				"Result: CHAMPION (%d rounds won, %d stocks lost)"
				% [result.rounds_won, result.stocks_used]
			)
		)
	else:
		lines.append(
			(
				"Result: DEFEAT in round %d (%d rounds won, %d stocks lost)"
				% [result.rounds.back().round, result.rounds_won, result.stocks_used]
			)
		)
	return "\n".join(lines)


## Aggregates seasons over sequential seeds (seed_base + i): champion rate,
## per-round player win rates (wins / arrivals), average battle ticks, and
## the stocks-used distribution.
static func run_batch(
	count: int, seed_base: int, config: SeasonConfig, tick_limit: int
) -> Dictionary:
	var champions := 0
	var total_ticks := 0
	var total_battles := 0
	var round_wins: Array[int] = []
	var round_arrivals: Array[int] = []
	var stocks_buckets := {0: 0, 1: 0, 2: 0}
	for i in range(count):
		var result := run_season(seed_base + i, config, tick_limit)
		if result.champion:
			champions += 1
		for round_entry in result.rounds:
			total_battles += 1
			total_ticks += round_entry.ticks
			var round_index: int = round_entry.round
			while round_arrivals.size() < round_index:
				round_wins.append(0)
				round_arrivals.append(0)
			round_arrivals[round_index - 1] += 1
			if round_entry.won:
				round_wins[round_index - 1] += 1
		var used: int = result.stocks_used
		if used > 2:
			used = 2
		stocks_buckets[used] += 1
	var rates: Array[float] = []
	for r in range(round_wins.size()):
		rates.append(float(round_wins[r]) / float(round_arrivals[r]))
	return {
		"count": count,
		"champions": champions,
		"round_win_rates": rates,
		"round_arrivals": round_arrivals,
		"average_ticks": float(total_ticks) / float(maxi(total_battles, 1)),
		"stocks_buckets": stocks_buckets,
	}


## Deterministic batch report for the difficulty verification (AC11).
static func render_batch_report(stats: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("Seasons:      %d" % stats.count)
	lines.append(
		"Champions:    %d (%.1f%%)" % [stats.champions, 100.0 * stats.champions / stats.count]
	)
	lines.append("Round attempt win rates:")
	for r in range(stats.round_win_rates.size()):
		lines.append(
			(
				"  Round %d: %.1f%% (%d attempts)"
				% [r + 1, 100.0 * stats.round_win_rates[r], stats.round_arrivals[r]]
			)
		)
	lines.append("Avg battle ticks: %.1f" % stats.average_ticks)
	lines.append(
		(
			"Stocks used (per season): 0:%d 1:%d 2:%d"
			% [stats.stocks_buckets[0], stats.stocks_buckets[1], stats.stocks_buckets[2]]
		)
	)
	return "\n".join(lines)


## Writes a report file (AC11 archive); returns false when the path is not
## writable so the CLI can exit nonzero instead of failing silently.
static func write_report(content: String, path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("error: Could not write report '%s'." % path)
		return false
	file.store_string(content)
	return true


## Entry point: `godot --headless --path godot --script
## res://scripts/cli/season_cli_main.gd -- <args>`. Returns the process exit
## code (0 ok, 1 usage/config/number error).
static func main(args: Array) -> int:
	if args.is_empty():
		printerr(USAGE)
		return 1
	match args[0]:
		"run":
			return _main_run(args)
		"batch":
			return _main_batch(args)
		_:
			printerr(USAGE)
			return 1


static func _load_config_option(args: Array) -> SeasonConfig:
	var path := _get_option(args, "--config")
	if path == "":
		return SeasonConfig.from_dict({})
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		printerr("error: Could not read config '%s'." % path)
		return null
	var config := SeasonConfig.from_json_string(file.get_as_text())
	if config == null:
		printerr("error: Could not parse config '%s' as a season config." % path)
		return null
	return config


static func _main_run(args: Array) -> int:
	var seed_text := _get_option(args, "--seed")
	if seed_text == "":
		printerr("error: Missing required option --seed.")
		return 1
	if not seed_text.is_valid_int():
		printerr("error: --seed must be an integer, got '%s'." % seed_text)
		return 1
	var config := _load_config_option(args)
	if config == null:
		return 1
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	if tick_limit < 1:
		return 1
	print(render_run_report(run_season(seed_text.to_int(), config, tick_limit)))
	return 0


static func _main_batch(args: Array) -> int:
	var count_text := _get_option(args, "--count")
	if count_text == "":
		printerr("error: Missing required option --count.")
		return 1
	var count := _parse_int(count_text, 0)
	if count < 1:
		return 1
	var seed_base_text := _get_option(args, "--seed-base")
	if seed_base_text == "":
		printerr("error: Missing required option --seed-base.")
		return 1
	var seed_base := _parse_int(seed_base_text, 0)
	if seed_base < 0:
		return 1
	var config := _load_config_option(args)
	if config == null:
		return 1
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	if tick_limit < 1:
		return 1
	var report := render_batch_report(run_batch(count, seed_base, config, tick_limit))
	print(report)
	var report_path := _get_option(args, "--report")
	if report_path != "" and not write_report(report, report_path):
		return 1
	return 0


## Value following `option`, or "" when the option is absent or has no value.
static func _get_option(args: Array, option: String) -> String:
	var index := args.find(option)
	if index >= 0 and index + 1 < args.size():
		return str(args[index + 1])
	return ""


## Parsed integer, or -1 when a value was given but is unusable. The caller
## reports and exits 1, mirroring BattleCli.
static func _parse_int(value: String, fallback: int) -> int:
	if value == "":
		return fallback
	if not value.is_valid_int():
		printerr("error: Expected an integer, got '%s'." % value)
		return -1
	return value.to_int()
