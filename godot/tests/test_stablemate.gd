extends GdToolsTest
## Sim-level integration for 2v2 team fights (tournament-season spec FR3/AC4):
## a SeasonFlow team round must produce a BattleConfig with four combatants,
## the simulator must resolve it to a winner, the roster must include the
## stablemate, and the transcript must be replay-deterministic.


func _season_flow() -> SeasonFlow:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	flow.round_index = 5
	return flow


func _run_to_end(config: BattleConfig) -> Simulator:
	var sim := Simulator.new(config)
	sim.run_to_completion(10000)
	return sim


func _end_command(events: Array):
	for event in BattleDirector.map(events):
		if event is BattleDirector.BattleEndCommand:
			return event
	return null


func _distinct_pet_ids(events: Array) -> int:
	var ids := {}
	for event in BattleDirector.map(events):
		if event is BattleDirector.HpCommand:
			ids[event.pet] = true
	return ids.size()


func test_team_round_simulates_four_combatants_to_a_winner() -> void:
	var battle: BattleConfig = _season_flow().next_battle()
	assert_eq(battle.team_a.size(), 2)
	assert_eq(battle.team_b.size(), 2)
	var sim := _run_to_end(battle)
	var end = _end_command(sim.events)
	assert_not_null(end)
	assert_ne(end.winner, null)
	assert_eq(_distinct_pet_ids(sim.events), 4)


func test_stablemate_joins_the_players_team() -> void:
	var battle: BattleConfig = _season_flow().next_battle()
	assert_eq(battle.team_a[0].name, "Rusty")
	assert_eq(battle.team_a[1].name, "Rusty Mate")


func _repr(command) -> String:
	if command is BattleDirector.PlayAnimCommand:
		return "PlayAnim:%d:%d:%s" % [command.tick, command.pet, command.anim]
	if command is BattleDirector.HpCommand:
		return "Hp:%d:%d:%s:%s" % [command.tick, command.pet, command.hp, command.max_hp]
	if command is BattleDirector.LogCommand:
		return "Log:%d:%s" % [command.tick, command.message]
	if command is BattleDirector.BattleEndCommand:
		var winner_key: String = "null"
		if command.winner != null:
			winner_key = str(BattleEnums.Team.find_key(command.winner))
		return "BattleEnd:%d:%s" % [command.tick, winner_key]
	return "Unknown:%d" % command.tick


func test_2v2_transcript_is_deterministic() -> void:
	var battle: BattleConfig = _season_flow().next_battle()
	var first := _run_to_end(battle).events
	var second := _run_to_end(battle).events
	assert_eq(first.size(), second.size())
	var first_reprs := _reprs(BattleDirector.map(first))
	var second_reprs := _reprs(BattleDirector.map(second))
	for i in first_reprs.size():
		assert_eq(first_reprs[i], second_reprs[i])


func _reprs(commands: Array) -> Array[String]:
	var out: Array[String] = []
	for command in commands:
		out.append(_repr(command))
	return out


func test_2v2_resolves_within_the_tick_budget() -> void:
	var battle: BattleConfig = _season_flow().next_battle()
	var sim := _run_to_end(battle)
	assert_not_null(_end_command(sim.events))
