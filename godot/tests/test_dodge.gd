extends GdToolsTest
## Ported from BattlePets.Sim.Tests/DodgeTests.cs (spec FR2/FR3). The dodge
## check consumes one roll from the seeded RNG stream per attack:
## DodgeChance 1.0 avoids all damage, 0.0 never dodges, fractional chances
## are fully deterministic for a given seed.


func _stats(dodge: float, cooldown: int = 1) -> PetStats:
	return PetStats.new(100.0, 10.0, cooldown, 0.0, 10.0, 0.0, dodge)


func _sim(seed_value: int, beta_dodge: float) -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", _stats(0.0))]
	var team_b: Array[PetConfig] = [PetConfig.new("Beta", _stats(beta_dodge))]
	return Simulator.new(BattleConfig.new(seed_value, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _run_steps(sim: Simulator, steps: int) -> void:
	for i in steps:
		sim.step()


func _dodge_count(sim: Simulator) -> int:
	var count := 0
	for event in sim.events:
		if event is BattleEvents.DodgedEvent:
			count += 1
	return count


func _pet(sim: Simulator, team: BattleEnums.Team) -> SimPet:
	for pet in sim.pets:
		if pet.team == team:
			return pet
	fail("no pet on team %s" % team)
	return null


func test_dodge_chance_one_avoids_all_damage() -> void:
	var sim := _sim(21, 1.0)
	_run_steps(sim, 10)
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 100.0)
	assert_eq(_dodge_count(sim), 10)


func test_dodge_chance_zero_never_dodges() -> void:
	var sim := _sim(21, 0.0)
	_run_steps(sim, 10)
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 0.0)
	assert_eq(_dodge_count(sim), 0)


func test_same_seed_fractional_dodge_is_bit_identical() -> void:
	var sim1 := _sim(99, 0.5)
	var sim2 := _sim(99, 0.5)
	_run_steps(sim1, 20)
	_run_steps(sim2, 20)
	assert_eq(_pet(sim2, BattleEnums.Team.B).current_hp, _pet(sim1, BattleEnums.Team.B).current_hp)
	assert_eq(_dodge_count(sim2), _dodge_count(sim1))


func test_different_seeds_dodge_outcomes_differ() -> void:
	var sim1 := _sim(1, 0.5)
	var sim2 := _sim(4, 0.5)
	_run_steps(sim1, 20)
	_run_steps(sim2, 20)
	assert_ne(_dodge_count(sim2), _dodge_count(sim1))
