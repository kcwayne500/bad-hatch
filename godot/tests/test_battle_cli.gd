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
