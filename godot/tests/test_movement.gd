extends GdToolsTest
## Ported from BattlePets.Sim.Tests/MovementTests.cs (spec FR3). Movement
## rules: melee pets approach into attack range; ranged pets maintain their
## kiting threshold; all pets clamp to arena bounds; movement is
## deterministic per seed.


func _stats(range_value: float = 0.5, move_speed: float = 1.0) -> PetStats:
	return PetStats.new(100.0, 10.0, 15, move_speed, range_value, 0.0, 0.0)


func _sim(bounds: ArenaBounds, a: PetConfig, b: PetConfig) -> Simulator:
	return Simulator.new(BattleConfig.new(5, bounds, [a], [b]))


func _gap(sim: Simulator) -> float:
	var a := _pet(sim, BattleEnums.Team.A)
	var b := _pet(sim, BattleEnums.Team.B)
	return a.position.distance_to(b.position)


func _pet(sim: Simulator, team: BattleEnums.Team) -> SimPet:
	for pet in sim.pets:
		if pet.team == team:
			return pet
	fail("no pet on team %s" % team)
	return null


func test_melee_closes_distance_over_time() -> void:
	var sim := _sim(
		ArenaBounds.new(20.0, 10.0),
		PetConfig.new("Bruiser", _stats(), BattleEnums.Archetype.MELEE),
		PetConfig.new("Rascal", _stats(), BattleEnums.Archetype.MELEE)
	)
	var start := _gap(sim)
	for i in 10:
		sim.step()
	assert_gt(start - _gap(sim), 5.0, "expected real closing")


func test_melee_stops_once_within_attack_range() -> void:
	var sim := _sim(
		ArenaBounds.new(20.0, 10.0),
		PetConfig.new("Bruiser", _stats(), BattleEnums.Archetype.MELEE),
		PetConfig.new("Rascal", _stats(), BattleEnums.Archetype.MELEE)
	)
	for i in 600:
		sim.step()
	assert_lte(_gap(sim), 0.5 + 1e-3, "final gap")


func test_ranged_approaches_until_kiting_range_then_holds() -> void:
	# Ranged vs ranged: both close from 10 to the 4-unit kiting range, then
	# hold (neither is inside the other's range).
	var sim := _sim(
		ArenaBounds.new(20.0, 10.0),
		PetConfig.new("Archer", _stats(4.0, 1.0), BattleEnums.Archetype.RANGED),
		PetConfig.new("Slinger", _stats(4.0, 1.0), BattleEnums.Archetype.RANGED)
	)
	for i in 600:
		sim.step()
	assert_between(_gap(sim), 4.0 - 1e-2, 4.0 + 1e-2, "final gap")


func test_ranged_backs_away_when_target_too_close() -> void:
	# Narrow arena: spawn distance is 4 (x=2 vs x=6), well inside the 6
	# range — the archer backs away toward the far wall.
	var sim := _sim(
		ArenaBounds.new(8.0, 10.0),
		PetConfig.new("Archer", _stats(6.0, 1.0), BattleEnums.Archetype.RANGED),
		PetConfig.new("Target", _stats(), BattleEnums.Archetype.MELEE)
	)
	for i in 600:
		sim.step()
	assert_lte(_pet(sim, BattleEnums.Team.A).position.x, 1e-2, "archer X")


func test_movement_clamps_to_arena_bounds() -> void:
	var sim := _sim(
		ArenaBounds.new(8.0, 10.0),
		PetConfig.new("Archer", _stats(6.0, 1.0), BattleEnums.Archetype.RANGED),
		PetConfig.new("Target", _stats(), BattleEnums.Archetype.MELEE)
	)
	for i in 600:
		sim.step()
	for pet in sim.pets:
		assert_between(pet.position.x, 0.0, 8.0)
		assert_between(pet.position.y, 0.0, 10.0)


func test_movement_is_deterministic_for_same_seed() -> void:
	var team_a: Array[PetConfig] = [PetConfig.new("Bruiser", _stats())]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Archer", _stats(4.0, 1.0), BattleEnums.Archetype.RANGED)
	]
	var config := BattleConfig.new(777, ArenaBounds.new(20.0, 10.0), team_a, team_b)
	var sim1 := Simulator.new(config)
	var sim2 := Simulator.new(config)
	for i in 100:
		sim1.step()
		sim2.step()
	assert_eq(sim2.pets[0].position, sim1.pets[0].position)
	assert_eq(sim2.pets[1].position, sim1.pets[1].position)
