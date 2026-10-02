class_name RaiseController
extends Control
## Presentation glue for the raise phase (ported from RaiseController.cs).
## All state lives in RaiseState — this class only forwards button input and
## paints UI. No game rules here.

var state: RaiseState
var hunger_text: Label
var energy_text: Label
var day_text: Label
var log_text: Label


func _init(base_stats: PetStats, pet_name: String = "Rusty") -> void:
	state = RaiseState.new(base_stats, pet_name)


## Default starter stats used by the slice (C# PlayerBaseStats).
static func default_base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func feed() -> bool:
	var ok := state.feed()
	if log_text != null:
		if ok:
			log_text.text = "%s eats happily." % state.name
		else:
			log_text.text = "%s is not hungry right now." % state.name
	refresh()
	return ok


func train() -> bool:
	var ok := state.train()
	if log_text != null:
		if ok:
			log_text.text = "Training pays off (+%d power)." % RaiseState.POWER_PER_TRAIN
		else:
			log_text.text = "Too tired to train. Feed first!"
	refresh()
	return ok


func refresh() -> void:
	if hunger_text != null:
		hunger_text.text = "Hunger %d/%d" % [roundi(state.hunger), roundi(RaiseState.HUNGER_MAX)]
	if energy_text != null:
		energy_text.text = "Energy %d/%d" % [roundi(state.energy), roundi(RaiseState.ENERGY_MAX)]
	if day_text != null:
		day_text.text = "Day %d" % state.day
