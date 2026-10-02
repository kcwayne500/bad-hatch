extends GdToolsTest
## Ported from BattlePets.Sim.Tests/RetreatBehaviorTests.cs (spec FR3 +
## product temperament rules). Timid pets flee below 30% HP (regardless of
## archetype), Bold pets never retreat first, Aggressive pets keep chasing a
## fleeing target. Damage is not simulated here, so HP is set directly.


func _stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _sim(a: BattleEnums.Temperament, b: BattleEnums.Temperament) -> Simulator:
	var team_a: Array[PetConfig] = [
		PetConfig.new("Alpha", _stats(), BattleEnums.Archetype.MELEE, BattleEnums.Stance.NEUTRAL, a)
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", _stats(), BattleEnums.Archetype.MELEE, BattleEnums.Stance.NEUTRAL, b)
	]
	return Simulator.new(BattleConfig.new(11, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _pet(sim: Simulator, team: BattleEnums.Team) -> SimPet:
	for pet in sim.pets:
		if pet.team == team:
			return pet
	fail("no pet on team %s" % team)
	return null


func test_timid_flees_when_below_hp_threshold() -> void:
	var sim := _sim(BattleEnums.Temperament.TIMID, BattleEnums.Temperament.BOLD)
	var coward := _pet(sim, BattleEnums.Team.A)
	coward.current_hp = 20.0  # below the 30% retreat threshold
	var spawn_x := coward.position.x
	for i in 5:
		sim.step()
	assert_lt(coward.position.x, spawn_x, "coward X")


func test_timid_does_not_flee_above_hp_threshold() -> void:
	var sim := _sim(BattleEnums.Temperament.TIMID, BattleEnums.Temperament.BOLD)
	var coward := _pet(sim, BattleEnums.Team.A)
	coward.current_hp = 50.0  # above threshold: normal approach behavior
	var spawn_x := coward.position.x
	for i in 5:
		sim.step()
	assert_gt(coward.position.x, spawn_x, "coward X")


func test_bold_never_retreats_even_when_wounded() -> void:
	var sim := _sim(BattleEnums.Temperament.BOLD, BattleEnums.Temperament.BOLD)
	var brave := _pet(sim, BattleEnums.Team.A)
	brave.current_hp = 5.0
	var spawn_x := brave.position.x
	for i in 5:
		sim.step()
	assert_gt(brave.position.x, spawn_x, "brave X")


func test_aggressive_chases_fleeing_target() -> void:
	var sim := _sim(BattleEnums.Temperament.AGGRESSIVE, BattleEnums.Temperament.TIMID)
	var pursuer := _pet(sim, BattleEnums.Team.A)
	var fleeing := _pet(sim, BattleEnums.Team.B)
	fleeing.current_hp = 10.0  # the Beta pet turns and runs
	var start_gap := pursuer.position.distance_to(fleeing.position)
	for i in 600:
		sim.step()
	# The fleeing pet is cornered at the far wall; an aggressive pursuer
	# closes the gap to attack range instead of letting it escape.
	var final_gap := pursuer.position.distance_to(fleeing.position)
	assert_gt(start_gap - final_gap, 3.0)
