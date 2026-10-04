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
const DEFAULT_BUDGET_START := 1.0
const DEFAULT_BUDGET_END := 1.6
const DEFAULT_STABLEMATE_TIER_OFFSET := 0.85

var version: int = CURRENT_VERSION
var stocks: int = DEFAULT_STOCKS
var rounds: int = DEFAULT_ROUNDS
var team_from_round: int = DEFAULT_TEAM_FROM_ROUND
var team_size: int = DEFAULT_TEAM_SIZE
var budget_start: float = DEFAULT_BUDGET_START
var budget_end: float = DEFAULT_BUDGET_END
var stablemate_tier_offset: float = DEFAULT_STABLEMATE_TIER_OFFSET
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
	var parsed = JSON.parse_string(json_text)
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
	var stablemate: Dictionary = dict.get("stablemate", {})
	cfg.stablemate_tier_offset = float(
		stablemate.get("tier_offset", DEFAULT_STABLEMATE_TIER_OFFSET)
	)
	var custom_shapes = dict.get("reward_shapes", null)
	if custom_shapes is Array:
		cfg.reward_shapes = custom_shapes.duplicate(true)
	if not cfg._is_valid():
		return null
	return cfg


func _is_valid() -> bool:
	if stocks < 1:
		return false
	if rounds < 1:
		return false
	if team_from_round < 2 or team_from_round > rounds:
		return false
	if team_size < 1:
		return false
	if budget_end <= budget_start:
		return false
	return true


func get_stocks() -> int:
	return stocks


func get_round_count() -> int:
	return rounds


func get_team_size_for_round(round_index: int) -> int:
	assert(round_index >= 1 and round_index <= rounds)
	return team_size if round_index >= team_from_round else 1


## Ghost stat-budget growth factor: linear ramp from budget_start at round 1
## to budget_end at the final round (spec FR2).
func get_budget_factor(round_index: int) -> float:
	assert(round_index >= 1 and round_index <= rounds)
	if rounds <= 1:
		return budget_start
	var t := float(round_index - 1) / float(rounds - 1)
	return budget_start + (budget_end - budget_start) * t


func get_stablemate_tier_offset() -> float:
	return stablemate_tier_offset


func is_championship_round(round_index: int) -> bool:
	return round_index == rounds


func get_reward_shapes() -> Array:
	return reward_shapes.duplicate(true)
