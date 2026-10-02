class_name RaiseState
extends RefCounted
## Raise-phase state for the playable slice (spec FR1), ported from
## RaiseState.cs. Pure state + rules: feed restores hunger, train boosts
## BonusPower and costs energy, every successful action advances the day.
## No-op actions change nothing. EffectiveStats feeds the battle config so
## training visibly raises the pet's starting AttackDamage.

const HUNGER_PER_FEED := 30.0
const ENERGY_PER_TRAIN := 20.0
const POWER_PER_TRAIN := 5

const HUNGER_MAX := 100.0
const ENERGY_MAX := 100.0

var name: String
var day: int = 1
var hunger: float = 70.0
var energy: float = ENERGY_MAX
var bonus_power: int = 0
var _base_stats: PetStats


func _init(base_stats: PetStats, pet_name: String = "Rusty") -> void:
	_base_stats = base_stats
	name = pet_name


## Restore hunger. No-op (returns false) when already full.
func feed() -> bool:
	if hunger >= HUNGER_MAX:
		return false
	hunger = minf(HUNGER_MAX, hunger + HUNGER_PER_FEED)
	day += 1
	return true


## Boost power at an energy cost. No-op (returns false) when there is not
## enough energy.
func train() -> bool:
	if energy < ENERGY_PER_TRAIN:
		return false
	energy -= ENERGY_PER_TRAIN
	bonus_power += POWER_PER_TRAIN
	day += 1
	return true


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
