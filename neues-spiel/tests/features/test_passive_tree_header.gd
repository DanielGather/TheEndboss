extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P11): Die Kopfzeile des Passivbaums hat drei Zonen – links „Zurück“ und
# Titel, in der Mitte ein Block mit den freien Punkten (groß, Akzent) und dem Level, rechts die
# Werkzeuge (Suche, die Zoom-Knöpfe als eine Gruppe, Enzyklopädie). Im Release-Build stehen dort
# höchstens 6 Elemente; die Punkte sind das auffälligste. Das Suchfeld hat einen sichtbaren Rand
# und eine Lupe. Die Dev-Knöpfe liegen in einer eingeklappten Debug-Zeile unter dem Baum.

const PageScene = preload("res://src/features/passive_tree/passive_tree_page.tscn")
const ScreenScene = preload("res://src/features/passive_tree/passive_tree_screen.tscn")
const ZONES: Array[String] = ["LeftZone", "CenterZone", "RightZone"]
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"
## Ränder des Vollbilds (`ScreenMargin`, 2 × 16).
const SCREEN_MARGINS: float = 32.0


func _with_kills(kills: int) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills)
	)


func _build_page(is_debug_build: bool = false) -> PassiveTreePage:
	var page := PageScene.instantiate() as PassiveTreePage
	page.is_debug_build = is_debug_build
	add_child_autofree(page)
	page.size = Vector2(1400, 900)
	return page


func _node(page: PassiveTreePage, unique_name: String) -> Control:
	return page.get_node("%" + unique_name) as Control


## Die sichtbaren Elemente der Kopfzeile: alles direkt in einer Zone (eine Knopfgruppe zählt als
## eins, der Block der Mitte auch).
func _visible_header_elements(page: PassiveTreePage) -> Array[String]:
	var element_names: Array[String] = []
	for zone_name in ZONES:
		var zone := _node(page, zone_name)
		if zone_name == "CenterZone":
			element_names.append(zone_name)
			continue
		for child in zone.get_children():
			if child is Control and (child as Control).visible:
				element_names.append(child.name)
	return element_names


func test_the_header_has_three_zones_in_reading_order() -> void:
	start_game_with(_with_kills(0))
	var page := _build_page()
	await wait_frames(2)

	var left := _node(page, "LeftZone")
	var center := _node(page, "CenterZone")
	var right := _node(page, "RightZone")
	assert_true(left.is_ancestor_of(_node(page, "PassiveBackButton")))
	assert_true(left.is_ancestor_of(_node(page, "PassiveTitleLabel")))
	assert_true(center.is_ancestor_of(_node(page, "PassivePointsLabel")))
	assert_true(center.is_ancestor_of(_node(page, "PassiveLevelLabel")))
	assert_true(center.is_ancestor_of(_node(page, "PassiveXpBar")))
	assert_true(right.is_ancestor_of(_node(page, "PassiveSearchField")))
	assert_true(right.is_ancestor_of(_node(page, "ZoomGroup")))
	assert_true(right.is_ancestor_of(_node(page, "EncyclopediaButton")))
	assert_lt(left.get_global_rect().end.x, center.get_global_rect().position.x)
	assert_lt(center.get_global_rect().end.x, right.get_global_rect().position.x)


func test_the_release_header_shows_at_most_six_elements() -> void:
	start_game_with(_with_kills(0))
	var page := _build_page(false)

	var element_names := _visible_header_elements(page)

	assert_eq(
		element_names,
		(
			[
				"PassiveBackButton",
				"PassiveTitleLabel",
				"CenterZone",
				"PassiveSearchField",
				"ZoomGroup",
				"EncyclopediaButton",
			]
			as Array[String]
		)
	)
	assert_lte(element_names.size(), 6)


func test_the_zoom_buttons_form_one_group() -> void:
	start_game_with(_with_kills(0))
	var group := _node(_build_page(), "ZoomGroup")

	var button_names: Array[String] = []
	for child in group.get_children():
		button_names.append(child.name)

	assert_eq(
		button_names,
		["PassiveZoomOutButton", "PassiveZoomInButton", "PassiveToStartButton"] as Array[String]
	)


func test_the_free_points_are_the_most_striking_element_of_the_header() -> void:
	start_game_with(_with_kills(25))
	var page := _build_page()
	var points := _node(page, "PassivePointsLabel") as Label
	var points_size := points.get_theme_font_size(&"font_size")

	for control: Control in _node(page, "Header").find_children("*", "Control", true, false):
		if control == points or not (control is Label or control is Button or control is LineEdit):
			continue
		assert_gt(points_size, control.get_theme_font_size(&"font_size"), str(control.name))
	var accent := ThemeDB.get_project_theme().get_color(&"font_color", &"AccentLabel")
	assert_eq(points.get_theme_color(&"font_color"), accent, "in der Akzentfarbe")
	assert_eq(points.text, "1 / 1 Punkte frei")


