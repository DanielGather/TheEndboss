extends GutTest

# Neu, ohne TS-Vorlage: `index.css` (TheIdle, 25 KB) wird zu einem zentralen Theme
# (`src/ui/theme.tres`, Regel 10: Aussehen im Theme statt in Szenen und Skripten). Das Theme ist das
# Standard-Theme des Projekts (`gui/theme/custom`), und jede Theme-Variante, die eine Szene benennt
# (`theme_type_variation`), gibt es im Theme: Ein Tippfehler in einer Szene würde sonst still das
# Standard-Aussehen bekommen.

const THEME_PATH: String = "res://src/ui/theme.tres"
const SCENE_ROOT: String = "res://src"
## Ein Pixel der Pixelify Sans ist 1/11 der gezeichneten Schriftgröße: Nur wenn die gezeichnete
## Größe ein Vielfaches von 11 ist, liegen alle Striche auf ganzen Bildschirmpixeln, sonst werden
## sie ungleich dick.
const PIXEL_FONT_GRID: int = 11
const PIXEL_FONT_FILE: String = "res://assets/fonts/PixelifySans-Variable.ttf"
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"


func _list_scene_files(directory_path: String) -> Array[String]:
	return _list_files(directory_path, ".tscn")


## Alle Dateien mit dieser Endung unter `directory_path`, auch in Unterordnern.
func _list_files(directory_path: String, extension: String) -> Array[String]:
	var file_paths: Array[String] = []
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return file_paths
	for subdirectory_name in directory.get_directories():
		file_paths.append_array(_list_files(directory_path.path_join(subdirectory_name), extension))
	for file_name in directory.get_files():
		if file_name.ends_with(extension):
			file_paths.append(directory_path.path_join(file_name))
	return file_paths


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
		&"DimLabel",
		&"DangerLabel",
		&"SecondaryButton",
		&"NavButton",
		&"PrimaryButton",
		&"DangerButton",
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


# --- PRD UI-Überarbeitung, Etappe 2: ein ruhiges, einheitliches Theme ---


func test_body_text_has_one_size() -> void:
	# Vorher war Text ohne Variante 24 groß, gedimmter und hervorgehobener Text 21: Zwei Größen für
	# denselben Zweck wirkten unruhig.
	var theme := load(THEME_PATH) as Theme

	assert_eq(theme.default_font_size, 21)
	for label_type: StringName in [&"DimLabel", &"AccentLabel", &"DangerLabel", &"SlotLabel"]:
		assert_eq(
			theme.get_font_size(&"font_size", label_type),
			theme.default_font_size,
			String(label_type)
		)


func test_a_plain_button_is_calm_and_the_primary_button_carries_the_accent() -> void:
	var theme := load(THEME_PATH) as Theme
	var accent := theme.get_color(&"font_color", &"AccentLabel")

	var plain := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	var primary := theme.get_stylebox(&"normal", &"PrimaryButton") as StyleBoxFlat

	assert_eq(theme.get_type_variation_base(&"PrimaryButton"), &"Button")
	assert_not_null(primary, "PrimaryButton hat keinen eigenen Rahmen")
	assert_not_null(plain, "Button hat keinen Rahmen")
	if primary == null or plain == null:
		return
	assert_true(primary.bg_color.is_equal_approx(accent), "Hauptaktion in Smaragd")
	assert_false(plain.bg_color.is_equal_approx(accent), "ein Knopf ohne Variante ist ruhig")


func test_the_secondary_button_is_the_plain_button() -> void:
	# Seit der ruhige Knopf der Standard ist, hat `SecondaryButton` nichts Eigenes mehr.
	var theme := load(THEME_PATH) as Theme

	assert_eq(theme.get_type_variation_base(&"SecondaryButton"), &"Button")
	assert_false(theme.has_stylebox(&"normal", &"SecondaryButton"))
	assert_false(theme.has_color(&"font_color", &"SecondaryButton"))


func test_check_buttons_have_their_own_quiet_look() -> void:
	# Ohne eigene Rahmen erbten Schalter die Rahmen von `Button` ("Ton aus" sah aus wie eine
	# Hauptaktion).
	var theme := load(THEME_PATH) as Theme

	for check_type: StringName in [&"CheckButton", &"CheckBox"]:
		assert_true(theme.has_stylebox(&"normal", check_type), String(check_type))
		var normal := theme.get_stylebox(&"normal", check_type) as StyleBoxFlat
		assert_not_null(normal, String(check_type))
		if normal == null:
			continue
		assert_false(normal.draw_center, "%s ohne Füllung" % check_type)
		assert_true(theme.has_stylebox(&"focus", check_type), "%s mit Fokusring" % check_type)


