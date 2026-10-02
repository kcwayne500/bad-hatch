class_name WorldPet
extends RefCounted
## A pet's spawn description inside a battle world, ported from WorldPet in
## World.cs. C# wraps ids in a PetId record; here the id is a plain int.

var id: int
var config: PetConfig
var team: BattleEnums.Team
var position: Vector2


func _init(
	id_value: int, config_value: PetConfig, team_value: BattleEnums.Team, position_value: Vector2
) -> void:
	id = id_value
	config = config_value
	team = team_value
	position = position_value
