extends GdToolsTest
## Phase 6 acceptance: the eight spec.md Acceptance Criteria, encoded verbatim.
## Most are also covered piecemeal elsewhere; this file exists so each numbered
## criterion has one test that states it the way the spec does, so a later
## refactor cannot quietly weaken a criterion while the unit tests stay green.

const BASE_STATS := [100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0]


func _pet() -> RaiseState:
	var stats := PetStats.new(
		BASE_STATS[0],
		BASE_STATS[1],
		BASE_STATS[2],
		BASE_STATS[3],
		BASE_STATS[4],
		BASE_STATS[5],
		BASE_STATS[6]
	)
	return RaiseState.new(stats, "Rusty", PetConfig.Species.FOX)


func _feed_plan(raise: RaiseState, plan: Array) -> void:
	for food_type in plan:
		raise.feed(food_type)
	for i in RaiseState.EVOLUTION_INTERVAL:
		raise.advance_interval()


func test_ac1_meat_thrice_fish_twice_grain_once_is_power() -> void:
	# AC1: "Feeding meat 3 times, fish 2 times, grain 1 time results in the
	# Power branch at evolution (meat has most points)."
	var raise := _pet()
	_feed_plan(
		raise,
		[
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.FISH,
			DietPoints.FoodType.FISH,
			DietPoints.FoodType.GRAIN
		]
	)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 30)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.FISH), 20)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 10)
	assert_true(raise.has_evolved())
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.POWER)
	assert_eq(raise.evolution_name, "Feral Fox")


func test_ac2_tie_breaks_to_the_species_natural_lean() -> void:
	# AC2: "The dominant diet group always wins; ties break toward the
	# species' natural lean." A 50/50 fox diet is a tie, and a fox leans POWER.
	var fox := _pet()
	_feed_plan(
		fox,
		[
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.FISH,
			DietPoints.FoodType.FISH
		]
	)
	assert_eq(fox.diet_points.get_points(DietPoints.FoodType.MEAT), 20)
	assert_eq(fox.diet_points.get_points(DietPoints.FoodType.FISH), 20)
	assert_eq(fox.evolution_branch, EvolutionBranch.Branch.POWER)

	# Same 50/50 diet, but a hamster leans TANK, so the tie resolves elsewhere.
	var hamster_stats := PetStats.new(
		BASE_STATS[0],
		BASE_STATS[1],
		BASE_STATS[2],
		BASE_STATS[3],
		BASE_STATS[4],
		BASE_STATS[5],
		BASE_STATS[6]
	)
	var hamster := RaiseState.new(hamster_stats, "Nibbles", PetConfig.Species.HAMSTER)
	_feed_plan(
		hamster,
		[
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.MEAT,
			DietPoints.FoodType.FISH,
			DietPoints.FoodType.FISH
		]
	)
	assert_eq(hamster.evolution_branch, EvolutionBranch.Branch.TANK)


func test_ac3_feral_fox_is_plus_30_attack_minus_10_speed() -> void:
	# AC3: "A Feral Fox has +30% attack and -10% speed compared to a base fox
	# with the same training." Both pets train identically; only one evolves.
	var evolved := _pet()
	var plain := _pet()
	# Same single training session for both. The control must NOT advance
	# intervals, or it would evolve too and there'd be nothing to compare.
	evolved.train()
	plain.train()
	var meat_plan: Array = [
		DietPoints.FoodType.MEAT, DietPoints.FoodType.MEAT, DietPoints.FoodType.MEAT
	]
	_feed_plan(evolved, meat_plan)
	assert_true(evolved.has_evolved())
	assert_false(plain.has_evolved(), "the control never reaches prime")

	var evolved_stats := evolved.effective_stats()
	var plain_stats := plain.effective_stats()
	assert_eq(plain_stats.attack_damage, 15.0, "one training session adds +5 to a base 10")
	assert_almost_eq(evolved_stats.attack_damage, 19.5, 0.001, "10 + 5 power, then x1.3")
	assert_almost_eq(evolved_stats.move_speed, 0.9, 0.001, "1.0 then x0.9")
	assert_eq(evolved_stats.max_hp, plain_stats.max_hp, "the POWER branch leaves HP alone")


