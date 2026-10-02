class_name SliceFlow
extends RefCounted
## Playable-slice game flow (spec FR2/FR5), ported from SliceFlow.cs: a
## 3-battle ladder for a single raised pet. The player's battle config always
## uses RaiseState's effective stats, so feeding/training between battles is
## visible in combat. A win advances; a defeat retries the same rung; three
## wins complete the slice. Pure state + rules, no Godot scene types.

const BASE_SEED := 20261002

## Food units granted by a round reward (spec FR2).
const REWARD_FOOD_AMOUNT := 2

## Nibbles (hamster) -> Frost (fox variant) -> Champion.
static var ladder: Array[LadderOpponent] = [
	LadderOpponent.new("Nibbles", PetStats.new(80.0, 8.0, 15, 1.0, 0.5, 0.0, 0.0)),
	LadderOpponent.new("Frost", PetStats.new(110.0, 10.0, 15, 1.1, 0.5, 0.0, 0.0)),
	LadderOpponent.new("Champion", PetStats.new(140.0, 13.0, 14, 1.2, 0.5, 1.0, 0.05)),
]

var raise: RaiseState
var battle_index: int = 0
var slice_complete: bool = false
var opponent_name: String:
	get:
		return ladder[battle_index].name
## True when a won round is owed a food restock the player has not spent yet.
var _reward_pending: bool = false
var _base_stats: PetStats


func _init(
	base_stats: PetStats,
	pet_name: String = "Rusty",
	species: PetConfig.Species = PetConfig.Species.FOX
) -> void:
	_base_stats = base_stats
	raise = RaiseState.new(base_stats, pet_name, species)


## Deterministic battle config for the current rung. The seed is derived
## from the rung so every battle is a stable replay.
func next_battle() -> BattleConfig:
	var opponent := ladder[battle_index]
	var team_a: Array[PetConfig] = [PetConfig.new(raise.name, raise.effective_stats())]
	var team_b: Array[PetConfig] = [PetConfig.new(opponent.name, opponent.stats)]
	return BattleConfig.new(BASE_SEED + battle_index, ArenaBounds.new(20.0, 10.0), team_a, team_b)


## Feed the battle outcome back. Returns true when the win advanced the
## ladder (false for a defeat — same rung retries).
func report_result(winner) -> bool:
	if slice_complete or winner != BattleEnums.Team.A:
		return false
	battle_index += 1
	slice_complete = battle_index >= ladder.size()
	_reward_pending = true
	return true


## True when the player has an unclaimed food reward from a won round.
func can_claim_reward() -> bool:
	return _reward_pending


## Spend the pending reward on the chosen food type. No-op when nothing is
## pending, so a claim can never be double-dipped.
func claim_reward(food_type: DietPoints.FoodType) -> void:
	if not _reward_pending:
		return
	raise.restock_food(food_type, REWARD_FOOD_AMOUNT)
	_reward_pending = false
