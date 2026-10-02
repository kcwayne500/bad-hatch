extends GdToolsTest
## Review fix (High): SliceFlow never passed a species, so RaiseState fell back
## to FOX while the panel draws the player as a hamster. A player watching a
## hamster was told their pet became a "Feral Fox", and the hamster's intended
## TANK lean never applied.


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)


func test_slice_flow_defaults_to_fox_when_no_species_is_given() -> void:
	var flow := SliceFlow.new(_stats(), "Rusty")
	assert_eq(flow.raise.species, PetConfig.Species.FOX)


func test_slice_flow_threads_the_species_into_raise_state() -> void:
	var flow := SliceFlow.new(_stats(), "Rusty", PetConfig.Species.HAMSTER)
	assert_eq(flow.raise.species, PetConfig.Species.HAMSTER)


func test_a_hamster_run_uses_hamster_evolution_names() -> void:
	var flow := SliceFlow.new(_stats(), "Rusty", PetConfig.Species.HAMSTER)
	flow.raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		flow.raise.feed(DietPoints.FoodType.MEAT)
	assert_true(flow.raise.has_evolved())
	assert_eq(flow.raise.evolution_name, "Brawler Hamster")


func test_a_fox_run_still_uses_fox_evolution_names() -> void:
	var flow := SliceFlow.new(_stats(), "Rusty", PetConfig.Species.FOX)
	flow.raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		flow.raise.feed(DietPoints.FoodType.MEAT)
	assert_true(flow.raise.has_evolved())
	assert_eq(flow.raise.evolution_name, "Feral Fox")


func test_species_lean_splits_a_three_way_tied_diet() -> void:
	# Three foods fed evenly cannot be resolved by dominance at all, so the
	# species lean is the only thing that decides the branch. This is what
	# threading species through the flow actually buys.
	var plan: Array = [
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.FISH,
		DietPoints.FoodType.GRAIN,
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.FISH,
		DietPoints.FoodType.GRAIN,
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.FISH,
		DietPoints.FoodType.GRAIN
	]
	var hamster := SliceFlow.new(_stats(), "Nibbles", PetConfig.Species.HAMSTER)
	for food_type in plan:
		hamster.raise.feed(food_type)
	assert_true(hamster.raise.has_evolved())
	assert_eq(hamster.raise.evolution_branch, EvolutionBranch.Branch.TANK)
	assert_eq(hamster.raise.evolution_name, "Armored-Ball Hamster")

	var fox := SliceFlow.new(_stats(), "Rusty", PetConfig.Species.FOX)
	for food_type in plan:
		fox.raise.feed(food_type)
	assert_true(fox.raise.has_evolved())
	assert_eq(fox.raise.evolution_branch, EvolutionBranch.Branch.POWER)
	assert_eq(fox.raise.evolution_name, "Feral Fox")


func test_panel_start_game_raises_a_hamster_matching_its_own_art() -> void:
	var scene := load("res://scenes/slice_flow.tscn") as PackedScene
	var panel := scene.instantiate() as SliceFlowPanel
	add_child(panel)
	panel.start_game("Rusty")
	assert_eq(panel.flow.raise.species, PetConfig.Species.HAMSTER)
	assert_true(
		SliceFlowPanel.PLAYER_ART.ends_with("Hamster"),
		"the player sprite is a hamster, so the pet must be a hamster"
	)


func test_starter_armor_is_non_zero_so_the_tank_branch_is_real() -> void:
	# Review fix (Medium): TANK multiplies armor by 1.3, which was 0.0 * 1.3.
	var base := SliceFlowPanel.default_base_stats()
	assert_gt(base.armor, 0.0, "a zero base made the TANK armor half inert")


func test_tank_branch_actually_moves_armor() -> void:
	var base := SliceFlowPanel.default_base_stats()
	var tanked := EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.TANK, base)
	assert_almost_eq(tanked.armor, base.armor * 1.3, 0.0001)
	assert_gt(tanked.armor, base.armor)
