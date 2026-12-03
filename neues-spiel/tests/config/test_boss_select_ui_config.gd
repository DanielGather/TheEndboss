extends GutTest

# Neu, ohne Vorbild in TheIdle: die Texte der Boss-Auswahl. Regel 8: Config-Test, der alle `.tres`
# der Klasse lädt und `validate()` aufruft, plus die Texte. Die Namen der Bosse stehen nicht hier,
# sondern bei den Bossen (`BossEncounterConfig.display_name`).

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/boss_select_ui_config.tres"

const TEXT_PROPERTIES: Array[String] = [
	"title",
	"intro",
	"not_loaded_text",
	"fight_button",
	"no_tiers_text",
	"no_tiers_badge_text",
	"no_tiers_hint",
]


func test_all_boss_select_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossSelectUiConfig)

	assert_gt(all_configs.size(), 0, "Keine BossSelectUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as BossSelectUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_texts() -> void:
	var config := load(CONFIG_PATH) as BossSelectUiConfig
	assert_not_null(config, "%s lässt sich nicht als BossSelectUiConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.title, "Boss-Auswahl")
	assert_eq(config.fight_button, "Kampf beginnen")
	assert_eq(config.record_format % [5, 2], "Versuche: 5  ·  Siege: 2")
	assert_eq(config.no_tiers_text, "Ohne Stufen")
	assert_eq(config.tile_record_lines, 2)


func test_every_empty_text_is_rejected() -> void:
	for property_name in TEXT_PROPERTIES:
		var config := BossSelectUiConfig.new()
		config.set(property_name, "   ")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_the_record_text_needs_two_number_placeholders() -> void:
	var config := BossSelectUiConfig.new()

	config.record_format = "Versuche: %d"
	assert_string_contains(" ".join(config.validate()), "record_format")

	config.record_format = "%d, %d, %d"
	assert_string_contains(" ".join(config.validate()), "record_format")


func test_a_default_config_with_rating_texts_is_valid() -> void:
	# PRD Balancing-Leiter 7.4: Die Bewertung nimmt Wörter und Farben aus dem Dungeon.
	var config := BossSelectUiConfig.new()
	assert_eq(config.validate(), ["rating_ui fehlt."] as Array[String])

	config.rating_ui = DungeonUiConfig.new()
	assert_eq(config.validate(), [] as Array[String])


func test_a_tier_text_without_its_placeholder_is_rejected() -> void:
	var config := BossSelectUiConfig.new()
	config.rating_ui = DungeonUiConfig.new()
	config.tier_locked_tooltip_format = "Gesperrt"
	config.tier_button_min_size_px = 0

	var problems := config.validate()

	assert_true(problems.has("tier_locked_tooltip_format braucht den Platzhalter {tier}."))
	assert_true(problems.has("tier_locked_tooltip_format braucht den Platzhalter {previous}."))
	assert_true(problems.has("tier_button_min_size_px muss mindestens 1 sein (ist 0)."))


func test_the_best_time_text_needs_one_text_placeholder() -> void:
	var config := BossSelectUiConfig.new()

	config.best_time_format = "Bestzeit"
	assert_string_contains(" ".join(config.validate()), "best_time_format")

	config.best_time_format = "%s und %s"
	assert_string_contains(" ".join(config.validate()), "best_time_format")


func test_the_best_time_text_shows_the_time() -> void:
	assert_eq(BossSelectUiConfig.new().best_time_format % "1:30", "Bestzeit: 1:30")


# --- Kacheln (PRD UI-Überarbeitung, Etappe 5) ---


func test_the_tiles_have_their_texts_and_sizes() -> void:
	var config := load(CONFIG_PATH) as BossSelectUiConfig

	assert_eq(config.tile_tier_format.format({"tier": "2", "count": "4"}), "Stufe 2 / 4")
	assert_gt(config.tile_min_width_px, 0)
	assert_gt(config.portrait_height_px, 0)
	assert_between(config.portrait_glow_alpha, 0.0, 1.0)


func test_a_tile_tier_text_without_its_placeholders_is_rejected() -> void:
	var config := (load(CONFIG_PATH) as BossSelectUiConfig).duplicate() as BossSelectUiConfig
	config.tile_tier_format = "Stufe"

	assert_string_contains(" ".join(config.validate()), "tile_tier_format")


func test_tile_sizes_of_zero_are_rejected() -> void:
	var config := (load(CONFIG_PATH) as BossSelectUiConfig).duplicate() as BossSelectUiConfig
	config.tile_min_width_px = 0
	config.portrait_height_px = 0
	config.portrait_glow_alpha = 1.5

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "tile_min_width_px")
	assert_string_contains(problems, "portrait_height_px")
	assert_string_contains(problems, "portrait_glow_alpha")


# --- Detailfenster (PRD UI-Überarbeitung, Etappe 6) ---


func test_the_detail_window_has_its_texts_and_sizes() -> void:
	var config := load(CONFIG_PATH) as BossSelectUiConfig

	assert_eq(config.abilities_tab_title, "Fähigkeiten")
	assert_eq(config.tier_label, "Stufe")
	assert_gt(config.detail_left_width_px, 0)
	assert_gt(config.detail_portrait_size_px, 0)
	assert_between(config.detail_info_columns, 1, 4)
	assert_eq(
		config.detail_portrait_zoom,
		1.0,
		"ganzzahlig, damit die Pixel scharf bleiben (P9: Kopf wie im Dungeon)"
	)
	assert_eq(config.affix_chip_color.a, 1.0)


func test_detail_sizes_out_of_range_are_rejected() -> void:
	var config := (load(CONFIG_PATH) as BossSelectUiConfig).duplicate() as BossSelectUiConfig
	config.detail_left_width_px = 0
	config.detail_portrait_size_px = 0
	config.detail_info_columns = 0
	config.detail_portrait_zoom = 0.5
	config.abilities_tab_title = ""

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "detail_left_width_px")
	assert_string_contains(problems, "detail_portrait_size_px")
	assert_string_contains(problems, "detail_info_columns")
	assert_string_contains(problems, "abilities_tab_title")
	assert_string_contains(problems, "detail_portrait_zoom")


func test_the_tile_needs_at_least_one_record_line() -> void:
	# PRD GUI-Untermenüs P15: So viele Zeilen hält die Bilanz frei (gleich hohe Kacheln).
	var config := BossSelectUiConfig.new()
	config.rating_ui = DungeonUiConfig.new()

	config.tile_record_lines = 0
	assert_string_contains(" ".join(config.validate()), "tile_record_lines")
