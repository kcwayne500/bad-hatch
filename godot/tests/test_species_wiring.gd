extends GdToolsTest
## Species identity must survive the whole pipeline: the season panel raises
## the pet as the species it will draw, and evolution names/branches follow the
## species — a hamster must never be told it became a "Feral Fox". (Review fix
## carried over from the slice era, where the flow defaulted to FOX while the
## panel drew a hamster.)


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)


func test_raise_state_defaults_to_fox_when_no_species_is_given() -> void:
	var raise := RaiseState.new(_stats(), "Rusty")
	assert_eq(raise.species, PetConfig.Species.FOX)


func test_a_hamster_run_uses_hamster_evolution_names() -> void:
	var raise := RaiseState.new(_stats(), "Rusty", PetConfig.Species.HAMSTER)
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.has_evolved())
	assert_eq(raise.evolution_name, "Brawler Hamster")


func test_a_fox_run_still_uses_fox_evolution_names() -> void:
	var raise := RaiseState.new(_stats(), "Rusty", PetConfig.Species.FOX)
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.has_evolved())
	assert_eq(raise.evolution_name, "Feral Fox")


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
	var hamster := RaiseState.new(_stats(), "Nibbles", PetConfig.Species.HAMSTER)
	for food_type in plan:
		hamster.feed(food_type)
	assert_true(hamster.has_evolved())
	assert_eq(hamster.evolution_branch, EvolutionBranch.Branch.TANK)
	assert_eq(hamster.evolution_name, "Armored-Ball Hamster")

	var fox := RaiseState.new(_stats(), "Rusty", PetConfig.Species.FOX)
	for food_type in plan:
		fox.feed(food_type)
	assert_true(fox.has_evolved())
	assert_eq(fox.evolution_branch, EvolutionBranch.Branch.POWER)
	assert_eq(fox.evolution_name, "Feral Fox")


func test_season_panel_raises_a_hamster_matching_its_own_art() -> void:
	var scene := load("res://scenes/season.tscn") as PackedScene
	var panel := scene.instantiate() as SeasonHubPanel
	add_child(panel)
	panel.start_game("Rusty")
	assert_eq(panel.flow.raise.species, PetConfig.Species.HAMSTER)
	assert_true(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE).contains(
			"Hamster"
		),
		"the player sprite is a hamster, so the pet must be a hamster"
	)


func test_starter_armor_is_non_zero_so_the_tank_branch_is_real() -> void:
	# Review fix (Medium): TANK multiplies armor by 1.3, which was 0.0 * 1.3.
	var base := SeasonHubPanel.default_base_stats()
	assert_gt(base.armor, 0.0, "a zero base made the TANK armor half inert")


func test_tank_branch_actually_moves_armor() -> void:
	var base := SeasonHubPanel.default_base_stats()
	var tanked := EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.TANK, base)
	assert_almost_eq(tanked.armor, base.armor * 1.3, 0.0001)
	assert_gt(tanked.armor, base.armor)
