extends GdToolsTest
## Season CLI tests (FR8): headless full-season runs with per-round reports,
## byte-identical reruns, batch difficulty aggregation, and error exits.

const BASE_SEED := 42


func _config() -> SeasonConfig:
	return SeasonConfig.from_dict({})


func test_usage_and_unknown_command_exit_nonzero() -> void:
	assert_eq(SeasonCli.main([]), 1)
	assert_eq(SeasonCli.main(["frobnicate"]), 1)


func test_run_requires_a_seed() -> void:
	assert_eq(SeasonCli.main(["run"]), 1)


func test_run_rejects_a_non_integer_seed() -> void:
	assert_eq(SeasonCli.main(["run", "--seed", "abc"]), 1)


func test_run_rejects_an_unknown_config_path() -> void:
	assert_eq(SeasonCli.main(["run", "--seed", "42", "--config", "res://no/such/file.json"]), 1)


func test_run_season_simulates_to_a_terminal_outcome() -> void:
	var result := SeasonCli.run_season(BASE_SEED, _config(), 300)
	assert_true(result.champion or result.rounds.size() >= 1, "season produces rounds")
	assert_true(result.champion or result.defeated, "season ends in champion or defeat")
	assert_gt(result.rounds_won, 0, "the probe pet wins at least one round")


func test_run_report_is_deterministic_across_reruns() -> void:
	var first := SeasonCli.render_run_report(SeasonCli.run_season(BASE_SEED, _config(), 300))
	var second := SeasonCli.render_run_report(SeasonCli.run_season(BASE_SEED, _config(), 300))
	assert_eq(first, second, "same seed reruns byte-identically")
	var other := SeasonCli.render_run_report(SeasonCli.run_season(BASE_SEED + 1, _config(), 300))
	assert_ne(first, other, "different seeds diverge")


func test_run_report_lists_every_round_and_the_result() -> void:
	var report := SeasonCli.render_run_report(SeasonCli.run_season(BASE_SEED, _config(), 300))
	assert_has(report, "Season seed: 42")
	assert_has(report, "Round 1:")
	assert_has(report, "Result:")


func test_batch_aggregates_difficulty_statistics() -> void:
	var report := SeasonCli.render_batch_report(SeasonCli.run_batch(20, BASE_SEED, _config(), 300))
	assert_has(report, "Seasons:      20")
	assert_has(report, "Round 1:")
	assert_has(report, "Champions:")


func test_batch_is_deterministic() -> void:
	var first := SeasonCli.render_batch_report(SeasonCli.run_batch(10, BASE_SEED, _config(), 300))
	var second := SeasonCli.render_batch_report(SeasonCli.run_batch(10, BASE_SEED, _config(), 300))
	assert_eq(first, second)


func test_early_rounds_are_easier_than_late_rounds() -> void:
	var stats := SeasonCli.run_batch(20, BASE_SEED, _config(), 300)
	assert_gte(stats.round_win_rates[0], stats.round_win_rates[stats.round_win_rates.size() - 1])


func test_write_report_writes_the_file_deterministically() -> void:
	var path := "res://.gd-tools/artifacts/season-difficulty-test.md"
	var content := SeasonCli.render_batch_report(SeasonCli.run_batch(10, BASE_SEED, _config(), 300))
	assert_true(SeasonCli.write_report(content, path), "report file written")
	var first := FileAccess.open(path, FileAccess.READ).get_as_text()
	assert_true(SeasonCli.write_report(content, path), "report file rewritten")
	var second := FileAccess.open(path, FileAccess.READ).get_as_text()
	assert_eq(first, second, "report content is deterministic")
