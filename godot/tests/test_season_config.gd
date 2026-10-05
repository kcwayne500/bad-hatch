extends GdToolsTest
## Tests for SeasonConfig (tournament-season spec FR5): data-driven, versioned
## season tuning. Typed accessors over a JSON dictionary with sane defaults,
## validation failure for invalid values, and file-free (pure) parsing so the
## sim stays engine-independent.


func test_default_config_has_stocks_two_and_seven_rounds() -> void:
	var cfg := SeasonConfig.from_dict({})
	assert_eq(cfg.get_stocks(), 2)
	assert_eq(cfg.get_round_count(), 7)


func test_default_bracket_is_solo_until_round4_team_from_round5() -> void:
	var cfg := SeasonConfig.from_dict({})
	assert_eq(cfg.get_team_size_for_round(1), 1)
	assert_eq(cfg.get_team_size_for_round(4), 1)
	assert_eq(cfg.get_team_size_for_round(5), 2)
	assert_eq(cfg.get_team_size_for_round(7), 2)


func test_default_team_budget_multiplier_is_0_9() -> void:
	assert_almost_eq(SeasonConfig.from_dict({}).get_team_budget_multiplier(), 0.9, 0.0001)


func test_team_budget_multiplier_can_be_overridden() -> void:
	var cfg := SeasonConfig.from_dict({"stat_budget": {"team_multiplier": 0.7}})
	assert_almost_eq(cfg.get_team_budget_multiplier(), 0.7, 0.0001)


func test_team_budget_multiplier_must_be_positive() -> void:
	assert_null(SeasonConfig.from_dict({"stat_budget": {"team_multiplier": 0.0}}))


func test_default_budget_factor_grows_from_0_85_to_1_13() -> void:
	var cfg := SeasonConfig.from_dict({})
	assert_almost_eq(cfg.get_budget_factor(1), 0.85, 0.0001)
	assert_almost_eq(cfg.get_budget_factor(7), 1.13, 0.0001)
	# Monotonic increase across the bracket.
	var prev: float = cfg.get_budget_factor(1)
	for round_index in range(2, 8):
		var factor: float = cfg.get_budget_factor(round_index)
		assert_gt(factor, prev)
		prev = factor


func test_budget_curve_front_loads_pressure_into_the_early_rounds() -> void:
	# power < 1 lifts the early rounds ABOVE the linear ramp: round 3 on the
	# default curve sits well past the do-nothing coin-flip point (~1.0),
	# which is what pushes unraised runs out around rounds 2-3 (AC11).
	var cfg := SeasonConfig.from_dict({})
	assert_gt(cfg.get_budget_factor(2), 0.93, "round 2 must already press")
	assert_gt(cfg.get_budget_factor(3), 1.0, "round 3 must exceed base parity")
	# Power 1.0 restores the plain linear ramp.
	var linear := SeasonConfig.from_dict({"stat_budget": {"power": 1.0}})
	assert_almost_eq(linear.get_budget_factor(2), 0.85 + 0.28 / 6.0, 0.0001)


func test_budget_power_must_be_positive() -> void:
	assert_null(SeasonConfig.from_dict({"stat_budget": {"power": 0.0}}))


func test_explicit_config_overrides_defaults() -> void:
	var cfg := (
		SeasonConfig
		. from_dict(
			{
				"version": 1,
				"stocks": 3,
				"rounds": 5,
				"team_rounds": {"from_round": 4, "team_size": 2},
				"stat_budget": {"start": 0.9, "end": 2.0},
			}
		)
	)
	assert_eq(cfg.get_stocks(), 3)
	assert_eq(cfg.get_round_count(), 5)
	assert_eq(cfg.get_team_size_for_round(3), 1)
	assert_eq(cfg.get_team_size_for_round(4), 2)
	assert_almost_eq(cfg.get_budget_factor(1), 0.9, 0.0001)
	assert_almost_eq(cfg.get_budget_factor(5), 2.0, 0.0001)


func test_stablemate_defaults_and_overrides() -> void:
	var cfg := SeasonConfig.from_dict({})
	assert_almost_eq(cfg.get_stablemate_tier_offset(), 0.85, 0.0001)
	var custom := SeasonConfig.from_dict({"stablemate": {"tier_offset": 0.7}})
	assert_almost_eq(custom.get_stablemate_tier_offset(), 0.7, 0.0001)


func test_reward_shapes_defaults() -> void:
	var cfg := SeasonConfig.from_dict({})
	var shapes: Array = cfg.get_reward_shapes()
	assert_eq(shapes.size(), 3)
	# Option A: 2 units of one food. Option B: 1 + 1 of two foods.
	# Option C: 3 units of one food with a rarer-type twist.
	assert_eq(shapes[0], {"amounts": [2], "rare_twist": false})
	assert_eq(shapes[1], {"amounts": [1, 1], "rare_twist": false})
	assert_eq(shapes[2], {"amounts": [3], "rare_twist": true})


func test_invalid_stocks_fails_validation() -> void:
	assert_null(SeasonConfig.from_dict({"stocks": 0}))


func test_invalid_round_count_fails_validation() -> void:
	assert_null(SeasonConfig.from_dict({"rounds": 0}))


func test_invalid_team_rounds_fails_validation() -> void:
	assert_null(SeasonConfig.from_dict({"team_rounds": {"from_round": 99, "team_size": 2}}))


func test_budget_end_must_exceed_start() -> void:
	assert_null(SeasonConfig.from_dict({"stat_budget": {"start": 1.5, "end": 1.2}}))


func test_from_json_string_parses_versioned_document() -> void:
	var json_text := '{"version": 1, "stocks": 2, "rounds": 7}'
	var cfg := SeasonConfig.from_json_string(json_text)
	assert_eq(cfg.get_stocks(), 2)
	assert_eq(cfg.get_round_count(), 7)


func test_from_json_string_rejects_unknown_version() -> void:
	assert_null(SeasonConfig.from_json_string('{"version": 999, "stocks": 2}'))


func test_is_championship_round() -> void:
	var cfg := SeasonConfig.from_dict({})
	assert_false(cfg.is_championship_round(6))
	assert_true(cfg.is_championship_round(7))


func test_hardened_validation_rejects_unsound_configs() -> void:
	# The sim and draft read config fields directly; unsound values must be
	# rejected at parse time, not crash mid-season (review Medium).
	# A zero start makes round-1 opponents divide by zero in the generator.
	assert_null(SeasonConfig.from_dict({"stat_budget": {"start": 0.0}}))
	# SeasonFlow only fields stablemates for 2-pet teams; a 3-pet round would
	# fight 1v3 with no team multiplier.
	assert_null(SeasonConfig.from_dict({"team_rounds": {"team_size": 3}}))
	# The draft reads shape["rare_twist"] and amounts[i] directly; malformed
	# shapes must be rejected at parse time.
	assert_null(SeasonConfig.from_dict({"reward_shapes": [{"amounts": [2]}]}))
	assert_null(SeasonConfig.from_dict({"reward_shapes": [{"amounts": [], "rare_twist": false}]}))
	assert_null(SeasonConfig.from_dict({"reward_shapes": ["junk"]}))
