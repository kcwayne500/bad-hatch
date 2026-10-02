extends GdToolsTest
## Ported from AcceptanceTests.cs: temperament changes must measurably alter
## the event stream (the contract the raising system plugs into), while any
## other unchanged config stays individually stable.


func _config(temperament: int) -> BattleConfig:
	# PetStats is a mutable RefCounted handed out by reference, so each side
	# gets its own copy — C# records were value types.
	#
	# GDScript has no named arguments (unlike the C# `Temperament: temperament`),
	# so archetype, stance and temperament must all be passed positionally.
	var team_a: Array[PetConfig] = [
		PetConfig.new(
			"Alpha",
			PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0),
			BattleEnums.Archetype.MELEE,
			BattleEnums.Stance.NEUTRAL,
			temperament
		)
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	return BattleConfig.new(7, ArenaBounds.new(20.0, 10.0), team_a, team_b)


## Event stream fingerprint: (tick, event type name) pairs, C# type names.
func _event_type_name(event) -> String:
	var checks := [
		[event is BattleEvents.SpawnedEvent, "SpawnedEvent"],
		[event is BattleEvents.MovedEvent, "MovedEvent"],
		[event is BattleEvents.AttackedEvent, "AttackedEvent"],
		[event is BattleEvents.ProjectileSpawnedEvent, "ProjectileSpawnedEvent"],
		[event is BattleEvents.ProjectileHitEvent, "ProjectileHitEvent"],
		[event is BattleEvents.DodgedEvent, "DodgedEvent"],
		[event is BattleEvents.KoedEvent, "KoedEvent"],
		[event is BattleEvents.BattleEndedEvent, "BattleEndedEvent"],
	]
	for check in checks:
		if check[0]:
			return check[1]
	# fail() aborts the test; the empty string is never used.
	fail("Unhandled event type in fingerprint: %s" % event.get_class())
	return ""


func _fingerprint(sim: Simulator) -> String:
	var parts: Array[String] = []
	for event in sim.events:
		parts.append("%d:%s" % [event.tick, _event_type_name(event)])
	return ";".join(parts)


func test_same_config_different_temperament_produces_different_event_streams():
	var bold := Simulator.new(_config(BattleEnums.Temperament.BOLD))
	var timid := Simulator.new(_config(BattleEnums.Temperament.TIMID))
	bold.run_to_completion(300)
	timid.run_to_completion(300)
	assert_ne(_fingerprint(bold), _fingerprint(timid))


func test_same_config_temperament_only_variable_streams_individually_stable():
	var a1 := Simulator.new(_config(BattleEnums.Temperament.TIMID))
	var a2 := Simulator.new(_config(BattleEnums.Temperament.TIMID))
	a1.run_to_completion(300)
	a2.run_to_completion(300)
	assert_eq(_fingerprint(a1), _fingerprint(a2))
