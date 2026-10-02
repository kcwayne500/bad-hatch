extends GdToolsTest
## Ported from BattlePets.Sim.Tests/MeleeAttackTests.cs (spec FR3/FR4). Pets
## are frozen at exact contact distance (MoveSpeed 0, Range 10 = spawn gap)
## so attack timing is fully deterministic. Rules: attack the moment in
## range, then every AttackCooldownTicks; damage = max(0, attack − armor);
## every attack is an AttackedEvent on the tick it lands.


func _stats(attack_damage: float = 10.0, cooldown: int = 3, armor: float = 0.0) -> PetStats:
	return PetStats.new(100.0, attack_damage, cooldown, 0.0, 10.0, armor, 0.0)


func _sim(a: PetStats, b: PetStats) -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", a)]
	var team_b: Array[PetConfig] = [PetConfig.new("Beta", b)]
	return Simulator.new(BattleConfig.new(13, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _pet(sim: Simulator, team: BattleEnums.Team) -> SimPet:
	for pet in sim.pets:
		if pet.team == team:
			return pet
	fail("no pet on team %s" % team)
	return null


func _attacked_on_team(sim: Simulator, team: BattleEnums.Team) -> Array:
	var hits: Array = []
	for event in sim.events:
		if event is BattleEvents.AttackedEvent and event.attacker.team == team:
			hits.append(event)
	return hits


func test_in_range_pet_attacks_on_first_tick() -> void:
	var sim := _sim(_stats(), _stats())
	sim.step()
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 90.0)


func test_cooldown_spaces_attacks() -> void:
	var sim := _sim(_stats(10.0, 3), _stats())
	for i in 7:
		sim.step()
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 70.0, "attacks land on ticks 1, 4 and 7")


func test_both_pets_exchange_attacks() -> void:
	var sim := _sim(_stats(10.0, 3), _stats(10.0, 5))
	for i in 5:
		sim.step()
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 80.0)
	assert_eq(_pet(sim, BattleEnums.Team.A).current_hp, 90.0)


func test_armor_mitigates_damage() -> void:
	var sim := _sim(_stats(), _stats(10.0, 3, 4.0))
	sim.step()
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 94.0, "10 − 4 armor = 6 damage")


func test_out_of_range_pets_never_attack() -> void:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", _stats())]
	var team_b: Array[PetConfig] = [PetConfig.new("Beta", _stats())]
	var sim := Simulator.new(BattleConfig.new(13, ArenaBounds.new(40.0, 10.0), team_a, team_b))
	for i in 20:
		sim.step()
	var attacks := 0
	for event in sim.events:
		if event is BattleEvents.AttackedEvent:
			attacks += 1
	assert_eq(attacks, 0, "neither team may attack out of range")
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 100.0)


func test_attacked_event_carries_tick_attacker_target_and_damage() -> void:
	var sim := _sim(_stats(), _stats(10.0, 3, 4.0))
	sim.run_to_completion(1)
	var hits := _attacked_on_team(sim, BattleEnums.Team.A)
	assert_eq(hits.size(), 1, "both pets start off cooldown; isolate Alpha")
	var attacked: BattleEvents.AttackedEvent = hits[0]
	assert_eq(attacked.tick, 1)
	assert_eq(attacked.target.team, BattleEnums.Team.B)
	assert_eq(attacked.damage, 6.0)
