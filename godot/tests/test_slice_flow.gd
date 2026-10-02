extends GdToolsTest
## Ported from BattlePets.Sim.Tests/SliceFlowTests.cs (spec FR2/FR5): the
## 3-battle ladder. Wins advance the ladder; defeats retry the same battle;
## raising stats between battles is visible via RaiseState effective stats.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_flow() -> SliceFlow:
	return SliceFlow.new(_base_stats())


func test_fresh_flow_starts_at_hamster_with_default_name() -> void:
	var flow := _new_flow()
	assert_eq(flow.battle_index, 0)
	assert_eq(flow.raise.name, "Rusty")
	assert_eq(flow.opponent_name, "Nibbles")
	assert_false(flow.slice_complete)


func test_next_battle_team_a_uses_effective_stats_team_b_is_opponent() -> void:
	var flow := _new_flow()
	flow.raise.train()
	var config: BattleConfig = flow.next_battle()
	assert_eq(
		config.team_a[0].stats.attack_damage,
		_base_stats().attack_damage + RaiseState.POWER_PER_TRAIN
	)
	assert_eq(config.team_b[0].name, "Nibbles")


func test_win_advances_ladder() -> void:
	var flow := _new_flow()
	assert_true(flow.report_result(BattleEnums.Team.A))
	assert_eq(flow.battle_index, 1)
	assert_eq(flow.opponent_name, "Frost")


func test_defeat_retries_same_battle() -> void:
	var flow := _new_flow()
	assert_false(flow.report_result(BattleEnums.Team.B))
	assert_eq(flow.battle_index, 0)
	assert_eq(flow.opponent_name, "Nibbles")


func test_three_wins_completes_slice() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	flow.report_result(BattleEnums.Team.A)
	assert_eq(flow.opponent_name, "Champion")
	assert_false(flow.slice_complete)
	flow.report_result(BattleEnums.Team.A)
	assert_true(flow.slice_complete)
