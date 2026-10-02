class_name FoodInventory
extends RefCounted
## Tracks food stock per type. Starts with 3 of each. Feeding consumes one
## unit. Restock adds units (e.g., from round rewards).

const STARTING_STOCK: int = 3

var _stock: Dictionary = {}


func _init() -> void:
	for ft in DietPoints.FoodType.values():
		_stock[ft] = STARTING_STOCK


func get_stock(food_type: DietPoints.FoodType) -> int:
	return _stock[food_type]


func has_stock(food_type: DietPoints.FoodType) -> bool:
	return _stock[food_type] > 0


func consume(food_type: DietPoints.FoodType) -> bool:
	if _stock[food_type] <= 0:
		return false
	_stock[food_type] -= 1
	return true


func restock(food_type: DietPoints.FoodType, amount: int) -> void:
	_stock[food_type] += amount


func total_stock() -> int:
	var total: int = 0
	for ft in DietPoints.FoodType.values():
		total += _stock[ft]
	return total
