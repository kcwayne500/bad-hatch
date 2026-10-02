extends GdToolsTest
## Tests for evolution branch determination (spec FR2): dominant diet wins,
## tie-break toward species lean, all 3 branches per species.


func test_meat_dominant_gives_power_branch() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	var branch: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp, PetConfig.Species.FOX)
	assert_eq(branch, EvolutionBranch.Branch.POWER)


func test_fish_dominant_gives_speed_branch() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.FISH)
	dp.feed(DietPoints.FoodType.FISH)
	dp.feed(DietPoints.FoodType.MEAT)
	var branch: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp, PetConfig.Species.FOX)
	assert_eq(branch, EvolutionBranch.Branch.SPEED)


func test_grain_dominant_gives_tank_branch() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.GRAIN)
	dp.feed(DietPoints.FoodType.GRAIN)
	dp.feed(DietPoints.FoodType.MEAT)
	var branch: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp, PetConfig.Species.FOX)
	assert_eq(branch, EvolutionBranch.Branch.TANK)


func test_tie_breaks_toward_species_lean() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	# Tie: fox natural lean is POWER (meat)
	var branch: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp, PetConfig.Species.FOX)
	assert_eq(branch, EvolutionBranch.Branch.POWER)


func test_hamster_tie_breaks_toward_its_lean() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	# Tie: hamster natural lean is TANK (grain) — but meat/fish tie, so
	# the tie-break should go to the species' natural lean
	var branch: EvolutionBranch.Branch = EvolutionBranch.determine_branch(
		dp, PetConfig.Species.HAMSTER
	)
	assert_eq(branch, EvolutionBranch.Branch.TANK)


func test_all_three_fox_branches_exist() -> void:
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.POWER, PetConfig.Species.FOX),
		"Feral Fox"
	)
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.SPEED, PetConfig.Species.FOX),
		"Swiftpaw"
	)
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.TANK, PetConfig.Species.FOX),
		"Bristlecoat"
	)


func test_all_three_hamster_branches_exist() -> void:
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.POWER, PetConfig.Species.HAMSTER),
		"Brawler Hamster"
	)
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.SPEED, PetConfig.Species.HAMSTER),
		"Zoomer Hamster"
	)
	assert_eq(
		EvolutionBranch.get_branch_name(EvolutionBranch.Branch.TANK, PetConfig.Species.HAMSTER),
		"Armored-Ball Hamster"
	)


func test_power_branch_modifiers() -> void:
	var stats := PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)
	var modified: PetStats = EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.POWER, stats)
	assert_eq(modified.attack_damage, 13.0)  # +30%
	assert_eq(modified.move_speed, 0.9)  # -10%
	assert_eq(modified.max_hp, 100.0)  # unchanged


func test_speed_branch_modifiers() -> void:
	var stats := PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)
	var modified: PetStats = EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.SPEED, stats)
	assert_eq(modified.move_speed, 1.3)  # +30%
	assert_eq(modified.max_hp, 90.0)  # -10%
	assert_eq(modified.attack_damage, 10.0)  # unchanged


func test_tank_branch_modifiers() -> void:
	var stats := PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.5, 0.0)
	var modified: PetStats = EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.TANK, stats)
	assert_eq(modified.max_hp, 130.0)  # +30%
	assert_eq(modified.armor, 0.65)  # +30% (0.5 * 1.3)
	assert_eq(modified.attack_damage, 9.0)  # -10%


func test_determine_branch_is_deterministic() -> void:
	var dp1 := DietPoints.new()
	dp1.feed(DietPoints.FoodType.MEAT)
	dp1.feed(DietPoints.FoodType.FISH)
	dp1.feed(DietPoints.FoodType.GRAIN)
	var dp2 := DietPoints.new()
	dp2.feed(DietPoints.FoodType.MEAT)
	dp2.feed(DietPoints.FoodType.FISH)
	dp2.feed(DietPoints.FoodType.GRAIN)
	var b1: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp1, PetConfig.Species.FOX)
	var b2: EvolutionBranch.Branch = EvolutionBranch.determine_branch(dp2, PetConfig.Species.FOX)
	assert_eq(b1, b2)
