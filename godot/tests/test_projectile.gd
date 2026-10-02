extends GdToolsTest
## Ported from BattlePets.Sim.Tests/ProjectileTests.cs (spec FR3/FR4). Ranged
## pets spawn homing projectiles instead of hitting instantly: damage is
## locked at spawn (dodge rolled then), the projectile travels a
## deterministic number of ticks (ceil(distance / 5 units per tick)) and
## hits on arrival unless the target already died mid-flight.


func _ranged(attack_damage: float = 10.0, cooldown: int = 3, dodge: float = 0.0) -> PetStats:
	return PetStats.new(100.0, attack_damage, cooldown, 0.0, 10.0, 0.0, dodge)


func _sim(a: PetStats, b: PetStats) -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", a, BattleEnums.Archetype.RANGED)]
	var team_b: Array[PetConfig] = [PetConfig.new("Beta", b)]
	return Simulator.new(BattleConfig.new(17, ArenaBounds.new(20.0, 10.0), team_a, team_b))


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


func test_ranged_attack_spawns_projectile_no_instant_damage() -> void:
	var sim := _sim(_ranged(), _ranged())
	sim.step()
	assert_eq(_count_event_type(sim, BattleEvents.ProjectileSpawnedEvent), 1)
	# Distance 10 / speed 5 = 2 travel ticks: the hit has not landed yet.
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 100.0)


func test_projectile_travels_deterministically_then_hits() -> void:
	var sim := _sim(_ranged(), _ranged())
	# Spawn on tick 1, travel 2 ticks, hit on tick 3.
	for i in 3:
		sim.step()
	assert_eq(_pet(sim, BattleEnums.Team.B).current_hp, 90.0)
	var hit: BattleEvents.ProjectileHitEvent = _single_event(sim, BattleEvents.ProjectileHitEvent)
	assert_eq(hit.tick, 3)


func test_projectile_spawn_carries_arrival_tick() -> void:
	var sim := _sim(_ranged(), _ranged())
	sim.run_to_completion(1)
	var spawn: BattleEvents.ProjectileSpawnedEvent = _single_event(
		sim, BattleEvents.ProjectileSpawnedEvent
	)
	assert_eq(spawn.tick, 1)
	assert_eq(spawn.arrival_tick, 3)
	assert_eq(spawn.damage, 10.0)


func test_projectile_fizzles_if_target_dies_mid_flight() -> void:
	var sim := _sim(_ranged(), _ranged(10.0, 3))
	var beta := _pet(sim, BattleEnums.Team.B)
	beta.current_hp = 1.0
	# Beta dies from an earlier source before the projectile arrives;
	# simulate by zeroing HP directly after the spawn tick.
	sim.step()
	beta.current_hp = 0.0
	for i in 3:
		sim.step()
	assert_eq(_count_event_type(sim, BattleEvents.ProjectileHitEvent), 0)
