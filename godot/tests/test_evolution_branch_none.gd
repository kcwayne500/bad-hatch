extends GdToolsTest
## Review fix (Medium): RaiseState.evolution_branch defaulted to Branch.POWER,
## a value that means something. Any caller reading the branch without first
## checking has_evolved() got a confident wrong answer instead of a neutral one.


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)


func test_a_fresh_pet_has_no_branch() -> void:
	var raise := RaiseState.new(_stats(), "Rusty")
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.NONE)


func test_a_pet_midway_through_raising_still_has_no_branch() -> void:
	var raise := RaiseState.new(_stats(), "Rusty")
	raise.train()
	assert_false(raise.has_evolved())
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.NONE)


func test_a_branch_is_only_assigned_once_evolution_fires() -> void:
	var raise := RaiseState.new(_stats(), "Rusty")
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.has_evolved())
	assert_ne(raise.evolution_branch, EvolutionBranch.Branch.NONE)


func test_no_branch_leaves_stats_untouched() -> void:
	var base := _stats()
	var result := EvolutionBranch.apply_modifiers(EvolutionBranch.Branch.NONE, base)
	assert_eq(result.max_hp, base.max_hp)
	assert_eq(result.attack_damage, base.attack_damage)
	assert_eq(result.move_speed, base.move_speed)
	assert_eq(result.armor, base.armor)


func test_no_branch_has_no_name() -> void:
	# A juvenile pet has an empty evolution_name; asking for a branch name it
	# does not have should not silently invent one.
	assert_eq(RaiseState.new(_stats(), "Rusty").evolution_name, "")
