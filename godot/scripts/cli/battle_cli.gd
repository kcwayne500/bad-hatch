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
		printerr("error: Could not read config '%s'." % config_path)
		return null
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		printerr("error: Could not parse config '%s' as a JSON object." % config_path)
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


## Entry point: `godot --headless --path godot --script
## res://scripts/cli/battle_cli_main.gd -- <args>`. Returns the process exit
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


static func _main_run(args: Array) -> int:
	var config_path := _get_option(args, "--config")
	if config_path == "":
		printerr("error: Missing required option --config.")
		return 1
	var seed_text := _get_option(args, "--seed")
	if seed_text == "":
		printerr("error: Missing required option --seed.")
		return 1
	if not seed_text.is_valid_int():
		printerr("error: --seed must be an integer, got '%s'." % seed_text)
		return 1
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	if tick_limit < 1:
		return 1
	var report := run_battle(config_path, seed_text.to_int(), tick_limit)
	if report == "":
		return 1
	print(report)
	return 0


static func _main_batch(args: Array) -> int:
	var config_path := _get_option(args, "--config")
	if config_path == "":
		printerr("error: Missing required option --config.")
		return 1
	var count := _parse_int(_get_option(args, "--count"), 1)
	if count < 1:
		return 1
	var tick_limit := _parse_int(_get_option(args, "--ticks"), 300)
	if tick_limit < 1:
		return 1
	var summary := run_batch(config_path, count, tick_limit)
	if summary == "":
		return 1
	print(summary)
	return 0


## Value following `option`, or "" when the option is absent or has no value.
static func _get_option(args: Array, option: String) -> String:
	var index := args.find(option)
	if index >= 0 and index + 1 < args.size():
		return str(args[index + 1])
	return ""


## Parsed integer, or -1 when a value was given but is unusable. The caller
## reports and exits 1: coercing "abc" to 0 would silently run the wrong battle,
## and a zero count would divide by zero in the win-percentage line.
static func _parse_int(value: String, fallback: int) -> int:
	if value == "":
		return fallback
	if not value.is_valid_int():
		printerr("error: Expected an integer, got '%s'." % value)
		return -1
	return value.to_int()


## Validated C#-style battle config JSON. Every shape problem is reported once,
## here at the boundary, so a hand-edited config produces one clear line instead
## of a GDScript stack trace from deep inside the parser.
static func _config_from_data(data: Dictionary) -> BattleConfig:
	for key in ["Bounds", "TeamA", "TeamB"]:
		if not data.has(key):
			printerr("error: Config is missing '%s'." % key)
			return null
	if not data["Bounds"] is Dictionary:
		printerr("error: Config 'Bounds' must be an object with Width and Height.")
		return null
	if not data["TeamA"] is Array or not data["TeamB"] is Array:
		printerr("error: Config 'TeamA' and 'TeamB' must be arrays.")
		return null
	var team_a = _team_from_data(data["TeamA"])
	if team_a == null:
		return null
	var team_b = _team_from_data(data["TeamB"])
	if team_b == null:
		return null
	var bounds := ArenaBounds.new(float(data.Bounds.Width), float(data.Bounds.Height))
	return BattleConfig.new(int(data.Seed), bounds, team_a, team_b)


static func _team_from_data(entries: Array):
	var team: Array[PetConfig] = []
	for entry in entries:
		if not entry is Dictionary:
			printerr("error: Every team entry must be an object.")
			return null
		var pet = _pet_from_data(entry)
		if pet == null:
			return null
		team.append(pet)
	return team


static func _pet_from_data(entry: Dictionary):
	var s = entry.get("Stats", null)
	if not s is Dictionary:
		printerr("error: Pet '%s' is missing a Stats object." % entry.get("Name", "?"))
		return null
	for key in [
		"MaxHp",
		"AttackDamage",
		"AttackCooldownTicks",
		"MoveSpeed",
		"Range",
		"Armor",
		"DodgeChance",
	]:
		if not s.has(key):
			printerr("error: Stats for '%s' is missing '%s'." % [entry.get("Name", "?"), key])
			return null
	var archetype := _enum_value(BattleEnums.Archetype, entry.get("Archetype", "Melee"))
	var stance := _enum_value(BattleEnums.Stance, entry.get("Stance", "Neutral"))
	var temperament := _enum_value(BattleEnums.Temperament, entry.get("Temperament", "Bold"))
	if archetype < 0 or stance < 0 or temperament < 0:
		return null
	var stats := PetStats.new(
		float(s.MaxHp),
		float(s.AttackDamage),
		int(s.AttackCooldownTicks),
		float(s.MoveSpeed),
		float(s.Range),
		float(s.Armor),
		float(s.DodgeChance)
	)
	return PetConfig.new(str(entry.Name), stats, archetype, stance, temperament)


## Enum value for a case-insensitive name, or -1 for an unknown one — callers
## must treat -1 as "config rejected" rather than forwarding it.
static func _enum_value(enum_type, text) -> int:
	var key := str(text).to_upper()
	if not enum_type.has(key):
		var expected := ", ".join(PackedStringArray(enum_type.keys()))
		printerr("error: Unknown value '%s'; expected one of: %s." % [text, expected])
		return -1
	return enum_type[key]
