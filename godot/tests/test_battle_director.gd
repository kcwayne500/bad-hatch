extends GdToolsTest
## Ported from BattlePets.Sim.Tests/BattleDirectorTests.cs (slice Phase 4).
## BattleDirector maps the tick-ordered event stream into presentation
## commands: animation triggers, HP updates and log lines. The view consumes
## commands only — no battle logic crosses the boundary.


func _stats(attack_damage: float = 10.0) -> PetStats:
	return PetStats.new(100.0, attack_damage, 15, 1.0, 0.5, 0.0, 0.0)


func _mapped_commands() -> Array:
	var team_a: Array[PetConfig] = [PetConfig.new("Nugget", _stats(12.0))]
	var team_b: Array[PetConfig] = [PetConfig.new("Biscuit", _stats())]
	var config := BattleConfig.new(99, ArenaBounds.new(20.0, 10.0), team_a, team_b)
	var sim := Simulator.new(config)
	var terminated := false
	for i in 10000:
		sim.step()
		var ended := 0
		for event in sim.events:
			if is_instance_of(event, BattleEvents.BattleEndedEvent):
				ended += 1
		if ended > 0:
			terminated = true
			break
	assert_true(terminated, "battle did not terminate")
	return BattleDirector.map(sim.events)


func _has_anim(commands: Array, anim: String) -> bool:
	for command in commands:
		var play := command as BattleDirector.PlayAnimCommand
		if play != null and play.anim == anim:
			return true
	return false


func test_map_produces_walk_commands_for_movement() -> void:
	assert_true(_has_anim(_mapped_commands(), "walk"))


func test_map_produces_attack_commands_for_attacker() -> void:
	assert_true(_has_anim(_mapped_commands(), "attack"))


func test_map_hp_commands_track_damage() -> void:
	var hp_commands: Array = []
	for command in _mapped_commands():
		var hp := command as BattleDirector.HpCommand
		if hp != null:
			hp_commands.append(hp)
	assert_gt(hp_commands.size(), 0)
	var damaged := false
	for command in hp_commands:
		if command.hp < command.max_hp:
			damaged = true
	assert_true(damaged)


func test_map_ko_produces_ko_anim_and_zero_hp() -> void:
	var commands := _mapped_commands()
	assert_true(_has_anim(commands, "ko"))
	var zero_hp := false
	for command in commands:
		var hp := command as BattleDirector.HpCommand
		if hp != null and hp.hp == 0.0:
			zero_hp = true
	assert_true(zero_hp)


func test_map_end_carries_winner_and_log() -> void:
	var commands := _mapped_commands()
	var ends: Array = []
	for command in commands:
		if is_instance_of(command, BattleDirector.BattleEndCommand):
			ends.append(command)
	assert_eq(ends.size(), 1)
	assert_eq(ends[0].winner, BattleEnums.Team.A)
	var has_log := false
	for command in commands:
		if is_instance_of(command, BattleDirector.LogCommand):
			has_log = true
	assert_true(has_log)
