extends GdToolsTest
## Ported from BattlePets.Sim.Tests/EventStreamTests.cs. Spawned events at
## tick 0 carry team + position, BattleEndedEvent fires at the final tick
## (draw on tick cap), and the whole stream stays ordered by tick.


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _sim() -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new("Nugget", _stats())]
	var team_b: Array[PetConfig] = [PetConfig.new("Biscuit", _stats())]
	return Simulator.new(BattleConfig.new(99, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _events_of_type(sim: Simulator, type: Variant) -> Array:
	var found: Array = []
	for event in sim.events:
		if is_instance_of(event, type):
			found.append(event)
	return found


func test_run_to_completion_emits_spawned_event_per_pet_at_tick_zero() -> void:
	var sim := _sim()
	sim.run_to_completion(10)
	var spawned := _events_of_type(sim, BattleEvents.SpawnedEvent)
	assert_eq(spawned.size(), 2)
	for event in spawned:
		assert_eq(event.tick, 0)


func test_spawned_events_carry_team_and_spawn_position() -> void:
	var sim := _sim()
	sim.run_to_completion(10)
	var nugget: Variant = null
	var biscuit: Variant = null
	for event in _events_of_type(sim, BattleEvents.SpawnedEvent):
		if event.pet.config.name == "Nugget":
			nugget = event
		if event.pet.config.name == "Biscuit":
			biscuit = event
	assert_eq(nugget.pet.team, BattleEnums.Team.A)
	assert_eq(biscuit.pet.team, BattleEnums.Team.B)
	assert_lt(nugget.pet.position.x, biscuit.pet.position.x)


func test_run_to_completion_emits_battle_ended_event_at_final_tick() -> void:
	var sim := _sim()
	sim.run_to_completion(25)
	var ended := _events_of_type(sim, BattleEvents.BattleEndedEvent)
	assert_eq(ended.size(), 1)
	assert_eq(ended[0].tick, 25)
	assert_null(ended[0].winner)


func test_events_are_ordered_by_tick() -> void:
	var sim := _sim()
	sim.run_to_completion(25)
	var ticks: Array = []
	for event in sim.events:
		ticks.append(event.tick)
	var sorted := ticks.duplicate()
	sorted.sort()
	assert_eq(ticks, sorted)
