extends UiStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Der Passivbaum hat einen Eintrag in der Navigation. Er
# zeigt Level,
# EP und freie Punkte und den Baum; ein Linksklick ohne Ziehen auf einen Knoten vergibt einen
# Punkt, ein Rechtsklick nimmt ihn zurück, ein Fehlschlag steht als Meldung da. Echter Inhalt:
# 1 EP je Kill, Level 2 ab 20 EP.

const PageScene = preload("res://src/features/passive_tree/passive_tree_page.tscn")
const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"


func _with_kills(kills: int, nodes: PackedStringArray = PackedStringArray()) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills).with_passive_nodes(nodes)
	)


func _open_page() -> PassiveTreePage:
	var page := add_child_autofree(PageScene.instantiate()) as PassiveTreePage
	page.size = Vector2(1200, 800)
	page.get_view().size = Vector2(1000, 600)
	page.get_view().reset_view()
	return page


func _text(page: PassiveTreePage, label_name: String) -> String:
	return (page.get_node("%" + label_name) as Label).text


func _click(view: PassiveTreeView, at: Vector2, button: MouseButton) -> void:
	for is_pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = is_pressed
		click.position = at
		view._gui_input(click)


func test_the_passive_tree_has_its_own_entry_in_the_navigation() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	var entry := registry.get_entry(FeatureFlags.Feature.PASSIVE_TREE)

	assert_not_null(entry)
	assert_eq(entry.label, "Passivbaum")
	assert_eq(entry.panel_scene, PageScene)


func test_the_header_shows_level_xp_and_free_points() -> void:
	start_game_with(_with_kills(25))

	var page := _open_page()

	assert_eq(_text(page, "PassiveLevelLabel"), "Level 2 · 5 / 30 EP")
	assert_eq(_text(page, "PassivePointsLabel"), "1 / 1 Punkte frei")


func test_a_left_click_on_a_node_next_to_the_start_allocates_it() -> void:
	start_game_with(_with_kills(20))
	var page := _open_page()
	var view := page.get_view()
	var target := view.world_to_screen(
		GameState.get_passive_tree().find_node("glut:path:0").position
	)

	_click(view, target, MOUSE_BUTTON_LEFT)

	assert_eq(GameState.get_allocated_passive_nodes(), PackedStringArray(["glut:path:0"]))
	assert_eq(_text(page, "PassivePointsLabel"), "0 / 1 Punkte frei")


func test_a_right_click_takes_the_point_back() -> void:
	start_game_with(_with_kills(20, PackedStringArray(["glut:path:0"])))
	var page := _open_page()
	var view := page.get_view()
	var target := view.world_to_screen(
		GameState.get_passive_tree().find_node("glut:path:0").position
	)

	_click(view, target, MOUSE_BUTTON_RIGHT)

	assert_eq(GameState.get_allocated_passive_nodes(), PackedStringArray())


func test_a_refused_click_shows_the_reason() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()
	var view := page.get_view()
	var target := view.world_to_screen(
		GameState.get_passive_tree().find_node("glut:path:0").position
	)

	_click(view, target, MOUSE_BUTTON_LEFT)

	var message := page.get_node("%PassiveMessageLabel") as Label
	assert_true(message.visible)
	assert_eq(message.text, "Kein Punkt frei.")


func test_dragging_moves_the_tree_instead_of_allocating() -> void:
	start_game_with(_with_kills(20))
	var page := _open_page()
	var view := page.get_view()
	var start_screen := view.world_to_screen(Vector2.ZERO)
	var target := view.world_to_screen(
		GameState.get_passive_tree().find_node("glut:path:0").position
	)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = target
	view._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = target + Vector2(40.0, 0.0)
	motion.relative = Vector2(40.0, 0.0)
	view._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = target + Vector2(40.0, 0.0)
	view._gui_input(release)

	assert_eq(view.world_to_screen(Vector2.ZERO), start_screen + Vector2(40.0, 0.0))
	assert_eq(GameState.get_allocated_passive_nodes(), PackedStringArray(), "kein Klick")


func test_the_mouse_wheel_zooms_within_the_limits() -> void:
	start_game_with(_with_kills(0))
	var view := _open_page().get_view()
	var config := view.ui_config

	for _step in 40:
		_click(view, view.size / 2.0, MOUSE_BUTTON_WHEEL_UP)
	assert_almost_eq(view.get_zoom(), config.max_zoom, 0.0001)
	for _step in 80:
		_click(view, view.size / 2.0, MOUSE_BUTTON_WHEEL_DOWN)
	assert_almost_eq(view.get_zoom(), config.min_zoom, 0.0001)


func test_the_tooltip_names_the_node_its_bonus_and_its_state() -> void:
	start_game_with(_with_kills(20))
	var view := _open_page().get_view()
	var target := view.world_to_screen(
		GameState.get_passive_tree().find_node("glut:path:0").position
	)

	var tooltip := view._get_tooltip(target)

	assert_string_contains(tooltip, "Angriffsschaden")
	assert_string_contains(tooltip, "Kleiner Knoten")
	assert_string_contains(tooltip, "Linksklick vergibt einen Punkt")
	assert_eq(view._get_tooltip(Vector2(-500.0, -500.0)), "", "kein Knoten, kein Infokasten")


func test_the_real_ui_config_is_valid() -> void:
	var config := load("res://src/config/meta/passive_tree_ui_config.tres") as PassiveTreeUiConfig

	assert_eq(config.validate(), [] as Array[String])


func test_in_a_debug_build_a_dev_button_adds_kills() -> void:
	start_game_with(_with_kills(0))
	var page := PageScene.instantiate() as PassiveTreePage
	page.is_debug_build = true
	add_child_autofree(page)

	var dev_button := page.find_child("DevAddKillsButton", true, false) as Button
	dev_button.pressed.emit()

	assert_eq(dev_button.text, "Dev: +100 Kills")
	assert_eq(GameState.get_meta_progression().total_kill_count, 100)


func test_in_a_release_build_there_is_no_dev_button() -> void:
	start_game_with(_with_kills(0))
	var page := PageScene.instantiate() as PassiveTreePage
	page.is_debug_build = false
	add_child_autofree(page)

	assert_null(page.find_child("DevAddKillsButton", true, false))
