class_name BattleCli
extends RefCounted
## Headless battle CLI core, ported from BattlePets.Cli/Program.cs (spec FR4).
## Thin arg-parser/printer lives in main(); load_config, run_battle and
## run_batch hold the testable logic: JSON config -> BattleConfig, one
## readable report per seed, batch balance stats across a seed range.

const USAGE := """usage:
  run   --config <json> --seed <n> [--ticks <n>]
  batch --config <json> --count <n> [--ticks <n>]"""


## Parse a C#-style battle config JSON into a BattleConfig. Enum strings are
## case-insensitive; omitted Archetype/Temperament fall back to the C# record
## defaults (Melee/Bold).
static func load_config(config_path: String) -> BattleConfig:
	var file := FileAccess.open(config_path, FileAccess.READ)
	if file == null:
		push_error("Could not read config '%s'." % config_path)
		return null
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("Could not parse config '%s'." % config_path)
		return null
	return _config_from_data(parsed)


## One battle rendered via BattleReport. The --seed option overrides the
## template's seed (C# `template with { Seed = seed }`).
static func run_battle(config_path: String, seed: int, tick_limit: int) -> String:
	var template := load_config(config_path)
	if template == null:
		return ""
	var config := BattleConfig.new(seed, template.bounds, template.team_a, template.team_b)
	var sim := Simulator.new(config)
	var result := sim.run_to_completion(tick_limit)
	return BattleReport.render(result, sim.events)


## Batch balance stats over sequential seeds (template seed + i).
static func run_batch(config_path: String, count: int, tick_limit: int) -> String:
	var template := load_config(config_path)
	if template == null:
		return ""
	var summary := BatchRunner.run(template, count, tick_limit)
	var lines: Array[String] = []
	lines.append("Battles:      %d" % summary.count)
	lines.append(
		(
			"Team A wins:  %d (%.1f%%)"
			% [summary.team_a_wins, 100.0 * summary.team_a_wins / summary.count]
		)
	)
	lines.append(
		(
			"Team B wins:  %d (%.1f%%)"
			% [summary.team_b_wins, 100.0 * summary.team_b_wins / summary.count]
		)
	)
	lines.append("Draws:        %d" % summary.draws)
	lines.append("Avg ticks:    %.1f" % summary.average_ticks)
	lines.append("KO distribution:")
	var kos := summary.ko_counts.keys()
	kos.sort_custom(func(a, b): return summary.ko_counts[a] > summary.ko_counts[b])
	for name in kos:
		lines.append("  %s: %d" % [name, summary.ko_counts[name]])
	return "\n".join(lines)


## Entry point: `godot --headless --script res://scripts/cli/battle_cli.gd -- <args>`.
## Returns the process exit code (0 ok, 1 usage/error).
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


static func _main_run(args: Array) -> int:
	var config_path: String = _get_option(args, "--config")
	if config_path == null:
		printerr("error: Missing required option --config.")
		return 1
	var seed_text: String = _get_option(args, "--seed")
	if seed_text == null:
		printerr("error: Missing required option --seed.")
		return 1
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	var report := run_battle(config_path, int(seed_text), tick_limit)
	if report == "":
		return 1
	print(report)
	return 0


static func _main_batch(args: Array) -> int:
	var config_path: String = _get_option(args, "--config")
	if config_path == null:
		printerr("error: Missing required option --config.")
		return 1
	var count := _parse_int(_get_option(args, "--count"), 1)
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	var summary := run_batch(config_path, count, tick_limit)
	if summary == "":
		return 1
	print(summary)
	return 0


static func _get_option(args: Array, option: String):
	var index := args.find(option)
	if index >= 0 and index + 1 < args.size():
		return args[index + 1]
	return null


static func _parse_int(value, fallback: int) -> int:
	if value == null:
		return fallback
	var parsed := int(str(value))
	return parsed


static func _config_from_data(data: Dictionary) -> BattleConfig:
	var bounds := ArenaBounds.new(float(data.Bounds.Width), float(data.Bounds.Height))
	return BattleConfig.new(
		int(data.Seed), bounds, _team_from_data(data.TeamA), _team_from_data(data.TeamB)
	)


static func _team_from_data(entries: Array) -> Array[PetConfig]:
	var team: Array[PetConfig] = []
	for entry: Dictionary in entries:
		team.append(_pet_from_data(entry))
	return team


static func _pet_from_data(entry: Dictionary) -> PetConfig:
	var s: Dictionary = entry.Stats
	var stats := PetStats.new(
		float(s.MaxHp),
		float(s.AttackDamage),
		int(s.AttackCooldownTicks),
		float(s.MoveSpeed),
		float(s.Range),
		float(s.Armor),
		float(s.DodgeChance)
	)
	return PetConfig.new(
		str(entry.Name),
		stats,
		_enum_value(BattleEnums.Archetype, entry.get("Archetype", "Melee")),
		_enum_value(BattleEnums.Stance, entry.get("Stance", "Neutral")),
		_enum_value(BattleEnums.Temperament, entry.get("Temperament", "Bold"))
	)


static func _enum_value(enum_type, text) -> int:
	return enum_type[str(text).to_upper()]
