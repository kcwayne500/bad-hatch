class_name Projectile
extends RefCounted
## In-flight ranged attack, ported from the Projectile record nested in
## Simulator.cs (moved to its own file: GDScript coverage tooling could not
## instrument the inner class).

var target: SimPet
var damage: float
var arrival_tick: int


func _init(target_value: SimPet, damage_value: float, arrival_tick_value: int) -> void:
	target = target_value
	damage = damage_value
	arrival_tick = arrival_tick_value