func test_check_buttons_use_lucide_symbols_in_the_accent_color() -> void:
	# Die Standardsymbole von Godot sind dunkelgrau und verschwinden auf dem dunklen Grund.
	var theme := load(THEME_PATH) as Theme
	var accent := theme.get_color(&"font_color", &"AccentLabel")
	var checked_colors: Dictionary[StringName, StringName] = {
		&"CheckButton": &"button_checked_color", &"CheckBox": &"checkbox_checked_color"
	}

	for check_type in checked_colors:
		for icon_name: StringName in [&"checked", &"unchecked"]:
			assert_true(theme.has_icon(icon_name, check_type), "%s/%s" % [check_type, icon_name])
			if not theme.has_icon(icon_name, check_type):
				continue
			assert_string_starts_with(
				theme.get_icon(icon_name, check_type).resource_path, "res://assets/icons/lucide/"
			)
		assert_true(theme.get_color(checked_colors[check_type], check_type).is_equal_approx(accent))


func test_the_danger_button_speaks_in_the_danger_color() -> void:
	var theme := load(THEME_PATH) as Theme
	var danger := theme.get_color(&"font_color", &"DangerLabel")

	var normal := theme.get_stylebox(&"normal", &"DangerButton") as StyleBoxFlat

	assert_eq(theme.get_type_variation_base(&"DangerButton"), &"Button")
	assert_not_null(normal, "DangerButton hat keinen eigenen Rahmen")
	if normal == null:
		return
	var border := normal.border_color
	assert_true(Color(border.r, border.g, border.b).is_equal_approx(danger), "Rand in Gefahr-Rot")
	assert_true(theme.get_color(&"font_color", &"DangerButton").is_equal_approx(danger))


func test_every_variation_of_the_theme_is_used() -> void:
	# Aufräumen: Eine Variante, die keine Szene und kein Skript nennt, ist toter Code.
	var theme := load(THEME_PATH) as Theme
	var source_texts: Array[String] = []
	for source_path in _list_files(SCENE_ROOT, ".tscn") + _list_files(SCENE_ROOT, ".gd"):
		source_texts.append(FileAccess.get_file_as_string(source_path))
	var all_sources := "\n".join(source_texts)

	for type_name in theme.get_type_list():
		if theme.get_type_variation_base(type_name) == &"":
			continue
		assert_true(
			all_sources.contains('&"%s"' % type_name),
			"Theme-Variante %s wird nirgends benutzt" % type_name
		)


# --- Wunsch von Daniel (05.12.2026): Pixelschrift für Überschriften, Inter für Fließtext ---


func test_headings_use_the_pixel_font_in_sharp_sizes_and_full_weights() -> void:
	var theme := load(THEME_PATH) as Theme
	var weight_tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	var content_scale := (load(INTERFACE_CONFIG_PATH) as InterfaceConfig).base_content_scale

	for heading_type: StringName in [
		&"AppTitleLabel",
		&"DetailTitleLabel",
		&"ErrorTitleLabel",
		&"BannerLabel",
	]:
		var heading_font := theme.get_font(&"font", heading_type) as FontVariation
		assert_not_null(heading_font, String(heading_type))
		if heading_font == null:
			continue
		assert_eq(heading_font.base_font.resource_path, PIXEL_FONT_FILE, String(heading_type))
		# Gezeichnet wird mit Schriftgröße × Maßstab des Fensters (UI-Größe 100 %).
		var drawn_px := theme.get_font_size(&"font_size", heading_type) * content_scale
		var font_pixels := drawn_px / PIXEL_FONT_GRID
		assert_almost_eq(font_pixels, roundf(font_pixels), 0.05, String(heading_type))
		# Zwischenstärken liegen nicht auf dem Pixelraster; fett ist der Meister bei 700.
		assert_eq(int(heading_font.variation_opentype[weight_tag]), 700, String(heading_type))
		# Pfeile, Symbole und Emojis fehlen in der Pixelschrift: Inter springt ein.
		assert_false(heading_font.fallbacks.is_empty(), String(heading_type))


func test_body_text_and_numbers_stay_in_inter() -> void:
	# In der Pixelschrift sehen „5“ und „S“, „c“ und „o“, „B“ und „8“ klein fast gleich aus; die
	# kleinen Bereichstitel in Großbuchstaben (PanelTitleLabel) und Überschriften mit Zahlen
	# (ValueTitleLabel: Charakter-Level, Profilwerte, Dungeon-Stufe) bleiben deshalb bei Inter.
	var theme := load(THEME_PATH) as Theme
	var inter := load("res://assets/fonts/Inter-Variable.ttf") as FontFile

	for body_type: StringName in [
		&"Label",
		&"PanelTitleLabel",
		&"ValueTitleLabel",
		&"HeadlineAccentLabel",
		&"HudTimerLabel",
		&"TooltipLabel",
	]:
		var body_font := theme.get_font(&"font", body_type) as FontVariation
		assert_eq(body_font.base_font, inter, String(body_type))
	var pixel := load(PIXEL_FONT_FILE) as FontFile
	assert_eq(pixel.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED)
	assert_eq(pixel.hinting, TextServer.HINTING_NONE)
