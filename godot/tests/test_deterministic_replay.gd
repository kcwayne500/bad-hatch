extends GdToolsTest
## Ported from DeterministicReplayTests.cs: the same seed must produce an
## identical battle transcript (slice acceptance criterion 2). Commands are
## compared field-by-field via a repr string (GDScript records have no
## structural equality like C# records).


func _run(config: BattleConfig) -> Simulator:
	var sim := Simulator.new(config)
	sim.run_to_completion(10000)
	return sim


func _command_repr(command) -> String:
	if command is BattleDirector.PlayAnimCommand:
		return "PlayAnim:%d:%d:%s" % [command.tick, command.pet, command.anim]
	if command is BattleDirector.HpCommand:
		return "Hp:%d:%d:%s:%s" % [command.tick, command.pet, command.hp, command.max_hp]
	if command is BattleDirector.LogCommand:
		return "Log:%d:%s" % [command.tick, command.message]
	if command is BattleDirector.MoveCommand:
		return "Move:%d:%d:%s" % [command.tick, command.pet, command.pos]
	if command is BattleDirector.BattleEndCommand:
		var winner_key: String = "null"
		if command.winner != null:
			winner_key = str(BattleEnums.Team.find_key(command.winner))
		return "BattleEnd:%d:%s" % [command.tick, winner_key]
	# fail() aborts the test; the empty string is never used.
	fail("Unhandled command in replay fingerprint: %s" % command.get_class())
	return ""


func _reprs(commands: Array) -> Array[String]:
	var out: Array[String] = []
	for command in commands:
		out.append(_command_repr(command))
	return out


func test_same_seed_produces_identical_transcripts():
	var team_a: Array[PetConfig] = [
		PetConfig.new("Rusty", PetStats.new(100.0, 35.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Champion", PetStats.new(140.0, 13.0, 14, 1.2, 0.5, 1.0, 0.05))
	]
	var config := BattleConfig.new(20261002, ArenaBounds.new(20.0, 10.0), team_a, team_b)
	var first := BattleDirector.map(_run(config).events)
	var second := BattleDirector.map(_run(config).events)
	assert_eq(first.size(), second.size())
	var first_reprs := _reprs(first)
	var second_reprs := _reprs(second)
	for i in first_reprs.size():
		assert_eq(first_reprs[i], second_reprs[i])
