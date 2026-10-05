class_name SeasonConfig
extends RefCounted
## Data-driven, versioned tuning for the tournament season (tournament-season
## spec FR5): bracket shape, stocks, ghost stat-budget curve, stablemate tier
## offset, and reward draft shapes. Pure data holder + typed accessors; no
## scene-tree dependencies so it stays headless-testable.
##
## Invalid documents parse to `null` silently (no push_error) so expected
## validation failures keep the test runner's engine-error gate green.

const CURRENT_VERSION := 1

const DEFAULT_STOCKS := 2
const DEFAULT_ROUNDS := 7
const DEFAULT_TEAM_FROM_ROUND := 5
const DEFAULT_TEAM_SIZE := 2
const DEFAULT_BUDGET_START := 0.85
## Early-pressure curve: the budget rises fast after round 1 (t^0.4) so a
## pet that never raises starts losing around rounds 2-3 (do-nothing
## champion rate ~10-20% over 150-season batches), while a raised pet
## (training + diet evolution) rides above the knee — the anchor is BASE
## stats, so raising is a real edge (spec FR2 amendment; AC11).
const DEFAULT_BUDGET_END := 1.13
## Exponent of the budget ramp: < 1 front-loads pressure into the early
## rounds, 1.0 restores the plain linear ramp.
const DEFAULT_BUDGET_POWER := 0.4
## Per-pet budget multiplier for team rounds (2v2): two opponents at factor f
## focus-fire a single target, so parity-per-pet plays far harder than a solo
## fight at the same factor. Empirically tuned via the season batch CLI so
## team rounds land in the hard-but-fair band (AC11).
const DEFAULT_TEAM_BUDGET_MULTIPLIER := 0.9
const DEFAULT_STABLEMATE_TIER_OFFSET := 0.85

var version: int = CURRENT_VERSION
var stocks: int = DEFAULT_STOCKS
var rounds: int = DEFAULT_ROUNDS
var team_from_round: int = DEFAULT_TEAM_FROM_ROUND
var team_size: int = DEFAULT_TEAM_SIZE
var budget_start: float = DEFAULT_BUDGET_START
var budget_end: float = DEFAULT_BUDGET_END
var budget_power: float = DEFAULT_BUDGET_POWER
var stablemate_tier_offset: float = DEFAULT_STABLEMATE_TIER_OFFSET
var team_budget_multiplier: float = DEFAULT_TEAM_BUDGET_MULTIPLIER
var reward_shapes: Array = []


func _init() -> void:
	reward_shapes = _default_reward_shapes()


static func _default_reward_shapes() -> Array:
	# Spec FR6: A: 2x one food. B: 1+1 of two foods. C: 3x one food, rarer type.
	return [
		{"amounts": [2], "rare_twist": false},
		{"amounts": [1, 1], "rare_twist": false},
		{"amounts": [3], "rare_twist": true},
	]


static func from_json_string(json_text: String) -> SeasonConfig:
	var parsed: Variant = JSON.parse_string(json_text)
	if not parsed is Dictionary:
		return null
	return from_dict(parsed)


static func from_dict(dict: Dictionary) -> SeasonConfig:
	var cfg := SeasonConfig.new()
	cfg.version = int(dict.get("version", CURRENT_VERSION))
	if cfg.version != CURRENT_VERSION:
		return null
	cfg.stocks = int(dict.get("stocks", DEFAULT_STOCKS))
	cfg.rounds = int(dict.get("rounds", DEFAULT_ROUNDS))
	var team_rounds: Dictionary = dict.get("team_rounds", {})
	cfg.team_from_round = int(team_rounds.get("from_round", DEFAULT_TEAM_FROM_ROUND))
	cfg.team_size = int(team_rounds.get("team_size", DEFAULT_TEAM_SIZE))
	var budget: Dictionary = dict.get("stat_budget", {})
	cfg.budget_start = float(budget.get("start", DEFAULT_BUDGET_START))
	cfg.budget_end = float(budget.get("end", DEFAULT_BUDGET_END))
	cfg.team_budget_multiplier = float(
		budget.get("team_multiplier", DEFAULT_TEAM_BUDGET_MULTIPLIER)
	)
	cfg.budget_power = float(budget.get("power", DEFAULT_BUDGET_POWER))
	var stablemate: Dictionary = dict.get("stablemate", {})
	cfg.stablemate_tier_offset = float(
		stablemate.get("tier_offset", DEFAULT_STABLEMATE_TIER_OFFSET)
	)
	var custom_shapes: Variant = dict.get("reward_shapes", null)
	if custom_shapes is Array:
		cfg.reward_shapes = custom_shapes.duplicate(true)
	if not cfg._is_valid():
		return null
	return cfg


## Every field the sim/draft read directly must be sane at parse time —
## invalid documents parse to null silently (no push_error) so expected
## validation failures keep the test runner's engine-error gate green.
func _is_valid() -> bool:
	return (
		stocks >= 1
		and rounds >= 1
		and team_from_round >= 2
		and team_from_round <= rounds
		and team_size >= 1
		and team_size <= 2
		and budget_start > 0.0
		and budget_end > budget_start
		and budget_power > 0.0
		and team_budget_multiplier > 0.0
		and _shapes_valid()
	)


## Each reward shape must be a Dictionary with a non-empty "amounts" array
## and a boolean "rare_twist" — the draft indexes both directly, so a
## malformed shape would crash a won round mid-season. Validates the
## configured shapes (which default to the FR6 trio).
func _shapes_valid() -> bool:
	if reward_shapes.is_empty():
		return false
	for shape in reward_shapes:
		if not _shape_valid(shape):
			return false
	return true


static func _shape_valid(shape: Variant) -> bool:
	if not shape is Dictionary:
		return false
	var amounts: Variant = shape.get("amounts", null)
	if not amounts is Array or (amounts as Array).is_empty():
		return false
	return shape.get("rare_twist", null) is bool


func get_stocks() -> int:
	return stocks


func get_round_count() -> int:
	return rounds


func get_team_size_for_round(round_index: int) -> int:
	assert(round_index >= 1 and round_index <= rounds)
	return team_size if round_index >= team_from_round else 1


## Ghost stat-budget growth factor for `round_index`: rises from budget_start
## at round 1 toward budget_end at the final round along the early-pressure
## curve `start + (end - start) * pow(t, budget_power)` (power < 1 front-loads
## pressure; power 1.0 restores the plain linear ramp).
## to budget_end at the final round (spec FR2).
func get_budget_factor(round_index: int) -> float:
	assert(round_index >= 1 and round_index <= rounds)
	if rounds <= 1:
		return budget_start
	var t := float(round_index - 1) / float(rounds - 1)
	# Early-pressure curve (t^power, power < 1): the budget rises fast after
	# round 1 so a pet that never raises starts losing around rounds 2-3,
	# while a raised pet stays ahead of the knee (spec FR2 amendment).
	return budget_start + (budget_end - budget_start) * pow(t, budget_power)


func get_stablemate_tier_offset() -> float:
	return stablemate_tier_offset


## Per-pet budget multiplier for team rounds (2v2), tuned so focus-fire
## dynamics land team fights in the hard-but-fair band (AC11).
func get_team_budget_multiplier() -> float:
	return team_budget_multiplier


## Exponent of the budget ramp (< 1 front-loads pressure, see
## DEFAULT_BUDGET_END's docstring).
func get_budget_power() -> float:
	return budget_power


func is_championship_round(round_index: int) -> bool:
	return round_index == rounds


func get_reward_shapes() -> Array:
	return reward_shapes.duplicate(true)
