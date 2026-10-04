extends GdToolsTest
## Tests for OpponentGenerator (tournament-season spec FR2/FR3): opponents are
## seeded from the player's effective stats through a per-round stat budget,
## so difficulty scales with the roster and AI filler stays invisible.
## Same season seed must always reproduce the same opponent roster.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _rng(seed_value: int) -> SeededRng:
	return SeededRng.new(seed_value)


func _config() -> SeasonConfig:
	return SeasonConfig.from_dict({})


func _opponents(seed_value: int, round_index: int) -> Array[PetConfig]:
	return OpponentGenerator.generate_opponents(
		_rng(seed_value), round_index, _base_stats(), _config()
	)


func test_same_seed_reproduces_identical_opponents() -> void:
	var a := _opponents(4242, 3)
	var b := _opponents(4242, 3)
	assert_eq(a.size(), 1)
	assert_eq(b.size(), 1)
	assert_eq(a[0].stats.max_hp, b[0].stats.max_hp)
	assert_eq(a[0].stats.attack_damage, b[0].stats.attack_damage)
	assert_eq(a[0].temperament, b[0].temperament)
	assert_eq(a[0].archetype, b[0].archetype)
	assert_eq(a[0].name, b[0].name)


func test_different_seed_produces_different_opponents() -> void:
	var a := _opponents(4242, 3)
	var b := _opponents(4243, 3)
	assert_ne(a[0].stats.max_hp, b[0].stats.max_hp)


func test_round1_opponent_stats_stay_inside_budget_jitter() -> void:
	# Budget factor 1.0 at round 1: opponent stats are the player's stats
	# scaled by the factor with +/-10% seeded jitter.
	var opponents := _opponents(7, 1)
	var factor: float = _config().get_budget_factor(1)
	var expected_hp: float = _base_stats().max_hp * factor
	assert_between(opponents[0].stats.max_hp, expected_hp * 0.9, expected_hp * 1.1)
	assert_between(opponents[0].stats.attack_damage, 10.0 * factor * 0.9, 10.0 * factor * 1.1)


func test_later_round_opponent_is_stricter_than_round1() -> void:
	var round1 := _opponents(9, 1)
	var round5 := _opponents(9, 5)
	assert_gt(round5[0].stats.max_hp, round1[0].stats.max_hp)
	assert_gt(round5[0].stats.attack_damage, round1[0].stats.attack_damage)


func test_team_round_generates_two_opponents() -> void:
	var opponents := _opponents(11, 5)
	assert_eq(opponents.size(), 2)


func test_opponent_temperament_is_a_valid_enum_value() -> void:
	var temperament: int = _opponents(13, 2)[0].temperament
	assert_gte(temperament, BattleEnums.Temperament.TIMID)
	assert_lte(temperament, BattleEnums.Temperament.CLEVER)


func test_opponent_archetype_is_a_valid_enum_value() -> void:
	var archetype: int = _opponents(13, 2)[0].archetype
	assert_true(
		archetype == BattleEnums.Archetype.MELEE or archetype == BattleEnums.Archetype.RANGED
	)


func test_opponent_names_include_round_and_slot() -> void:
	var opponents := _opponents(17, 5)
	assert_has(opponents[0].name, "5")
	assert_has(opponents[1].name, "5")


func test_stablemate_stats_are_below_player_tier() -> void:
	var mate := OpponentGenerator.generate_stablemate(
		_rng(21), _base_stats(), BattleEnums.Temperament.BOLD, _config()
	)
	var offset: float = _config().get_stablemate_tier_offset()
	var expected_hp: float = _base_stats().max_hp * offset
	assert_between(mate.stats.max_hp, expected_hp * 0.9, expected_hp * 1.1)
	assert_lt(mate.stats.max_hp, _base_stats().max_hp)


func test_stablemate_temperament_complements_the_players() -> void:
	var mate := OpponentGenerator.generate_stablemate(
		_rng(23), _base_stats(), BattleEnums.Temperament.TIMID, _config()
	)
	assert_ne(mate.temperament, BattleEnums.Temperament.TIMID)
	var mate_two := OpponentGenerator.generate_stablemate(
		_rng(23), _base_stats(), BattleEnums.Temperament.TIMID, _config()
	)
	assert_eq(mate.temperament, mate_two.temperament)


func test_stablemate_is_deterministic_per_seed() -> void:
	var a := OpponentGenerator.generate_stablemate(
		_rng(31), _base_stats(), BattleEnums.Temperament.CALM, _config()
	)
	var b := OpponentGenerator.generate_stablemate(
		_rng(31), _base_stats(), BattleEnums.Temperament.CALM, _config()
	)
	assert_eq(a.stats.max_hp, b.stats.max_hp)
	assert_eq(a.temperament, b.temperament)
