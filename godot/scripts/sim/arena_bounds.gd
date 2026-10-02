class_name ArenaBounds
extends RefCounted
## Rectangular battle arena, ported from ArenaBounds in BattleConfig.cs.

var width: float
var height: float


func _init(width_value: float, height_value: float) -> void:
	width = width_value
	height = height_value
