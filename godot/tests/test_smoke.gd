extends GdToolsTest
## Ported from SmokeTests.cs: the headless test harness executes. Runs the same
## deterministic sim the playable slice runs, so a broken harness or sim shows up
## here instead of as an empty test list.


func test_headless_harness_runs_a_deterministic_battle():
	var stats := PetStats.new(50.0, 10.0, 5, 1.0, 0.5, 0.0, 0.0)
	var team_a: Array[PetConfig] = [PetConfig.new("Smoke", stats)]
	var team_b: Array[PetConfig] = [PetConfig.new("Echo", stats)]
	var config := BattleConfig.new(1, ArenaBounds.new(20.0, 10.0), team_a, team_b)
	var result := Simulator.new(config).run_to_completion(300)
	assert_true(result.ticks_elapsed > 0)
	assert_false(BattleReport.render(result, []).is_empty())
