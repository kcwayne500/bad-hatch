class_name PetStats
extends RefCounted
## The full product stat model (spec FR2), ported from PetStats in
## BattleConfig.cs. `attack_range` is C# `Range` (renamed: `range` shadows a
## GDScript built-in). MoveSpeed is world units per tick; Range world units.
## C# uses 32-bit floats; GDScript uses 64-bit — cross-language parity is not
## required (spec), within-GDScript determinism is exact.

var max_hp: float
var attack_damage: float
var attack_cooldown_ticks: int
var move_speed: float
var attack_range: float
var armor: float
var dodge_chance: float


func _init(
	max_hp_value: float,
	attack_damage_value: float,
	attack_cooldown_ticks_value: int,
	move_speed_value: float,
	attack_range_value: float,
	armor_value: float,
	dodge_chance_value: float
) -> void:
	max_hp = max_hp_value
	attack_damage = attack_damage_value
	attack_cooldown_ticks = attack_cooldown_ticks_value
	move_speed = move_speed_value
	attack_range = attack_range_value
	armor = armor_value
	dodge_chance = dodge_chance_value


## The canonical unraised juvenile baseline shared by the season hub's new
## game and the CLI probe pet (armor 0.10 so the TANK branch's +30% is a
## real move — one place, so sim and UI probes never drift apart).
static func juvenile_defaults() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)
