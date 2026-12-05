extends GutTest

# Neu, ohne TS-Vorlage: Das Spiel soll auf jedem Bildschirm das ganze Fenster füllen und im Vollbild
# starten. Die Einstellungen stehen in `project.godot`: Basisgröße 1920x1080, Stretch
# `canvas_items` mit Seitenverhältnis `expand` (jedes Format füllt den Bildschirm, statt schwarzer
# Balken bei Ultrabreit oder 4:3), Start im Vollbild und die Action `toggle_fullscreen` auf F11 und
# Alt+Enter (Regel 3: Eingaben nur über InputMap-Actions). Die Oberfläche filtert linear: Mit dem
# Projektstandard Nearest wird Text bei gebrochenem Maßstab (z. B. 1600x900 = 0,83) uneben.


func _action_has_key(action_name: String, keycode: Key, needs_alt: bool) -> bool:
	for action_event in InputMap.action_get_events(action_name):
		var key_event := action_event as InputEventKey
		if key_event == null:
			continue
		if key_event.physical_keycode == keycode and key_event.alt_pressed == needs_alt:
			return true
	return false


func test_the_base_size_is_full_hd() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1920)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1080)


func test_the_content_is_scaled_with_canvas_items() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")


func test_every_aspect_ratio_fills_the_screen() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand")


func test_the_game_starts_in_exclusive_fullscreen() -> void:
	# Exklusiv: Der rahmenlose Vollbildmodus macht das Fenster unter Windows 2 px größer als den
	# Bildschirm, und mit dem OpenGL-Renderer flackerten die obersten Pixelzeilen (Daniel,
	# 21.11.2026).
	assert_eq(
		ProjectSettings.get_setting("display/window/size/mode"),
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


func test_the_normal_window_is_smaller_than_any_screen() -> void:
	# Unter Windows bleibt ein Fenster, dessen Normalgröße so groß wie der Bildschirm ist (1920x1080
	# auf einem Full-HD-Bildschirm), nach dem Zurückschalten aus dem Vollbild ein Vollbild. Eine
	# kleinere Normalgröße (sie ändert die Basisgröße 1920x1080 des Inhalts nicht) vermeidet das.
	assert_eq(ProjectSettings.get_setting("display/window/size/window_width_override"), 1280)
	assert_eq(ProjectSettings.get_setting("display/window/size/window_height_override"), 720)


func test_toggle_fullscreen_is_an_input_action() -> void:
	assert_true(InputMap.has_action("toggle_fullscreen"))


func test_f11_toggles_fullscreen() -> void:
	assert_true(_action_has_key("toggle_fullscreen", KEY_F11, false))


func test_alt_enter_toggles_fullscreen() -> void:
	assert_true(_action_has_key("toggle_fullscreen", KEY_ENTER, true))


func test_plain_enter_does_not_toggle_fullscreen() -> void:
	# Enter allein bestätigt einen fokussierten Knopf.
	assert_false(_action_has_key("toggle_fullscreen", KEY_ENTER, false))


func test_the_default_texture_filter_stays_nearest_for_pixel_art() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0
	)


# Wunsch von Daniel (05.12.2026): Texte im Passivbaum und in der Berufung waren oben abgeschnitten
# (Oberlänge des „d“, i-Punkte). Eine CanvasLayer erbt den linearen Filter der Hauptszene nicht,
# ihre Kinder fielen auf den Projektstandard Nearest zurück. Jedes Kind einer CanvasLayer setzt
# deshalb seinen Filter selbst.
func test_every_node_on_a_canvas_layer_sets_its_own_texture_filter() -> void:
	var node_header := RegEx.create_from_string(
		'^\\[node name="([^"]+)"(?: type="(\\w+)")?(?: parent="([^"]*)")?'
	)
	for scene_path in _list_scenes("res://src"):
		var layer_paths: Array[String] = []
		var current_path := ""
		var current_is_layer_child := false
		var current_has_filter := false
		var missing: Array[String] = []
		for line in FileAccess.get_file_as_string(scene_path).split("\n"):
			var header := node_header.search(line)
			if header == null:
				if line.begins_with("texture_filter = "):
					current_has_filter = true
				continue
			if current_is_layer_child and not current_has_filter:
				missing.append(current_path)
			var parent_path := header.get_string(3)
			current_path = (
				header.get_string(1)
				if parent_path in [".", ""]
				else (parent_path + "/" + header.get_string(1))
			)
			if header.get_string(2) == "CanvasLayer":
				layer_paths.append(current_path if line.contains('parent="') else ".")
			current_is_layer_child = line.contains('parent="') and parent_path in layer_paths
			current_has_filter = false
		if current_is_layer_child and not current_has_filter:
			missing.append(current_path)
		assert_eq(missing, [] as Array[String], scene_path)


func _list_scenes(directory_path: String) -> Array[String]:
	var scene_paths: Array[String] = []
	var directory := DirAccess.open(directory_path)
	for subdirectory_name in directory.get_directories():
		scene_paths.append_array(_list_scenes(directory_path.path_join(subdirectory_name)))
	for file_name in directory.get_files():
		if file_name.ends_with(".tscn"):
			scene_paths.append(directory_path.path_join(file_name))
	return scene_paths