func test_ac4_feeding_consumes_stock_and_empty_stock_is_a_no_op() -> void:
	# AC4: "Feeding consumes food stock; feeding with 0 stock of that type is a
	# no-op."
	var raise := _pet()
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 3)
	assert_true(raise.feed(DietPoints.FoodType.MEAT))
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 2)
	for i in 2:
		assert_true(raise.feed(DietPoints.FoodType.MEAT))
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 0)

	var points_before: int = raise.diet_points.get_points(DietPoints.FoodType.MEAT)
	var hunger_before: float = raise.hunger
	assert_false(raise.feed(DietPoints.FoodType.MEAT), "out of stock must not succeed")
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), points_before)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 0)
	assert_eq(raise.hunger, hunger_before, "a no-op feed must not restore or decay hunger")


func test_ac5_evolution_fires_once_on_the_third_interval() -> void:
	# AC5: "Evolution happens exactly once, after the 3rd raising interval."
	var raise := _pet()
	raise.feed(DietPoints.FoodType.MEAT)
	raise.feed(DietPoints.FoodType.FISH)
	assert_false(raise.has_evolved(), "starts juvenile")
	raise.advance_interval()
	assert_false(raise.has_evolved(), "interval 1 of 3, still a juvenile")
	raise.advance_interval()
	assert_false(raise.has_evolved(), "interval 2 of 3, still a juvenile")
	raise.advance_interval()
	assert_true(raise.has_evolved(), "the 3rd interval crosses into prime")

	var name_at_evolution: String = raise.evolution_name
	var branch_at_evolution: EvolutionBranch.Branch = raise.evolution_branch
	raise.advance_interval()
	raise.advance_interval()
	assert_true(raise.has_evolved(), "still evolved, never un-evolved")
	assert_eq(raise.evolution_name, name_at_evolution, "evolution must not re-trigger")
	assert_eq(raise.evolution_branch, branch_at_evolution)


func test_ac6_identical_feeding_choices_produce_identical_evolved_stats() -> void:
	# AC6: "Two runs with the same feeding choices produce the same evolved
	# stats."
	var plan: Array = [
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.GRAIN,
		DietPoints.FoodType.MEAT
	]
	var first := _pet()
	var second := _pet()
	_feed_plan(first, plan)
	_feed_plan(second, plan)

	assert_eq(first.evolution_branch, second.evolution_branch)
	assert_eq(first.evolution_name, second.evolution_name)
	var a := first.effective_stats()
	var b := second.effective_stats()
	assert_eq(a.max_hp, b.max_hp)
	assert_eq(a.attack_damage, b.attack_damage)
	assert_eq(a.move_speed, b.move_speed)
	assert_eq(a.armor, b.armor)


func test_ac7_lean_indicator_appears_only_above_half_of_total() -> void:
	# AC7: "The lean indicator appears when one diet group has >50% of total
	# points."
	var raise := _pet()
	assert_false(raise.diet_points.has_clear_lead(), "nothing fed, nothing to lean")
	# Meat 2 + Fish 1 + Grain 1 = 40 points, of which meat is exactly 20.
	raise.feed(DietPoints.FoodType.MEAT)
	raise.feed(DietPoints.FoodType.MEAT)
	raise.feed(DietPoints.FoodType.FISH)
	raise.feed(DietPoints.FoodType.GRAIN)
	assert_eq(raise.diet_points.total_points(), 40)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 20)
	assert_false(
		raise.diet_points.has_clear_lead(),
		"meat is exactly half of 40, and the spec says more than half"
	)
	# A fourth point for meat tips it to 30 of 50, which is 60%.
	raise.restock_food(DietPoints.FoodType.MEAT, 1)
	raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 30)
	assert_true(raise.diet_points.has_clear_lead(), "meat is now 30 of 50")
