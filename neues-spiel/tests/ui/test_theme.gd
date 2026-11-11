extends GutTest

# Neu, ohne TS-Vorlage: `index.css` (TheIdle, 25 KB) wird zu einem zentralen Theme
# (`src/ui/theme.tres`, Regel 10: Aussehen im Theme statt in Szenen und Skripten). Das Theme ist das
# Standard-Theme des Projekts (`gui/theme/custom`), und jede Theme-Variante, die eine Szene benennt
# (`theme_type_variation`), gibt es im Theme: Ein Tippfehler in einer Szene würde sonst still das
# Standard-Aussehen bekommen.

const THEME_PATH: String = "res://src/ui/theme.tres"
const SCENE_ROOT: String = "res://src"


func _list_scene_files(directory_path: String) -> Array[String]:
	var scene_paths: Array[String] = []
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return scene_paths
	for subdirectory_name in directory.get_directories():
		scene_paths.append_array(_list_scene_files(directory_path.path_join(subdirectory_name)))
	for file_name in directory.get_files():
		if file_name.ends_with(".tscn"):
			scene_paths.append(directory_path.path_join(file_name))
	return scene_paths


## Alle Namen, die Szenen als `theme_type_variation` setzen, mit der Szene, die sie nennt.
func _collect_used_variations() -> Dictionary[String, String]:
	var used_variations: Dictionary[String, String] = {}
	var variation_pattern := RegEx.create_from_string('theme_type_variation = &?"([^"]+)"')
	for scene_path in _list_scene_files(SCENE_ROOT):
		var scene_text := FileAccess.get_file_as_string(scene_path)
		for found in variation_pattern.search_all(scene_text):
			used_variations[found.get_string(1)] = scene_path
	return used_variations


func test_the_theme_loads() -> void:
	var theme := load(THEME_PATH) as Theme

	assert_not_null(theme, "%s lässt sich nicht als Theme laden" % THEME_PATH)


func test_the_theme_is_the_default_theme_of_the_project() -> void:
	assert_eq(ProjectSettings.get_setting("gui/theme/custom"), THEME_PATH)


func test_the_theme_sets_a_readable_default_font_size() -> void:
	var theme := load(THEME_PATH) as Theme

	# 22 px bei 1920x1080 sind bei 1280x720 (Stretch canvas_items) noch rund 15 px.
	assert_gte(theme.default_font_size, 20)


func test_every_variation_named_by_a_scene_is_defined_in_the_theme() -> void:
	var theme := load(THEME_PATH) as Theme
	var used_variations := _collect_used_variations()

	for variation_name in used_variations:
		assert_ne(
			theme.get_type_variation_base(variation_name),
			&"",
			(
				'Theme-Variante "%s" (%s) fehlt in %s'
				% [variation_name, used_variations[variation_name], THEME_PATH]
			)
		)


func test_the_variations_the_game_relies_on_are_defined() -> void:
	# Auch Varianten, die ein Skript zur Laufzeit setzt (nicht in einer Szene).
	var theme := load(THEME_PATH) as Theme

	for variation_name: StringName in [
		&"DimLabel", &"DangerLabel", &"SecondaryButton", &"NavButton"
	]:
		assert_ne(theme.get_type_variation_base(variation_name), &"", String(variation_name))


func test_the_tooltip_has_the_frame_of_the_ui_redesign() -> void:
	# Bewusste Abweichung von GRID_TOOLTIP_UI (#14161c, #4a5170, Radius 6): UI-Überarbeitung, siehe
	# docs/migration/NOTES.md. Godot setzt den Tooltip in ein Popup mit der Theme-Variante
	# `TooltipPanel`, der Inhalt aus `_make_custom_tooltip` liegt darin.
	var theme := load(THEME_PATH) as Theme

	assert_eq(theme.get_type_variation_base(&"TooltipPanel"), &"PopupPanel")
	var panel_style := theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat
	assert_not_null(panel_style, "TooltipPanel hat keinen Panel-Rahmen")
	if panel_style == null:
		return
	# PRD Inventar-Look 2.4: bg #000000E6, Rand 1 px `line` #24382f, Radius 6.
	assert_eq(panel_style.bg_color, Color("#000000e6"))
	assert_eq(panel_style.border_color, Color("#24382f"))
	assert_eq(panel_style.border_width_left, 1)
	assert_eq(panel_style.corner_radius_top_left, 6)
