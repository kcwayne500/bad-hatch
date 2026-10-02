extends GdToolsTest
## Ported from BattlePets.Sim.Tests/BattleResolutionTests.cs (spec FR3/FR4).
## Damage that reduces HP to 0 emits a KoedEvent; a KO'd pet stops acting;
## when a whole team is wiped the battle ends immediately with the surviving
## team as winner (BattleEndedEvent carries it); the tick cap still produces
## a draw.


func _stats(attack_damage: float = 10.0, cooldown: int = 1, max_hp: float = 100.0) -> PetStats:
	return PetStats.new(max_hp, attack_damage, cooldown, 0.0, 10.0, 0.0, 0.0)


func _sim(a_name: String, a_stats: PetStats, b_name: String, b_stats: PetStats) -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new(a_name, a_stats)]
	var team_b: Array[PetConfig] = [PetConfig.new(b_name, b_stats)]
	return Simulator.new(BattleConfig.new(23, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _pet(sim: Simulator, team: BattleEnums.Team) -> SimPet:
	for pet in sim.pets:
		if pet.team == team:
			return pet
	fail("no pet on team %s" % team)
	return null


func _count_event_type(sim: Simulator, type: Variant) -> int:
	var count := 0
	for event in sim.events:
		if is_instance_of(event, type):
			count += 1
	return count


func _single_event(sim: Simulator, type: Variant) -> Variant:
	var found: Variant = null
	for event in sim.events:
		if is_instance_of(event, type):
			assert_true(found == null, "expected a single event of the type")
			found = event
	return found


func test_lethal_hit_emits_koed_event() -> void:
	var sim := _sim("Alpha", _stats(100.0), "Beta", _stats())
	sim.run_to_completion(5)
	var ko: BattleEvents.KoedEvent = _single_event(sim, BattleEvents.KoedEvent)
	assert_eq(ko.pet.team, BattleEnums.Team.B)


func test_koed_pet_stops_acting() -> void:
	var sim := _sim("Alpha", _stats(100.0), "Beta", _stats())
	sim.run_to_completion(5)
	var beta := _pet(sim, BattleEnums.Team.B)
	assert_false(beta.is_alive)
	# No events after the KO tick may originate from the dead pet.
	var ko_tick: int = _single_event(sim, BattleEvents.KoedEvent).tick
	var late_attacks := 0
	for event in sim.events:
		var attacked: BattleEvents.AttackedEvent = event as BattleEvents.AttackedEvent
		if attacked == null:
			continue
		if (
			attacked.tick > ko_tick
			and (
				attacked.attacker.team == BattleEnums.Team.B
				or attacked.target.team == BattleEnums.Team.A
			)
		):
			late_attacks += 1
	assert_eq(late_attacks, 0)


func test_team_wipe_ends_battle_immediately_with_surviving_team_winner() -> void:
	var sim := _sim("Alpha", _stats(100.0), "Beta", _stats())
	var result := sim.run_to_completion(100)
	assert_eq(result.winner, BattleEnums.Team.A)
	var ended: BattleEvents.BattleEndedEvent = sim.events[sim.events.size() - 1]
	assert_true(is_instance_of(ended, BattleEvents.BattleEndedEvent))
	assert_eq(ended.winner, BattleEnums.Team.A)
	# Battle ended long before the tick cap.
	assert_lt(ended.tick, 100)
	# No simulated actions after the battle ended.
	var late_events := 0
	for event in sim.events:
		if event.tick > ended.tick:
			late_events += 1
	assert_eq(late_events, 0)


func test_tick_cap_still_produces_draw() -> void:
	var sim := _sim("Alpha", _stats(1.0, 50), "Beta", _stats(1.0, 50))
	var result := sim.run_to_completion(25)
	assert_null(result.winner)


func test_surviving_pet_keeps_wounded_hp_after_victory() -> void:
	var sim := _sim("Alpha", _stats(1.0, 50), "Beta", _stats(1.0, 50))
	sim.run_to_completion(25)
	# Each pet lands exactly one 1-damage hit (tick 1, cooldown 50).
	assert_eq(_pet(sim, BattleEnums.Team.A).current_hp, 99.0)
