extends GdToolsTest
## The cozy pixel-game season theme (spec FR7/AC8): a code-drawn Theme whose
## StyleBoxes read as chunky, rounded, and warm — matching the procedural
## creature art rather than Godot's default flat gray. The whole season UI is
## themed from this one resource, so a style here is a style everywhere.


func _theme() -> Theme:
	return SeasonTheme.build()


func test_build_returns_a_theme() -> void:
	assert_not_null(_theme())


func test_build_returns_a_fresh_theme_each_call() -> void:
	# Panels mutate their theme at runtime (progress tints etc.); sharing one
	# resource across panels would leak one screen's restyle into the next.
	var first := _theme()
	var second := _theme()
	assert_true(first != second, "each build() must return a new instance")


func test_buttons_have_all_four_state_styleboxes() -> void:
	var theme := _theme()
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := theme.get_stylebox(state, "Button")
		assert_not_null(box, "Button/%s stylebox missing" % state)


func test_button_states_are_visually_distinct() -> void:
	var theme := _theme()
	var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	var hover := theme.get_stylebox("hover", "Button") as StyleBoxFlat
	var pressed := theme.get_stylebox("pressed", "Button") as StyleBoxFlat
	assert_not_null(normal)
	assert_not_null(hover)
	assert_not_null(pressed)
	assert_ne(normal.bg_color, hover.bg_color, "hover must read as a different state")
	assert_ne(hover.bg_color, pressed.bg_color, "pressed must read as a different state")


func test_styleboxes_are_rounded_and_chunky() -> void:
	# "Cozy pixel-game" = visibly rounded corners AND a thick border. A radius
	# of 0 or a 1px hairline border reads as default engine UI, not a game.
	var theme := _theme()
	for state in ["normal", "hover", "pressed"]:
		var box := theme.get_stylebox(state, "Button") as StyleBoxFlat
		assert_not_null(box)
		var radius: int = box.corner_radius_top_left
		assert_gte(radius, 4, "Button/%s corners must be rounded" % state)
		var border: int = box.border_width_top
		assert_gte(border, 2, "Button/%s border must be chunky" % state)


func test_panels_have_a_rounded_card_style() -> void:
	var theme := _theme()
	var panel := theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	assert_not_null(panel, "PanelContainer needs a card style")
	assert_gte(panel.corner_radius_top_left, 4)
	assert_gte(panel.border_width_top, 2)


func test_progress_bar_has_background_and_fill() -> void:
	var theme := _theme()
	assert_not_null(theme.get_stylebox("background", "ProgressBar"))
	assert_not_null(theme.get_stylebox("fill", "ProgressBar"))
	var fill := theme.get_stylebox("fill", "ProgressBar") as StyleBoxFlat
	assert_not_null(fill)
	var tray := theme.get_stylebox("background", "ProgressBar") as StyleBoxFlat
	# HP must be readable at a glance: the fill is a warm red distinct from its
	# tray.
	assert_ne(fill.bg_color, tray.bg_color)


func test_label_font_color_is_warm_not_default_white() -> void:
	var theme := _theme()
	var color := theme.get_color("font_color", "Label")
	assert_ne(color, Color.WHITE, "pure white text fights the warm palette")


func test_font_sizes_scale_up_from_engine_defaults() -> void:
	# Pixel-game UI reads from the couch: default 16px body text is too small.
	var theme := _theme()
	assert_gte(theme.get_font_size("font_size", "Label"), 20)
	assert_gte(theme.get_font_size("font_size", "Button"), 20)


func test_palette_constants_are_stable() -> void:
	# The hub, HUD, and draft cards pull accents from these constants; pinning
	# them keeps the cozy palette from drifting screen to screen.
	assert_eq(SeasonTheme.COLOR_BACKGROUND, Color("3e2723"))
	assert_eq(SeasonTheme.COLOR_PANEL, Color("5d4037"))
	assert_eq(SeasonTheme.COLOR_ACCENT, Color("ffb74d"))
	assert_eq(SeasonTheme.COLOR_TEXT, Color("fff3e0"))