func test_the_search_field_has_a_visible_border_and_a_magnifier() -> void:
	start_game_with(_with_kills(0))
	var page := _build_page()
	var field := _node(page, "PassiveSearchField") as LineEdit

	var frame := field.get_theme_stylebox(&"normal") as StyleBoxFlat
	assert_not_null(frame, "eigener Rahmen")
	if frame == null:
		return
	assert_gt(frame.get_border_width_min(), 0, "sichtbarer Rand")
	assert_gt(frame.border_color.a, 0.0)
	assert_not_null(field.right_icon, "Lupe")
	assert_eq(field.right_icon, page.ui_config.search_icon)


func test_the_search_hits_stand_below_the_header() -> void:
	start_game_with(_with_kills(0))
	var page := _build_page()
	var without_search := _node(page, "StatusRow").visible

	page.search("xyzxyz")

	var hits := _node(page, "PassiveSearchHitsLabel")
	assert_false(without_search, "ohne Suche und Meldung keine leere Zeile")
	assert_true(_node(page, "StatusRow").visible)
	assert_false(_node(page, "Header").is_ancestor_of(hits), "nicht in der Kopfzeile")
	assert_eq((hits as Label).text, page.ui_config.search_no_hits_text)
	page.search("")
	assert_false(_node(page, "StatusRow").visible, "leere Suche räumt die Zeile weg")


func test_the_header_fits_the_narrowest_window_at_the_largest_ui_size() -> void:
	# Längste Texte: höchstes Level, alle Punkte frei.
	start_game_with(_with_kills(0))
	GameState.debug_reach_max_character_level()
	var page := _build_page(true)
	await wait_frames(2)

	var header_width := _node(page, "Header").get_combined_minimum_size().x

	# Logische Breite bei 16:9 (Stretch `expand`: 1920 breit) und der größten UI-Größe.
	var interface := load(INTERFACE_CONFIG_PATH) as InterfaceConfig
	var largest_scale := interface.base_content_scale * interface.max_percent / 100.0
	assert_lte(header_width, 1920.0 / largest_scale - SCREEN_MARGINS)


func test_the_dev_tools_sit_in_a_collapsed_debug_row_below_the_tree() -> void:
	start_game_with(_with_kills(0))
	assert_false(_node(_build_page(false), "DebugBox").visible, "nicht im Release-Build")

	var page := _build_page(true)
	var debug_box := _node(page, "DebugBox")
	assert_true(debug_box.visible)
	assert_false(_node(page, "DevRow").visible, "eingeklappt")
	assert_false(_node(page, "Header").is_ancestor_of(debug_box), "nicht in der Kopfzeile")
	assert_eq((_node(page, "DevToggle") as Button).text, page.ui_config.dev_toggle_text)

	(_node(page, "DevToggle") as Button).toggled.emit(true)

	assert_true(_node(page, "DevRow").visible)
	assert_true(
		_node(page, "DevRow").is_ancestor_of(page.find_child("DevAddKillsButton", true, false))
	)
	assert_true(
		_node(page, "DevRow").is_ancestor_of(page.find_child("DevAllPointsButton", true, false))
	)


func test_escape_while_typing_ends_the_search_and_a_second_escape_closes() -> void:
	# Entscheidung P11 (Verhalten wie vorher, Godots LineEdit): Während man im Suchfeld tippt, beendet
	# das erste Esc nur die Eingabe, das zweite schließt den Baum (G5: Esc = zurück). Echte Taste, das
	# Feld fokussiert und im Bearbeiten wie nach einem Klick.
	start_game_with(_with_kills(0))
	var screen := add_child_autofree(ScreenScene.instantiate()) as PassiveTreeScreen
	var page := screen.get_node("%PassiveTreePage") as PassiveTreePage
	var field := page.get_node("%PassiveSearchField") as LineEdit
	watch_signals(screen)
	await wait_frames(1)
	page.focus_search()
	field.edit()

	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape)
	var after_first: int = get_signal_emit_count(screen, "exit_requested")
	get_viewport().push_input(escape)

	assert_eq(after_first, 0, "das erste Esc beendet nur die Eingabe")
	assert_false(field.is_editing())
	assert_signal_emit_count(screen, "exit_requested", 1, "das zweite Esc schließt")
