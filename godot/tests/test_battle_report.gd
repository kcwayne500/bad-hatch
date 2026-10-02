extends GdToolsTest
## Ported from BattlePets.Sim.Tests/BattleReportTests.cs (spec FR4).
## Readable single-battle report rendered from the event stream.


func _stats(
	max_hp: float = 100.0,
	attack_damage: float = 10.0,
	cooldown: int = 15,
	speed: float = 0.0,
	attack_range: float = 10.0
) -> PetStats:
	return PetStats.new(max_hp, attack_damage, cooldown, speed, attack_range, 0.0, 0.0)


## Alpha one-shots Beta on tick 1 (both cooldown-ready).
func _lethal_sim() -> Simulator:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", _stats(100.0, 100.0))]
	var team_b: Array[PetConfig] = [PetConfig.new("Biscuit", _stats())]
	return Simulator.new(BattleConfig.new(23, ArenaBounds.new(20.0, 10.0), team_a, team_b))


func _draw_sim() -> Simulator:
	var empty: Array[PetConfig] = []
	return Simulator.new(BattleConfig.new(1, ArenaBounds.new(20.0, 10.0), empty, empty.duplicate()))


func test_render_reports_winning_team_and_ticks() -> void:
	var sim := _lethal_sim()
	var result := sim.run_to_completion(100)
	var report := BattleReport.render(result, sim.events)
	assert_true(report.contains("Winner: Team A"))
	assert_true(report.contains("Ticks: 1"))


func test_render_reports_draw_at_tick_cap() -> void:
	var sim := _draw_sim()
	var result := sim.run_to_completion(10)
	var report := BattleReport.render(result, sim.events)
	assert_true(report.contains("Draw"))
	assert_true(report.contains("Ticks: 10"))


func test_render_lists_koed_pets() -> void:
	var sim := _lethal_sim()
	var result := sim.run_to_completion(100)
	var report := BattleReport.render(result, sim.events)
	assert_true(report.contains("Biscuit"))
	assert_true(report.contains("KO"))
