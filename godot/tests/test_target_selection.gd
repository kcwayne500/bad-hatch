extends GdToolsTest
## Ported from BattlePets.Sim.Tests/TargetSelectionTests.cs (spec FR3).
## Contract: nearest alive enemy by default, Clever temperament targets the
## weakest (lowest current HP) enemy, dead enemies are never targeted, ties
## break by pet id.


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _sim(temperament: BattleEnums.Temperament = BattleEnums.Temperament.BOLD) -> Simulator:
	var team_a: Array[PetConfig] = [
		PetConfig.new(
			"Solo", _stats(), BattleEnums.Archetype.MELEE, BattleEnums.Stance.NEUTRAL, temperament
		)
	]
	var team_b: Array[PetConfig] = [PetConfig.new("B1", _stats()), PetConfig.new("B2", _stats())]
	return Simulator.new(BattleConfig.new(9, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _pets_of_team(sim: Simulator, team: BattleEnums.Team) -> Array[SimPet]:
	var found: Array[SimPet] = []
	for pet in sim.pets:
		if pet.team == team:
			found.append(pet)
	return found


func test_targets_nearest_alive_enemy_by_default() -> void:
	var sim := _sim()
	var solo := _pets_of_team(sim, BattleEnums.Team.A)[0]
	sim.step()
	assert_eq(solo.target.team, BattleEnums.Team.B)
	# Both B pets spawn equidistant; the tie must break deterministically by
	# id, so the first B pet is chosen.
	var min_id := _pets_of_team(sim, BattleEnums.Team.B)[0].id
	for pet in _pets_of_team(sim, BattleEnums.Team.B):
		min_id = mini(min_id, pet.id)
	assert_eq(solo.target.id, min_id)


func test_clever_temperament_targets_weakest_enemy() -> void:
	var sim := _sim(BattleEnums.Temperament.CLEVER)
	var solo := _pets_of_team(sim, BattleEnums.Team.A)[0]
	var b_pets := _pets_of_team(sim, BattleEnums.Team.B)
	b_pets[1].current_hp = 40.0
	assert_true(sim.select_target(solo) == b_pets[1])


func test_dead_enemies_are_never_targeted() -> void:
	var sim := _sim()
	var solo := _pets_of_team(sim, BattleEnums.Team.A)[0]
	var b_pets := _pets_of_team(sim, BattleEnums.Team.B)
	var first: SimPet = b_pets[0]
	for pet in b_pets:
		first = pet if pet.id < first.id else first
	var second: SimPet = null
	for pet in b_pets:
		if pet != first:
			second = pet
	first.current_hp = 0.0
	assert_true(sim.select_target(solo) == second)


func test_locked_target_is_kept_while_alive() -> void:
	var sim := _sim()
	var solo := _pets_of_team(sim, BattleEnums.Team.A)[0]
	sim.step()
	var locked := solo.target
	sim.step()
	assert_true(solo.target == locked)
