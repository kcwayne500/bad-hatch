extends GdToolsTest
## Tests for the reward draft (tournament-season spec FR6/AC6): after a won
## round the player picks exactly one of three deterministic food options —
## A: 2 units of one food, B: 1+1 of two foods, C: 3 units of the food the
## player is lowest on (rare twist). One-shot claim, no draft after a loss.


func _inventory() -> FoodInventory:
	return FoodInventory.new()


func _options(seed_value: int, inventory: FoodInventory) -> Array:
	return RewardDraft.generate(SeededRng.new(seed_value), SeasonConfig.from_dict({}), inventory)


func test_generate_returns_exactly_three_options() -> void:
	assert_eq(_options(5, _inventory()).size(), 3)


func test_same_seed_and_inventory_reproduce_identical_options() -> void:
	var a := _options(11, _inventory())
	var b := _options(11, _inventory())
	assert_eq(a, b)


func test_option_a_is_two_units_of_one_food() -> void:
	var option: Array = _options(13, _inventory())[0]
	assert_eq(option.size(), 1)
	assert_eq(option[0]["amount"], 2)


func test_option_b_is_one_plus_one_of_two_distinct_foods() -> void:
	var option: Array = _options(13, _inventory())[1]
	assert_eq(option.size(), 2)
	assert_eq(option[0]["amount"], 1)
	assert_eq(option[1]["amount"], 1)
	assert_ne(option[0]["food"], option[1]["food"])


func test_option_c_is_three_units_of_one_food() -> void:
	var option: Array = _options(13, _inventory())[2]
	assert_eq(option.size(), 1)
	assert_eq(option[0]["amount"], 3)


func test_option_c_rare_twist_targets_the_lowest_stock() -> void:
	var inventory := _inventory()
	# Drain MEAT so it is clearly the lowest-stocked food.
	for _i in 3:
		inventory.consume(DietPoints.FoodType.MEAT)
	var option: Array = _options(13, inventory)[2]
	assert_eq(option[0]["food"], DietPoints.FoodType.MEAT)


func test_option_c_rare_twist_breaks_ties_by_food_order() -> void:
	# Full default stock (3/3/3): ties resolve to the first food type.
	var option: Array = _options(13, _inventory())[2]
	assert_eq(option[0]["food"], DietPoints.FoodType.MEAT)


func test_apply_restocks_the_chosen_option() -> void:
	var inventory := _inventory()
	var option: Array = _options(17, inventory)[1]
	RewardDraft.apply(option, inventory)
	assert_eq(inventory.get_stock(option[0]["food"]), 4)
	assert_eq(inventory.get_stock(option[1]["food"]), 4)


func test_win_pends_a_three_option_draft() -> void:
	var flow := _flow()
	flow.report_result(BattleEnums.Team.A)
	assert_true(flow.can_claim_reward())
	assert_eq(flow.reward_options().size(), 3)


func test_reward_options_are_stable_until_claimed() -> void:
	var flow := _flow()
	flow.report_result(BattleEnums.Team.A)
	assert_eq(flow.reward_options(), flow.reward_options())


func test_claim_restocks_exactly_once() -> void:
	var flow := _flow()
	flow.report_result(BattleEnums.Team.A)
	var option: Array = flow.reward_options()[0]
	var food: int = option[0]["food"]
	var amount: int = option[0]["amount"]
	var before: int = flow.raise.food_inventory.get_stock(food)
	assert_true(flow.claim_reward(0))
	assert_eq(flow.raise.food_inventory.get_stock(food), before + amount)
	assert_false(flow.can_claim_reward())
	assert_false(flow.claim_reward(0))


func test_no_draft_after_a_loss() -> void:
	var flow := _flow()
	flow.report_result(BattleEnums.Team.B)
	assert_false(flow.can_claim_reward())


func test_claim_with_invalid_index_fails() -> void:
	var flow := _flow()
	flow.report_result(BattleEnums.Team.A)
	assert_false(flow.claim_reward(-1))
	assert_false(flow.claim_reward(3))
	assert_true(flow.can_claim_reward())


func _flow() -> SeasonFlow:
	return SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
