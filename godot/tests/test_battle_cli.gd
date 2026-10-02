extends GdToolsTest
## Tests for the headless battle CLI core (spec FR4), ported from
## BattlePets.Cli/Program.cs: JSON config loading, single-battle reports, and
## batch balance stats. main() stays thin I/O over these functions.

const SAMPLE := "res://samples/melee-vs-ranged.json"


func test_load_config_parses_sample_json():
	var config := BattleCli.load_config(SAMPLE)
	assert_eq(config.seed, 42)
	assert_eq(config.bounds.width, 20.0)
	assert_eq(config.bounds.height, 10.0)
	assert_eq(config.team_a.size(), 1)
	assert_eq(config.team_b.size(), 1)
	var alpha: PetConfig = config.team_a[0]
	assert_eq(alpha.name, "Alpha")
	assert_eq(alpha.stats.max_hp, 120.0)
	assert_eq(alpha.stats.attack_damage, 12.0)
	assert_eq(alpha.stats.attack_cooldown_ticks, 15)
	assert_eq(alpha.stats.armor, 1.0)
	assert_eq(alpha.archetype, BattleEnums.Archetype.MELEE)
	assert_eq(alpha.temperament, BattleEnums.Temperament.BOLD)
	var ranger: PetConfig = config.team_b[0]
	assert_eq(ranger.name, "Ranger")
	assert_eq(ranger.archetype, BattleEnums.Archetype.RANGED)
	assert_eq(ranger.temperament, BattleEnums.Temperament.CALM)


func test_run_battle_uses_seed_override_and_renders_report():
	var report := BattleCli.run_battle(SAMPLE, 123, 300)
	assert_true(report.contains("Winner:"))
	assert_true(report.contains("Ticks:"))
	var again := BattleCli.run_battle(SAMPLE, 123, 300)
	assert_eq(report, again)


func test_run_batch_prints_balance_stats():
	var summary := BattleCli.run_batch(SAMPLE, 3, 300)
	assert_true(summary.contains("Battles:      3"))
	assert_true(summary.contains("Team A wins:"))
	assert_true(summary.contains("Team B wins:"))
	assert_true(summary.contains("Draws:"))
	assert_true(summary.contains("Avg ticks:"))
	assert_true(summary.contains("KO distribution:"))
	assert_true(summary.contains("  Ranger:"))
	assert_false(summary.contains("  Alpha:"))


func test_run_batch_is_deterministic_across_invocations():
	var first := BattleCli.run_batch(SAMPLE, 5, 300)
	var second := BattleCli.run_batch(SAMPLE, 5, 300)
	assert_eq(first, second)


func test_main_rejects_missing_and_unknown_commands():
	assert_eq(BattleCli.main([]), 1)
	assert_eq(BattleCli.main(["frobnicate"]), 1)


func test_main_reports_missing_options_instead_of_crashing():
	assert_eq(BattleCli.main(["run", "--seed", "7"]), 1)
	assert_eq(BattleCli.main(["run", "--config", SAMPLE]), 1)
	assert_eq(BattleCli.main(["batch", "--count", "2"]), 1)


func test_main_rejects_unusable_numbers():
	# Silent coercion would run a deterministic seed-0 battle, or divide by
	# zero in the win-percentage line, and still exit 0.
	assert_eq(BattleCli.main(["run", "--config", SAMPLE, "--seed", "abc"]), 1)
	assert_eq(BattleCli.main(["batch", "--config", SAMPLE, "--count", "0"]), 1)
	assert_eq(BattleCli.main(["batch", "--config", SAMPLE, "--count", "many"]), 1)


func test_main_reports_a_missing_or_malformed_config():
	assert_eq(BattleCli.main(["batch", "--config", "res://samples/nope.json"]), 1)
	assert_null(BattleCli.load_config("user://malformed_config.json"))
	var file := FileAccess.open("user://malformed_config.json", FileAccess.WRITE)
	file.store_string('{"Seed": 1, "Bounds": {"Width": 20, "Height": 10}}')
	file.close()
	assert_null(BattleCli.load_config("user://malformed_config.json"))


func test_main_runs_a_batch_and_exits_zero():
	assert_eq(BattleCli.main(["batch", "--config", SAMPLE, "--count", "2"]), 0)
