extends GdToolsTest
## Tests for SeasonFlow (tournament-season spec FR1): the 7-round season loop.
## Wins advance the bracket; defeats retry the same round and spend a stock;
## the run ends on the third loss or a championship loss; winning round 7
## crowns the champion. Same seed + same actions -> identical season.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_flow(season_seed: int = 20261006) -> SeasonFlow:
	return SeasonFlow.new(RaiseState.new(_base_stats()), season_seed)


func test_fresh_flow_starts_at_round1_with_two_stocks() -> void:
	var flow := _new_flow()
	assert_eq(flow.round_index, 1)
	assert_eq(flow.stocks, 2)
	assert_false(flow.season_over)
	assert_false(flow.champion)
	assert_false(flow.is_team_round())


func test_rounds_5_through_7_are_team_rounds() -> void:
	var flow := _new_flow()
	assert_false(flow.is_team_round())
	# Advance to round 5 with four wins.
	for _i in range(4):
		assert_true(flow.report_result(BattleEnums.Team.A))
	assert_eq(flow.round_index, 5)
	assert_true(flow.is_team_round())
	assert_true(flow.report_result(BattleEnums.Team.A))
	assert_eq(flow.round_index, 6)
	assert_true(flow.is_team_round())


func test_next_battle_team_a_is_player_team_b_is_opponents() -> void:
	var flow := _new_flow()
	var config: BattleConfig = flow.next_battle()
	assert_eq(config.team_a.size(), 1)
	assert_eq(config.team_b.size(), 1)
	assert_eq(config.team_a[0].name, "Rusty")


func test_next_battle_team_sizes_scale_in_team_rounds() -> void:
	var flow := _new_flow()
	for _i in range(4):
		flow.report_result(BattleEnums.Team.A)
	var config: BattleConfig = flow.next_battle()
	assert_eq(config.team_a.size(), 2)
	assert_eq(config.team_b.size(), 2)


func test_win_advances_round_and_defeat_retries_with_stock_cost() -> void:
	var flow := _new_flow()
	assert_true(flow.report_result(BattleEnums.Team.A))
	assert_eq(flow.round_index, 2)
	assert_eq(flow.stocks, 2)
	assert_true(flow.report_result(BattleEnums.Team.B))
	assert_eq(flow.round_index, 2)
	assert_eq(flow.stocks, 1)
	assert_false(flow.season_over)


func test_defeat_retry_gets_a_new_battle_seed() -> void:
	var flow := _new_flow()
	var first: BattleConfig = flow.next_battle()
	flow.report_result(BattleEnums.Team.B)
	var retry: BattleConfig = flow.next_battle()
	assert_ne(retry.seed, first.seed)
	# Same round, so the matchup stays the same round slot.
	assert_eq(flow.round_index, 1)


func test_season_seed_controls_battle_seeds_deterministically() -> void:
	var flow_a := _new_flow(777)
	var flow_b := _new_flow(777)
	assert_eq(flow_a.next_battle().seed, flow_b.next_battle().seed)
	var flow_c := _new_flow(778)
	assert_ne(flow_a.next_battle().seed, flow_c.next_battle().seed)


func test_third_defeat_ends_the_run_in_defeat() -> void:
	var flow := _new_flow()
	assert_true(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.report_result(BattleEnums.Team.B))
	assert_eq(flow.stocks, 0)
	assert_false(flow.season_over)
	assert_false(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.season_over)
	assert_false(flow.champion)


func test_championship_loss_ends_the_run_without_the_crown() -> void:
	var flow := _new_flow()
	for _i in range(6):
		assert_true(flow.report_result(BattleEnums.Team.A))
	assert_eq(flow.round_index, 7)
	assert_eq(flow.stocks, 2)
	assert_false(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.season_over)
	assert_false(flow.champion)


func test_winning_round_seven_crowns_the_champion() -> void:
	var flow := _new_flow()
	for _i in range(6):
		assert_true(flow.report_result(BattleEnums.Team.A))
	assert_true(flow.report_result(BattleEnums.Team.A))
	assert_true(flow.season_over)
	assert_true(flow.champion)


func test_next_battle_is_invalid_after_the_season_ends() -> void:
	var flow := _new_flow()
	assert_true(flow.report_result(BattleEnums.Team.A))
	assert_true(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.report_result(BattleEnums.Team.B))
	assert_false(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.season_over)
	assert_null(flow.next_battle())


func test_mid_season_defeat_does_not_end_run_but_exhausted_stocks_do() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	flow.report_result(BattleEnums.Team.B)
	flow.report_result(BattleEnums.Team.B)
	assert_eq(flow.stocks, 0)
	assert_false(flow.season_over)
	# The next defeat with zero stocks ends the run.
	assert_false(flow.report_result(BattleEnums.Team.B))
	assert_true(flow.season_over)


func test_opponents_stay_anchored_to_base_stats_when_the_pet_trains() -> void:
	# Raising must be a real edge (spec FR2, user amendment 2026-10-06): the
	# stat budget anchors to the pet's BASE juvenile stats, so training cannot
	# scale the enemies up with the player.
	var flow := _new_flow()
	var untrained_opponent: PetConfig = flow.next_battle().team_b[0]
	flow.raise.train()
	var trained_opponent: PetConfig = flow.next_battle().team_b[0]
	assert_eq(
		trained_opponent.stats.attack_damage,
		untrained_opponent.stats.attack_damage,
		"opponent damage must not scale with the player's training"
	)
	assert_eq(
		trained_opponent.stats.max_hp,
		untrained_opponent.stats.max_hp,
		"opponent hp must not scale with the player's training"
	)


func test_raising_creates_a_real_edge_over_the_late_bracket() -> void:
	# The mirror of the anchoring test: a raised pet must sit comfortably
	# ABOVE the round-7 budget copies of its own base stats (spec FR2).
	var flow := _new_flow()
	flow.round_index = 7
	for _i in 4:
		flow.raise.train()
	var player: PetStats = flow.raise.effective_stats()
	var budget_opponent: PetConfig = flow.next_battle().team_b[0]
	assert_gt(
		player.attack_damage,
		budget_opponent.stats.attack_damage * 2.0,
		"trained damage must more than double the round-7 budget copy"
	)


func test_back_to_back_wins_seed_different_reward_drafts() -> void:
	# The draft must key on the round that was WON, not the round at claim
	# time: a round-6 win pends a draft, and winning the championship without
	# claiming must not reuse the round-7 seed for the round-6 prize
	# (review Medium).
	var flow := _new_flow()
	flow.round_index = 6
	flow.report_result(BattleEnums.Team.A)
	var first: Array = flow.reward_options()
	flow.report_result(BattleEnums.Team.A)
	var second: Array = flow.reward_options()
	assert_ne(first, second, "two different won rounds must not share one reward seed")
