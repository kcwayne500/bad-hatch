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

var name: String
var day: int = 1
var hunger: float = 70.0
var energy: float = ENERGY_MAX
var bonus_power: int = 0
var diet_points: DietPoints
var food_inventory: FoodInventory
var _base_stats: PetStats


func _init(base_stats: PetStats, pet_name: String = "Rusty") -> void:
	_base_stats = base_stats
	name = pet_name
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
	return true


## Add food stock (e.g., from a round reward). Stock is never negative.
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
	return true


## Advance the day and apply that day's hunger decay. Every successful action
## passes through here so hunger trends down across a raising run.
func _advance_day() -> void:
	day += 1
	hunger = maxf(0.0, hunger - HUNGER_DECAY_PER_DAY)


## Base stats with the trained power bonus folded into AttackDamage;
## everything else untouched.
func effective_stats() -> PetStats:
	return PetStats.new(
		_base_stats.max_hp,
		_base_stats.attack_damage + bonus_power,
		_base_stats.attack_cooldown_ticks,
		_base_stats.move_speed,
		_base_stats.attack_range,
		_base_stats.armor,
		_base_stats.dodge_chance
	)
