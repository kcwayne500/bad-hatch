class_name BattleHud
extends Control
## The in-battle HUD (spec FR7/AC8): one name + HP row per combatant, grouped
## team A (left column) then team B (right column), plus the round indicator.
## Rows are built from the sim's spawn data — the HUD never invents combatants,
## so a 2v2 bout reads with correct attribution at a glance.

## Height of the top strip the round indicator owns; combatant rows start
## below it so the label can never overlap the first name (shared by
## _team_column and set_round — review fix for the magic-number pair).
const ROUND_STRIP_HEIGHT := 30.0

var _columns: Array = []  # [VBoxContainer team A, VBoxContainer team B]
var _rows: Array = []  # [{id, name: Label, bar: ProgressBar, team}]
var _round_label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _team_column(team: BattleEnums.Team) -> VBoxContainer:
	var index := 0 if team == BattleEnums.Team.A else 1
	if _columns.is_empty():
		var layout := HBoxContainer.new()
		layout.set_anchors_preset(Control.PRESET_FULL_RECT)
		# The round indicator owns a top strip; rows start below it so the
		# label can never overlap the first name.
		layout.offset_top = ROUND_STRIP_HEIGHT
		layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layout)
		for side in 2:
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layout.add_child(column)
			_columns.append(column)
	return _columns[index]


## Builds one row per combatant. `combatants` entries are dictionaries with
## "id", "name", "team" (BattleEnums.Team) and "max_hp".
func set_combatants(combatants: Array) -> void:
	_clear_rows()
	for combatant in combatants:
		_add_row(combatant)


func _add_row(combatant: Dictionary) -> void:
	var column := _team_column(combatant["team"])
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = combatant["name"]
	name_label.custom_minimum_size = Vector2(150, 0)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_label)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = combatant["max_hp"]
	bar.value = combatant["max_hp"]
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(140, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	column.add_child(row)
	_rows.append({"id": combatant["id"], "name": name_label, "bar": bar, "team": combatant["team"]})


func _clear_rows() -> void:
	_rows.clear()
	for column in _columns:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	if not _columns.is_empty():
		var layout: Node = _columns[0].get_parent()
		remove_child(layout)
		layout.queue_free()
	_columns.clear()


## Test/inspection surface: number of built rows.
func row_count() -> int:
	return _rows.size()


## Test/inspection surface: the name label of row `index`.
func row_name(index: int) -> String:
	return _rows[index]["name"].text


## Test/inspection surface: the team of row `index`.
func row_team(index: int) -> BattleEnums.Team:
	return _rows[index]["team"]


## Test/inspection surface: the row's HP fraction (0..1).
func row_hp(index: int) -> float:
	var bar: ProgressBar = _rows[index]["bar"]
	return clampf(bar.value / bar.max_value, 0.0, 1.0) if bar.max_value > 0.0 else 0.0


## Applies an HP update for the combatant with id `pet_id` (no-op when the id
## is unknown — a stale command must never crash playback).
func set_hp(pet_id: int, hp: float, _max_hp: float) -> void:
	for row in _rows:
		if row["id"] == pet_id:
			row["bar"].value = hp
			return


## Announces the round being fought.
func set_round(round_index: int, round_count: int) -> void:
	if _round_label == null:
		_round_label = Label.new()
		_round_label.name = "RoundLabel"
		_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Own full-width strip at the top, clear of the combatant rows.
		_round_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_round_label.offset_top = 4.0
		_round_label.offset_bottom = ROUND_STRIP_HEIGHT - 4.0
		_round_label.offset_bottom = 26.0
		add_child(_round_label)
	_round_label.text = "Round %d of %d" % [round_index, round_count]


## Test/inspection surface: the round indicator text.
func round_text() -> String:
	return _round_label.text if _round_label != null else ""
