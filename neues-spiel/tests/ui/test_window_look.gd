extends GutTest

# Neu (PRD UI-Überarbeitung 5.6, Etappe 10): Fenster und Stationen sehen aus wie `UiModal`: derselbe
# Rahmen mit Schatten (Fläche, Rand, Rundung, Schatten wie `ModalPanel`), dasselbe ✕ (Lucide x mit
# Tooltip "Schließen") und dasselbe Auf- und Zuzoomen. Der Ladefehler behält seinen roten Rand.

const THEME_PATH: String = "res://src/ui/theme.tres"
const WINDOW_VARIATIONS: Array[StringName] = [
	&"InventoryWindowPanel", &"RulesWindowPanel", &"ErrorDialogPanel"
]


func _style(theme: Theme, variation: StringName) -> StyleBoxFlat:
	return theme.get_stylebox(&"panel", variation) as StyleBoxFlat


func _node_in(scene_path: String, node_name: String) -> Node:
	var scene := (load(scene_path) as PackedScene).instantiate()
	autofree(scene)
	return scene.find_child(node_name, true, false)


func test_every_window_frame_has_the_look_of_the_modal() -> void:
	var theme := load(THEME_PATH) as Theme
	var modal := _style(theme, &"ModalPanel")

	for variation in WINDOW_VARIATIONS:
		var style := _style(theme, variation)
		assert_eq(style.bg_color, modal.bg_color, variation)
		assert_eq(style.corner_radius_top_left, modal.corner_radius_top_left, variation)
		assert_eq(style.shadow_size, modal.shadow_size, variation)
		assert_eq(style.shadow_offset, modal.shadow_offset, variation)


func test_settings_and_patch_notes_use_the_modal_frame() -> void:
	for scene_path: String in [
		"res://src/features/settings/settings_window.tscn", "res://src/ui/patch_notes_dialog.tscn"
	]:
		assert_eq((_node_in(scene_path, "Panel") as Control).theme_type_variation, &"ModalPanel")


func test_a_station_window_closes_with_the_same_x() -> void:
	var close_ui := load("res://src/config/modal_ui_config.tres") as ModalUiConfig
	var window := (
		(
			(load("res://src/features/inventory_window/inventory_window.tscn") as PackedScene)
			. instantiate()
		)
		as InventoryWindow
	)
	add_child_autofree(window)

	var close_button := window.get_node("%CloseButton") as Button

	assert_eq(close_button.icon, close_ui.close_icon)
	assert_eq(close_button.tooltip_text, close_ui.close_tooltip)
	assert_eq(close_button.theme_type_variation, &"IconButton")
	assert_eq(close_button.text, "")
