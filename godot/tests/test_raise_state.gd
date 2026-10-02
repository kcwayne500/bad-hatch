extends GdToolsTest
## Ported from BattlePets.Sim.Tests/RaiseStateTests.cs (spec FR1): hunger /
## energy meters, feed restores, train boosts a battle stat and costs energy,
## day advances on actions.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_rusty() -> RaiseState:
	return RaiseState.new(_base_stats(), "Rusty")


func test_new_state_starts_at_day1_with_baseline_meters() -> void:
	var raise := _new_rusty()
	assert_eq(raise.day, 1)
	assert_eq(raise.hunger, 70.0)
	assert_eq(raise.energy, 100.0)
	assert_eq(raise.bonus_power, 0)
	assert_eq(raise.name, "Rusty")


func test_feed_restores_hunger() -> void:
	var raise := _new_rusty()
	var fed: bool = raise.feed()
	assert_true(fed)
	assert_eq(raise.hunger, 100.0)  # 70 + 30


func test_feed_advances_day() -> void:
	var raise := _new_rusty()
	raise.feed()
	assert_eq(raise.day, 2)


func test_feed_at_full_hunger_is_no_op() -> void:
	var raise := _new_rusty()
	raise.feed()  # hunger full now
	var fed_again: bool = raise.feed()
	assert_false(fed_again)
	assert_eq(raise.hunger, 100.0)
	assert_eq(raise.day, 2)  # day unchanged by no-op


func test_train_costs_energy_and_boosts_power() -> void:
	var raise := _new_rusty()
	var trained: bool = raise.train()
	assert_true(trained)
	assert_eq(raise.energy, 80.0)
	assert_eq(raise.bonus_power, 5)


func test_train_advances_day() -> void:
	var raise := _new_rusty()
	raise.train()
	assert_eq(raise.day, 2)


func test_train_with_insufficient_energy_is_no_op() -> void:
	var raise := _new_rusty()
	# Drain energy: 5 trains leave 0.
	for i in 5:
		raise.train()
	var day: int = raise.day
	var power: int = raise.bonus_power
	var trained: bool = raise.train()
	assert_false(trained)
	assert_eq(raise.energy, 0.0)
	assert_eq(raise.bonus_power, power)
	assert_eq(raise.day, day)  # day unchanged by no-op


func test_effective_stats_includes_power_bonus_in_attack_damage() -> void:
	var raise := _new_rusty()
	raise.train()
	var stats: PetStats = raise.effective_stats()
	assert_eq(stats.attack_damage, _base_stats().attack_damage + raise.bonus_power)
	assert_eq(stats.max_hp, _base_stats().max_hp)  # untouched
