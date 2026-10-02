extends GdToolsTest
## SliceFlow food rewards and diet persistence across the ladder
## (spec FR2): a win grants a food restock the player chooses, and diet points
## survive between rounds so the evolution branch reflects the whole run.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_flow() -> SliceFlow:
	return SliceFlow.new(_base_stats(), "Rusty")


func test_no_reward_before_any_win() -> void:
	var flow := _new_flow()
	assert_false(flow.can_claim_reward())


func test_win_awards_a_reward_choice() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	assert_true(flow.can_claim_reward())


func test_defeat_awards_no_reward() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.B)
	assert_false(flow.can_claim_reward())


func test_claiming_reward_restock_chosen_food() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	var before: int = flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT)
	flow.claim_reward(DietPoints.FoodType.MEAT)
	assert_eq(
		flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT),
		before + SliceFlow.REWARD_FOOD_AMOUNT
	)


func test_claiming_reward_clears_the_pending_choice() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.FISH)
	assert_false(flow.can_claim_reward())


func test_claiming_reward_without_a_win_does_nothing() -> void:
	var flow := _new_flow()
	var before: int = flow.raise.food_inventory.get_stock(DietPoints.FoodType.GRAIN)
	flow.claim_reward(DietPoints.FoodType.GRAIN)
	assert_eq(flow.raise.food_inventory.get_stock(DietPoints.FoodType.GRAIN), before)


func test_reward_can_be_claimed_only_once_per_win() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.MEAT)
	var after_first: int = flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT)
	# A second claim without another win must not grant more food
	flow.claim_reward(DietPoints.FoodType.MEAT)
	assert_eq(flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), after_first)


func test_each_win_awards_exactly_one_reward() -> void:
	var flow := _new_flow()
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.MEAT)
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.MEAT)
	var expected: int = 3 + SliceFlow.REWARD_FOOD_AMOUNT * 2
	assert_eq(flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), expected)


func test_diet_points_persist_across_rounds() -> void:
	var flow := _new_flow()
	flow.raise.feed(DietPoints.FoodType.GRAIN)
	flow.raise.train()
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.GRAIN)
	flow.report_result(BattleEnums.Team.A)
	# Diet points from round 1 must still be there in round 2
	assert_eq(flow.raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 10)


func test_evolved_stats_feed_the_battle_config() -> void:
	var flow := _new_flow()
	flow.raise.advance_interval()
	for i in 3:
		flow.raise.feed(DietPoints.FoodType.MEAT)
		flow.raise.train()
		flow.raise.train()
		flow.raise.advance_interval()
	assert_true(flow.raise.has_evolved())
	var config: BattleConfig = flow.next_battle()
	var player_stats: PetStats = config.team_a[0].stats
	# The ladder battle must use the evolved, branch-modified stats
	assert_eq(player_stats.attack_damage, flow.raise.effective_stats().attack_damage)
	assert_eq(
		player_stats.attack_damage, (_base_stats().attack_damage + flow.raise.bonus_power) * 1.3
	)


func test_final_win_completes_slice_and_still_awards_reward() -> void:
	var flow := _new_flow()
	for i in SliceFlow.ladder.size():
		flow.report_result(BattleEnums.Team.A)
	assert_true(flow.slice_complete)
	assert_true(flow.can_claim_reward())


func test_reward_persists_into_later_rounds_for_deeper_diets() -> void:
	var flow := _new_flow()
	# Spend the starting stock first, then top it up through rewards.
	for i in 3:
		flow.raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 0)
	flow.report_result(BattleEnums.Team.A)
	flow.claim_reward(DietPoints.FoodType.MEAT)
	assert_eq(
		flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), SliceFlow.REWARD_FOOD_AMOUNT
	)
	assert_true(flow.raise.feed(DietPoints.FoodType.MEAT))
