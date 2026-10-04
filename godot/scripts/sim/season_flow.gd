class_name SeasonFlow
extends RefCounted
## The tournament season loop (tournament-season spec FR1): a 7-round bracket
## (rounds 1-4 solo 1v1, rounds 5-7 team 2v2) with a stocks system — defeats
## retry the same round and spend one stock; a defeat with no stocks left, or
## any championship-round defeat, ends the run. Winning the final round crowns
## the champion. Pure state + rules, no Godot scene types, so the whole season
## is headless-testable and replay-deterministic.
##
## Opponent/stablemate generation is stubbed here with budget-scaled copies of
## the player's stats; the seeded stat-budget generator replaces it in Phase 2.

const ARENA_WIDTH := 20.0
const ARENA_HEIGHT := 10.0

## Retry seeds must differ from the initial attempt so a loss can never
## deterministically replay itself; spacing keeps rounds/attempt independent.
const _ROUND_SEED_STRIDE := 1000

var raise: RaiseState
var season_seed: int
var config: SeasonConfig
var round_index: int = 1
var stocks: int
var season_over: bool = false
var champion: bool = false
var _attempt: int = 0


func _init(
	raise_value: RaiseState, season_seed_value: int, config_value: SeasonConfig = null
) -> void:
	raise = raise_value
	season_seed = season_seed_value
	config = config_value if config_value != null else SeasonConfig.from_dict({})
	stocks = config.get_stocks()


func is_team_round() -> bool:
	return config.get_team_size_for_round(round_index) > 1


## Deterministic seed for the current round attempt: same season seed and same
## action sequence produce identical battles (spec AC1); a retry after a
## defeat is a new attempt and therefore a new battle.
func battle_seed() -> int:
	return season_seed + round_index * _ROUND_SEED_STRIDE + _attempt


func next_battle() -> BattleConfig:
	if season_over:
		return null
	var team_size := config.get_team_size_for_round(round_index)
	var team_a: Array[PetConfig] = [_player_config()]
	if team_size == 2:
		team_a.append(_stablemate_stub())
	return BattleConfig.new(
		battle_seed(), ArenaBounds.new(ARENA_WIDTH, ARENA_HEIGHT), team_a, _opponent_stub(team_size)
	)


## Records a battle result. Returns true while the player's run survives the
## result (any win — including the crowning championship win — or a defeat
## that spends a stock to retry); false once the run has ended. Callers check
## `season_over` / `champion` after the call to distinguish terminal states.
func report_result(winner: BattleEnums.Team) -> bool:
	if season_over:
		return false
	if winner == BattleEnums.Team.A:
		if config.is_championship_round(round_index):
			champion = true
			season_over = true
			return true
		round_index += 1
		_attempt = 0
		return true
	_attempt += 1
	if config.is_championship_round(round_index) or stocks == 0:
		season_over = true
		return false
	stocks -= 1
	return true


func _player_config() -> PetConfig:
	return PetConfig.new(raise.name, raise.effective_stats())


## Phase 2 replaces these stubs with the seeded stat-budget generator
## (spec FR2/FR3). Stubs scale the player's HP/damage by the round's budget
## factor so battles stay roughly fair while the generator lands.
func _scaled_stats(factor: float) -> PetStats:
	var stats := raise.effective_stats()
	return PetStats.new(
		stats.max_hp * factor,
		stats.attack_damage * factor,
		stats.attack_cooldown_ticks,
		stats.move_speed,
		stats.attack_range,
		stats.armor,
		stats.dodge_chance
	)


func _stablemate_stub() -> PetConfig:
	return PetConfig.new("%s Mate" % raise.name, _scaled_stats(config.get_stablemate_tier_offset()))


func _opponent_stub(count: int) -> Array[PetConfig]:
	var opponents: Array[PetConfig] = []
	for i in range(count):
		opponents.append(
			PetConfig.new(
				"Round %d Challenger %d" % [round_index, i + 1],
				_scaled_stats(config.get_budget_factor(round_index))
			)
		)
	return opponents
