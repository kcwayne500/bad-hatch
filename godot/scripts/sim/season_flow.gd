class_name SeasonFlow
extends RefCounted
## The tournament season loop (tournament-season spec FR1): a 7-round bracket
## (rounds 1-4 solo 1v1, rounds 5-7 team 2v2) with a stocks system — defeats
## retry the same round and spend one stock; a defeat with no stocks left, or
## any championship-round defeat, ends the run. Winning the final round crowns
## the champion. Pure state + rules, no Godot scene types, so the whole season
## is headless-testable and replay-deterministic.
##
## Opponent/stablemate rosters come from OpponentGenerator (spec FR2/FR3),
## seeded per battle attempt so retries face a fresh (but deterministic)
## roster. The stablemate complements the player's temperament; the player's
## personality system will feed the real temperament here later.

const ARENA_WIDTH := 20.0
const ARENA_HEIGHT := 10.0

## Retry seeds must differ from the initial attempt so a loss can never
## deterministically replay itself; spacing keeps rounds/attempt independent.
const _ROUND_SEED_STRIDE := 1000
## Offsets the opponent roster stream from the battle sim stream so the two
## never share rng draws for the same attempt.
const _OPPONENT_SEED_OFFSET := 17
## Offsets the reward-draft stream from the battle/opponent streams.
const _REWARD_SEED_OFFSET := 53

var raise: RaiseState
var season_seed: int
var config: SeasonConfig
var round_index: int = 1
var stocks: int
var season_over: bool = false
var champion: bool = false
## Rounds the player has won this season — the run-end summary reads it.
var rounds_won: int = 0
var _attempt: int = 0
var _reward_pending: bool = false
## The round whose win pends the current reward draft — reward seeds key on
## the round WON, not the round at claim time (review fix: back-to-back wins
## without an intervening claim must not reuse one seed for two prizes).
var _reward_round: int = 0


func _init(
	raise_value: RaiseState, season_seed_value: int, config_value: SeasonConfig = null
) -> void:
	raise = raise_value
	season_seed = season_seed_value
	config = config_value if config_value != null else SeasonConfig.from_dict({})
	stocks = config.get_stocks()


## True when the current round fields two pets per side (2v2 team rounds).
func is_team_round() -> bool:
	return config.get_team_size_for_round(round_index) > 1


## Deterministic seed for the current round attempt: same season seed and same
## action sequence produce identical battles (spec AC1); a retry after a
## defeat is a new attempt and therefore a new battle.
func battle_seed() -> int:
	return season_seed + round_index * _ROUND_SEED_STRIDE + _attempt


## Build the next battle (null once the season has ended). Opponents ramp
## from the pet's BASE juvenile stats, not its effective stats: anchoring to
## effective stats would scale enemies up with every training session and
## evolution, making raising mathematically irrelevant. Anchored to base, the
## ramp models a "week-N pet of a real player" (product.md) and raising
## becomes the strategic edge. The stablemate stays relative to effective
## stats — an ally keeps pace.
func next_battle() -> BattleConfig:
	if season_over:
		return null
	var team_size := config.get_team_size_for_round(round_index)
	var player_stats := raise.effective_stats()
	var anchor_stats := raise.base_stats()
	var rng := SeededRng.new(battle_seed() + _OPPONENT_SEED_OFFSET)
	var team_a: Array[PetConfig] = [_player_config()]
	# Team rounds focus-fire: opponents get the ramp factor scaled down by the
	# configured team multiplier so 2v2 parity stays beatable (AC11 tuning).
	var factor := config.get_budget_factor(round_index)
	if team_size == 2:
		factor *= config.get_team_budget_multiplier()
		team_a.append(
			OpponentGenerator.generate_stablemate(
				rng, player_stats, BattleEnums.Temperament.BOLD, config, "%s Mate" % raise.name
			)
		)
	return BattleConfig.new(
		battle_seed(),
		ArenaBounds.new(ARENA_WIDTH, ARENA_HEIGHT),
		team_a,
		OpponentGenerator.generate_opponents(rng, round_index, anchor_stats, config, factor)
	)


## Records a battle result. Returns true while the player's run survives the
## result (any win — including the crowning championship win — or a defeat
## that spends a stock to retry); false once the run has ended. Callers check
## `season_over` / `champion` after the call to distinguish terminal states.
func report_result(winner: BattleEnums.Team) -> bool:
	if season_over:
		return false
	if winner == BattleEnums.Team.A:
		rounds_won += 1
		_reward_pending = true
		_reward_round = round_index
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


## True when a won round is owed a reward the player has not claimed yet.
func can_claim_reward() -> bool:
	return _reward_pending


## The deterministic draft options for the pending reward (spec FR6).
## Stable until claimed; derived from the season seed and the round that was
## WON (not the round at claim time, which advances past wins). Options also
## depend on the live food inventory (the rare-twist shape reads stock).
func reward_options() -> Array:
	var rng := SeededRng.new(season_seed + _reward_round * _ROUND_SEED_STRIDE + _REWARD_SEED_OFFSET)
	return RewardDraft.generate(rng, config, raise.food_inventory)


## Claims the option at `option_index` (one-shot). Returns false when no
## reward is pending or the index is out of range; the draft is not consumed.
func claim_reward(option_index: int) -> bool:
	if not _reward_pending:
		return false
	var options := reward_options()
	if option_index < 0 or option_index >= options.size():
		return false
	RewardDraft.apply(options[option_index], raise.food_inventory)
	_reward_pending = false
	return true
