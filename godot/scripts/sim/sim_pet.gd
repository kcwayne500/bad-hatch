class_name SimPet
extends RefCounted
## Mutable per-battle state of one pet inside the Simulator (positions, HP,
## current target), ported from SimPet.cs. Created from a WorldPet spawn;
## never shared with configs, which stay immutable.

var id: int
var config: PetConfig
var team: BattleEnums.Team
var position: Vector2
var current_hp: float
var target: SimPet
var ticks_since_last_attack: int

var is_alive: bool:
	get:
		return current_hp > 0.0


func _init(spawn: WorldPet) -> void:
	id = spawn.id
	config = spawn.config
	team = spawn.team
	position = spawn.position
	current_hp = spawn.config.stats.max_hp
	ticks_since_last_attack = spawn.config.stats.attack_cooldown_ticks
