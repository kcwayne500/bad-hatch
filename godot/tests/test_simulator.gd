extends GdToolsTest
## Ported from BattlePets.Sim.Tests/SimulatorTests.cs: tick accounting and the
## tick-cap draw contract. Nothing else asserts the tick counter, so this is the
## only guard against an off-by-one in step().


func _empty_config() -> BattleConfig:
	var empty: Array[PetConfig] = []
	return BattleConfig.new(7, ArenaBounds.new(20.0, 10.0), empty, empty.duplicate())


func test_new_simulator_starts_at_tick_zero():
	var sim := Simulator.new(_empty_config())
	assert_eq(sim.tick, 0)


func test_step_advances_exactly_one_tick():
	var sim := Simulator.new(_empty_config())
	sim.step()
	assert_eq(sim.tick, 1)


func test_run_to_completion_stops_at_the_limit_and_reports_a_draw():
	var sim := Simulator.new(_empty_config())
	var result := sim.run_to_completion(300)
	assert_eq(sim.tick, 300)
	assert_eq(result.ticks_elapsed, 300)
	assert_null(result.winner)
