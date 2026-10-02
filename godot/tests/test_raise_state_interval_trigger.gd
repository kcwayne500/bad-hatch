extends GdToolsTest
## Review fix (Critical): the juvenile->prime trigger must live inside the
## action economy, not depend on a caller remembering to call advance_interval().
## Before this, every call site was a test, so the shipped game could never
## evolve a pet and the diet a player built had no effect on any battle.


func _pet() -> RaiseState:
	var stats := PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)
	return RaiseState.new(stats, "Rusty", PetConfig.Species.HAMSTER)


func test_actions_per_interval_is_three() -> void:
	assert_eq(RaiseState.ACTIONS_PER_INTERVAL, 3, "spec: 3 intervals x 3 action slots")


func test_evolution_is_unreachable_from_raw_actions_alone() -> void:
	# Two actions is fewer than one interval.
	var raise := _pet()
	raise.train()
	raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(raise.evolution_interval, 0, "no interval has closed yet")
	assert_false(raise.has_evolved())


func test_three_actions_close_one_interval() -> void:
	var raise := _pet()
	raise.train()
	raise.train()
	raise.train()
	assert_eq(raise.evolution_interval, 1)
	assert_eq(raise.actions_taken, 0, "the slot budget resets for the next interval")
	assert_false(raise.has_evolved(), "one interval of three is still juvenile")


func test_nine_actions_evolve_without_any_manual_interval_call() -> void:
	# Energy allows five trainings per run, so nine actions is four trainings
	# plus five feeds rather than nine trainings.
	var raise := _pet()
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 3:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(raise.evolution_interval, 1)
	for i in 3:
		raise.train()
	assert_eq(raise.evolution_interval, 2, "six actions is two intervals")
	assert_false(raise.has_evolved())
	for i in 2:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.train())
	assert_eq(raise.evolution_interval, 3)
	assert_true(raise.has_evolved(), "the ninth action crosses into prime")


func test_failed_actions_do_not_fill_a_slot() -> void:
	var raise := _pet()
	raise.train()
	raise.train()
	raise.train()
	raise.train()
	raise.train()
	assert_eq(raise.evolution_interval, 1)
	# Out of energy, so these must not advance anything.
	for i in 5:
		assert_false(raise.train())
	assert_eq(raise.evolution_interval, 1, "a rejected action is not a day or a slot")
	assert_eq(raise.actions_taken, 2)


func test_failed_feeds_do_not_fill_a_slot() -> void:
	var raise := _pet()
	raise.hunger = RaiseState.HUNGER_MAX
	for i in 5:
		assert_false(raise.feed(DietPoints.FoodType.MEAT), "already full")
	assert_eq(raise.evolution_interval, 0)
	assert_eq(raise.actions_taken, 0)


func test_evolution_fires_exactly_once_across_many_actions() -> void:
	var raise := _pet()
	raise.restock_food(DietPoints.FoodType.MEAT, 30)
	for i in 30:
		raise.feed(DietPoints.FoodType.MEAT)
	raise.advance_interval()
	raise.advance_interval()
	var name: String = raise.evolution_name
	var branch: EvolutionBranch.Branch = raise.evolution_branch
	assert_true(raise.has_evolved())
	for i in 30:
		raise.advance_interval()
	assert_eq(raise.evolution_name, name)
	assert_eq(raise.evolution_branch, branch)


func test_a_diet_built_only_through_actions_reaches_the_right_branch() -> void:
	# The end-to-end claim: feeding and training like a player, with no direct
	# interval calls, still yields a named evolved form.
	var raise := _pet()
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 3:
		raise.feed(DietPoints.FoodType.MEAT)
	for i in 3:
		raise.train()
	for i in 3:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.has_evolved())
	assert_eq(raise.evolution_branch, EvolutionBranch.Branch.POWER)
	assert_eq(raise.evolution_name, "Brawler Hamster", "a hamster must not be named a fox")


func test_evolution_reaches_the_battle_stats_through_actions_alone() -> void:
	# Nine feeds and no training, so the branch math is visible on an otherwise
	# untouched base: 10.0 * 1.3 attack, 1.0 * 0.9 speed.
	var raise := _pet()
	raise.restock_food(DietPoints.FoodType.MEAT, 10)
	for i in 9:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_true(raise.has_evolved())
	var stats := raise.effective_stats()
	assert_almost_eq(stats.attack_damage, 13.0, 0.001)
	assert_almost_eq(stats.move_speed, 0.9, 0.001)


func test_closing_an_interval_does_not_double_count_the_day() -> void:
	# An interval is a boundary marker over the action economy, not a time step.
	# Nine actions is nine days, not twelve: the third action both fills the
	# last slot and closes the interval, and must not advance the day twice.
	var raise := _pet()
	raise.restock_food(DietPoints.FoodType.MEAT, 30)
	var start_day: int = raise.day
	for i in 9:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(raise.day, start_day + 9, "one day per action, no extra day per interval")
	assert_true(raise.has_evolved())
