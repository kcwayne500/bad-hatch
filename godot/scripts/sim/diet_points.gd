class_name DietPoints
extends RefCounted
## Tracks diet point accumulation per food group. Each feed adds +10 points
## to the chosen food type. Points never decay.

enum FoodType { MEAT, FISH, GRAIN }

var _points: Dictionary = {}


func _init() -> void:
	for ft in FoodType.values():
		_points[ft] = 0


func get_points(food_type: FoodType) -> int:
	return _points[food_type]


func feed(food_type: FoodType) -> void:
	_points[food_type] += 10


func dominant_type() -> FoodType:
	var best: FoodType = FoodType.MEAT
	var best_points: int = -1
	for ft in FoodType.values():
		if _points[ft] > best_points:
			best = ft
			best_points = _points[ft]
	return best


func total_points() -> int:
	var total: int = 0
	for ft in FoodType.values():
		total += _points[ft]
	return total


func has_clear_lead() -> bool:
	var total: int = total_points()
	if total == 0:
		return false
	var dominant: int = get_points(dominant_type())
	return dominant > total * 0.5
