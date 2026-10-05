class_name SeasonTheme
extends RefCounted
## Code-drawn cozy pixel-game theme for the whole season UI (spec FR7). Every
## screen — hub, matchup, HUD, reward draft, run-end summary — pulls its
## StyleBoxes from build() so a style tweak here restyles the entire game.
## Warm browns and amber echo the procedural creature art's earthy palette;
## pure engine gray would make the game read as a tool, not a toy.

const COLOR_BACKGROUND := Color("3e2723")
const COLOR_PANEL := Color("5d4037")
const COLOR_PANEL_LIGHT := Color("6d4c41")
const COLOR_BORDER := Color("8d6e63")
const COLOR_ACCENT := Color("ffb74d")
const COLOR_TEXT := Color("fff3e0")
const COLOR_HP_FILL := Color("e57373")
const COLOR_HP_EMPTY := Color("4e342e")

const CORNER_RADIUS := 6
const BORDER_WIDTH := 3
const BODY_FONT_SIZE := 20


## Build the shared season theme. Returns a fresh instance on every call so a
## panel mutating its copy at runtime cannot restyle another panel.
static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = BODY_FONT_SIZE
	theme.set_color("font_color", "Label", COLOR_TEXT)

	theme.set_stylebox("normal", "Button", _button_box(COLOR_PANEL))
	theme.set_stylebox("hover", "Button", _button_box(COLOR_PANEL_LIGHT))
	var pressed := _button_box(COLOR_ACCENT)
	pressed.border_color = COLOR_BACKGROUND
	theme.set_stylebox("pressed", "Button", pressed)
	var disabled := _button_box(COLOR_PANEL)
	disabled.bg_color = Color(COLOR_PANEL, 0.5)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_color("font_color", "Button", COLOR_TEXT)

	theme.set_stylebox("panel", "PanelContainer", _card_box())

	var tray := _flat_box(COLOR_HP_EMPTY)
	theme.set_stylebox("background", "ProgressBar", tray)
	var fill := _flat_box(COLOR_HP_FILL)
	theme.set_stylebox("fill", "ProgressBar", fill)
	return theme


static func _button_box(bg: Color) -> StyleBoxFlat:
	var box := _card_box()
	box.bg_color = bg
	return box


static func _card_box() -> StyleBoxFlat:
	var box := _flat_box(COLOR_PANEL)
	box.border_color = COLOR_BORDER
	return box


static func _flat_box(bg: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(CORNER_RADIUS)
	box.set_border_width_all(BORDER_WIDTH)
	box.border_color = COLOR_BORDER
	return box
