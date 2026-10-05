class_name RaiseState
extends RefCounted
## Raise-phase state for the playable slice (spec FR1), ported from
## RaiseState.cs. Pure state + rules: feed restores hunger, train boosts
## BonusPower and costs energy, every successful action advances the day.
## No-op actions change nothing. EffectiveStats feeds the battle config so
## training visibly raises the pet's starting AttackDamage.
## Diet-Based Evolution (track diet-evolution_20261003) adds a FoodInventory
## and DietPoints track: feeding a chosen food consumes stock and accrues diet
## points that later pick the pet's evolution branch.

const HUNGER_PER_FEED := 30.0
const ENERGY_PER_TRAIN := 20.0
const POWER_PER_TRAIN := 5

## Hunger lost per advancing day. Without this the pet could only ever feed
## once (feed caps at 100 and nothing reduced hunger), which made the food
## inventory and diet points unreachable. Feed exactly offsets one day of
## decay, so feeding keeps the pet level while skipping a day costs hunger.
const HUNGER_DECAY_PER_DAY := 20.0

const HUNGER_MAX := 100.0
const ENERGY_MAX := 100.0

## Number of raising intervals after which the pet evolves from juvenile to
## prime. Evolution happens exactly once, at this interval boundary.
const EVOLUTION_INTERVAL := 3

## Raising actions allowed per interval. Spec: 3 intervals x 3 action slots.
const ACTIONS_PER_INTERVAL := 3

var name: String
var day: int = 1
var hunger: float = 70.0
var energy: float = ENERGY_MAX
var bonus_power: int = 0
var diet_points: DietPoints
var food_inventory: FoodInventory
var species: PetConfig.Species = PetConfig.Species.FOX

## Interval at which the pet evolved, or 0 while still juvenile.
var evolution_interval: int = 0
## Slots spent in the current interval. Reset to 0 when an interval closes.
var actions_taken: int = 0
## Branch chosen at evolution, or NONE while still juvenile.
var evolution_branch: EvolutionBranch.Branch = EvolutionBranch.Branch.NONE
## Evolved form's name; empty while the pet is still juvenile.
var evolution_name: String = ""

var _base_stats: PetStats


func _init(
	base_stats_value: PetStats,
	pet_name: String = "Rusty",
	species_value: PetConfig.Species = PetConfig.Species.FOX
) -> void:
	# RefCounted law: copy the caller's stats so later external mutation can
	# never corrupt the raise baseline (the opponent budget anchors to it).
	_base_stats = PetStats.new(
		base_stats_value.max_hp,
		base_stats_value.attack_damage,
		base_stats_value.attack_cooldown_ticks,
		base_stats_value.move_speed,
		base_stats_value.attack_range,
		base_stats_value.armor,
		base_stats_value.dodge_chance
	)
	name = pet_name
	species = species_value
	diet_points = DietPoints.new()
	food_inventory = FoodInventory.new()


## Restore hunger and accrue diet points for the chosen food, consuming one
## unit of that food's stock. No-op (returns false) when already full or when
## the food type is out of stock.
func feed(food_type: DietPoints.FoodType = DietPoints.FoodType.MEAT) -> bool:
	if hunger >= HUNGER_MAX:
		return false
	if not food_inventory.consume(food_type):
		return false
	hunger = minf(HUNGER_MAX, hunger + HUNGER_PER_FEED)
	diet_points.feed(food_type)
	_advance_day()
	_count_action()
	return true


## Add food stock (e.g., from a round reward). Callers pass a positive amount;
## consume() is what enforces the floor at zero.
func restock_food(food_type: DietPoints.FoodType, amount: int) -> void:
	food_inventory.restock(food_type, amount)


## Boost power at an energy cost. No-op (returns false) when there is not
## enough energy.
func train() -> bool:
	if energy < ENERGY_PER_TRAIN:
		return false
	energy -= ENERGY_PER_TRAIN
	bonus_power += POWER_PER_TRAIN
	_advance_day()
	_count_action()
	return true


## Advance the day and apply that day's hunger decay. Every successful action
## passes through here so hunger trends down across a raising run.
func _advance_day() -> void:
	day += 1
	hunger = maxf(0.0, hunger - HUNGER_DECAY_PER_DAY)


## Spend one raising slot. Filling the interval's budget closes the interval,
## which is what eventually triggers evolution. Deliberately the only path to
## prime: if the trigger lived outside the action economy, a caller could
## simply never fire it and the pet would stay juvenile forever.
func _count_action() -> void:
	actions_taken += 1
	if actions_taken >= ACTIONS_PER_INTERVAL:
		actions_taken = 0
		advance_interval()


## Close out a raising interval. On the juvenile->prime boundary the pet
## evolves: its branch is locked in from the accumulated diet points and its
## evolved name is recorded. Later intervals never re-evolve.
##
## This is a boundary marker over the action economy, NOT a time step: it does
## not advance the day or decay hunger. Each action already costs a day, so
## charging a day here too would make nine actions span twelve days purely as
## an artifact of where the counter sits. Callers normally reach this through
## _count_action() rather than directly.
func advance_interval() -> void:
	var was_evolved: bool = has_evolved()
	evolution_interval += 1
	if evolution_interval >= EVOLUTION_INTERVAL and not was_evolved:
		evolution_branch = EvolutionBranch.determine_branch(diet_points, species)
		evolution_name = EvolutionBranch.get_branch_name(evolution_branch, species)


## True once the pet has crossed the juvenile->prime boundary.
func has_evolved() -> bool:
	return evolution_interval >= EVOLUTION_INTERVAL


## The untrained, un-evolved juvenile baseline. The opponent stat budget
## anchors to this (not effective_stats) so raising is a real edge (spec FR2).
## Returns a copy — RefCounted hand-outs must not alias the stored baseline.
func base_stats() -> PetStats:
	return PetStats.new(
		_base_stats.max_hp,
		_base_stats.attack_damage,
		_base_stats.attack_cooldown_ticks,
		_base_stats.move_speed,
		_base_stats.attack_range,
		_base_stats.armor,
		_base_stats.dodge_chance
	)


## Base stats with the trained power bonus folded into AttackDamage and, once
## the pet has evolved, the evolution branch's stat identity applied on top.
func effective_stats() -> PetStats:
	var trained := PetStats.new(
		_base_stats.max_hp,
		_base_stats.attack_damage + bonus_power,
		_base_stats.attack_cooldown_ticks,
		_base_stats.move_speed,
		_base_stats.attack_range,
		_base_stats.armor,
		_base_stats.dodge_chance
	)
	if not has_evolved():
		return trained
	return EvolutionBranch.apply_modifiers(evolution_branch, trained)
