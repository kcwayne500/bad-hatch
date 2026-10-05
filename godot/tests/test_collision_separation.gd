extends GdToolsTest
## Collision separation tests (FR4/AC5): pets never overlap, stay inside the
## arena, separation is deterministic pure math, and existing chase/kite
## behavior still resolves battles.

const BASE_SEED := 20261006


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _flow() -> SeasonFlow:
	return SeasonFlow.new(RaiseState.new(_base_stats()), BASE_SEED)


func _team_flow() -> SeasonFlow:
	var flow := _flow()
	flow.round_index = 5
	return flow


func _step_until_end(sim: Simulator, tick_limit: int = 10000) -> BattleResult:
	var result: BattleResult = null
	while result == null and sim.tick < tick_limit:
		sim.step()
		for event in sim.events:
			if event is BattleEvents.BattleEndedEvent:
				result = sim.run_to_completion(sim.tick)
	if result == null:
		result = sim.run_to_completion(tick_limit)
	return result


func _assert_separated(sim: Simulator) -> void:
	var alive: Array[SimPet] = []
	for pet in sim.pets:
		if pet.is_alive:
			alive.append(pet)
	for i in range(alive.size()):
		for j in range(i + 1, alive.size()):
			var min_dist: float = 2.0 * Simulator.BODY_RADIUS
			assert_gte(
				alive[i].position.distance_to(alive[j].position),
				min_dist - 0.001,
				"alive pets must not overlap"
			)


func _assert_in_bounds(sim: Simulator) -> void:
	for pet in sim.pets:
		if not pet.is_alive:
			continue
		assert_between(pet.position.x, 0.0, sim._config.bounds.width, "x in bounds")
		assert_between(pet.position.y, 0.0, sim._config.bounds.height, "y in bounds")


func test_no_overlap_at_any_tick_in_a_solo_battle() -> void:
	var sim := Simulator.new(_flow().next_battle())
	while sim.tick < 10000:
		sim.step()
		_assert_separated(sim)
		if sim._winner != null or sim._battle_over:
			break


func test_positions_stay_within_arena_bounds_every_tick() -> void:
	var sim := Simulator.new(_flow().next_battle())
	while sim.tick < 10000:
		sim.step()
		_assert_in_bounds(sim)
		if sim._battle_over:
			break


func test_resolve_collisions_separates_overlapping_pets() -> void:
	var sim := Simulator.new(_flow().next_battle())
	sim.pets[0].position = Vector2(5.0, 5.0)
	sim.pets[1].position = Vector2(5.0, 5.0)
	sim.resolve_collisions()
	_assert_separated(sim)


func test_resolve_collisions_is_deterministic() -> void:
	var first := Simulator.new(_flow().next_battle())
	first.pets[0].position = Vector2(5.0, 5.0)
	first.pets[1].position = Vector2(5.0, 5.0)
	first.resolve_collisions()
	var second := Simulator.new(_flow().next_battle())
	second.pets[0].position = Vector2(5.0, 5.0)
	second.pets[1].position = Vector2(5.0, 5.0)
	second.resolve_collisions()
	assert_eq(first.pets[0].position, second.pets[0].position)
	assert_eq(first.pets[1].position, second.pets[1].position)


func _repr_moved(event: BattleEvents.MovedEvent) -> String:
	return "moved %d %s->%s" % [event.pet_id, event.from_pos, event.to_pos]


func test_moved_event_streams_identical_across_replays() -> void:
	var runs: Array = []
	for _i in range(2):
		var sim := Simulator.new(_flow().next_battle())
		_step_until_end(sim)
		var reprs: Array = []
		for event in sim.events:
			if event is BattleEvents.MovedEvent:
				reprs.append(_repr_moved(event))
		runs.append(reprs)
	assert_eq(runs[0], runs[1])


func test_battle_still_resolves_with_a_winner_within_tick_budget() -> void:
	var sim := Simulator.new(_flow().next_battle())
	var result := _step_until_end(sim)
	assert_not_null(result.winner, "1v1 still produces a winner")
	assert_lt(sim.tick, 10000, "resolves within the tick budget")
	assert_gt(sim.tick, 0, "battle actually ran")


func test_2v2_all_combatants_stay_separated() -> void:
	var sim := Simulator.new(_team_flow().next_battle())
	assert_eq(sim.pets.size(), 4, "2v2 has four combatants")
	while sim.tick < 10000:
		sim.step()
		_assert_separated(sim)
		_assert_in_bounds(sim)
		if sim._battle_over:
			break
	assert_true(sim._battle_over, "2v2 reaches an end within the tick budget")
