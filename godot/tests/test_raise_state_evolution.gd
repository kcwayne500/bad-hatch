extends GdToolsTest
## Evolution trigger at juvenile->prime (spec FR2/FR3): evolves once, after the
## 3rd raising interval, picking the branch from accumulated diet points and
## folding that branch's stat identity into effective_stats().

const INTERVALS := 3


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_rusty() -> RaiseState:
	return RaiseState.new(_base_stats(), "Rusty")


func test_starts_juvenile_and_unevolved() -> void:
	var raise := _new_rusty()
	assert_eq(raise.evolution_interval, 0)
	assert_false(raise.has_evolved())


func test_evolution_triggers_at_third_interval() -> void:
	var raise := _new_rusty()
	assert_false(raise.has_evolved())
	for i in INTERVALS:
		raise.advance_interval()
	assert_true(raise.has_evolved())
	assert_eq(raise.evolution_interval, INTERVALS)


func test_evolution_does_not_trigger_early() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	raise.advance_interval()
	assert_false(raise.has_evolved())
	raise.advance_interval()
	assert_true(raise.has_evolved())


func test_meat_dominant_evolution_gives_power_branch() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.MEAT)
		raise.train()
		raise.train()
		raise.advance_interval()
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.POWER)


func test_fish_dominant_evolution_gives_speed_branch() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	# Starting stock is 3 per food type, so 3 fish feeds is the most a
	# single-type diet can supply; fill the remaining slots with training.
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.FISH)
		raise.train()
		raise.train()
		raise.advance_interval()
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.SPEED)


func test_grain_dominant_evolution_gives_tank_branch() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.GRAIN)
		raise.train()
		raise.train()
		raise.advance_interval()
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.TANK)


func test_evolution_picks_name_from_branch_and_species() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.MEAT)
		raise.train()
		raise.train()
		raise.advance_interval()
	assert_eq(raise.evolution_name, "Feral Fox")


func test_evolution_applies_stat_identity() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.MEAT)
		raise.train()
		raise.train()
		raise.advance_interval()
	var stats: PetStats = raise.effective_stats()
	# POWER branch: +30% attack damage, -10% move speed, applied after training
	assert_eq(stats.attack_damage, (_base_stats().attack_damage + raise.bonus_power) * 1.3)
	assert_eq(stats.move_speed, _base_stats().move_speed * 0.9)
	assert_eq(stats.max_hp, _base_stats().max_hp)


func test_evolution_happens_exactly_once() -> void:
	var raise := _new_rusty()
	raise.advance_interval()
	for i in INTERVALS:
		raise.feed(DietPoints.FoodType.MEAT)
		raise.train()
		raise.train()
		raise.advance_interval()
	assert_true(raise.has_evolved())
	var branch_after_first: EvolutionBranch.Branch = raise.evolution_branch
	var name_after_first: String = raise.evolution_name
	# Heavy grain feeding after the trigger must not re-evolve
	raise.restock_food(DietPoints.FoodType.GRAIN, 9)
	for i in 3:
		raise.feed(DietPoints.FoodType.GRAIN)
		raise.advance_interval()
	assert_eq(raise.evolution_name, name_after_first)
	assert_eq(raise.evolution_branch, branch_after_first)


func test_tie_breaks_to_species_lean_at_evolution() -> void:
	var raise := _new_rusty()
	# Exactly even meat/fish split -> fox leans POWER
	raise.advance_interval()
	raise.feed(DietPoints.FoodType.MEAT)
	raise.feed(DietPoints.FoodType.FISH)
	raise.train()
	raise.advance_interval()
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.POWER)


func test_unevolved_effective_stats_have_no_branch_modifiers() -> void:
	var raise := _new_rusty()
	raise.train()
	var stats: PetStats = raise.effective_stats()
	assert_eq(stats.attack_damage, _base_stats().attack_damage + raise.bonus_power)
	assert_eq(stats.move_speed, _base_stats().move_speed)


func test_evolution_is_deterministic_for_same_feeding() -> void:
	var a := _new_rusty()
	var b := _new_rusty()
	# Same action sequence on both pets must produce identical evolution.
	for i in INTERVALS:
		a.advance_interval()
		b.advance_interval()
		for j in 3:
			var food: DietPoints.FoodType = DietPoints.FoodType.values()[j]
			a.feed(food)
			b.feed(food)
	assert_eq(a.evolution_branch, b.evolution_branch)
	assert_eq(a.evolution_name, b.evolution_name)
	assert_eq(a.effective_stats().attack_damage, b.effective_stats().attack_damage)
	assert_eq(a.effective_stats().move_speed, b.effective_stats().move_speed)
	assert_eq(a.effective_stats().max_hp, b.effective_stats().max_hp)
