extends GutTest

# Portiert aus DungeonStartScreen.tsx, DungeonHud.tsx, LevelUpOverlay.tsx und
# DungeonResultScreen.tsx (TheIdle), ohne TS-Test (die Referenz schreibt die Texte fest in die
# Komponenten): "Dungeon", "Dungeon betreten", "HP: 87 / 100", "Level 2 · 3 / 15 EXP", "Welle 3",
# "Level Up!", "Geschafft!", "Niederlage", "Dauer überlebt: …", "Erreichtes Level: …", "Kills: …",
# "Beute:", "3× Kupfererz", "Zurück". Neu: Start-Hinweis mit Tasten aus der InputMap und dem
# automatischen Zielen, Gegnerzahl, Schaden, "Keine Beute", "Wiederholen", Hinweis im Overlay.
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"


func _config() -> DungeonUiConfig:
	return load(UI_CONFIG_PATH) as DungeonUiConfig


func test_all_dungeon_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DungeonUiConfig)

	assert_gt(all_configs.size(), 0, "Keine DungeonUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as DungeonUiConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_texts_of_the_reference_project() -> void:
	var config := _config()

	assert_eq(config.start_title, "Dungeon")
	assert_eq(config.enter_button, "Dungeon betreten")
	assert_eq(config.hp_format.format({"hp": "87", "max_hp": "100"}), "HP: 87 / 100")
	assert_eq(
		config.xp_format.format({"level": "2", "xp": "3", "threshold": "15"}),
		"Level 2 · 3 / 15 EXP"
	)
	assert_eq(config.wave_format.format({"wave": "3"}), "Welle 3")
	assert_eq(config.level_up_title, "Level Up!")
	assert_eq(config.victory_title, "Geschafft!")
	assert_eq(config.defeat_title, "Niederlage")
	assert_eq(config.duration_format.format({"time": "1:05"}), "Dauer überlebt: 1:05")
	assert_eq(config.level_format.format({"level": "3"}), "Erreichtes Level: 3")
	assert_eq(config.result_kills_format.format({"kills": "12"}), "Kills: 12")
	assert_eq(config.loot_heading, "Beute:")
	assert_eq(
		config.loot_entry_format.format({"quantity": "3", "name": "Kupfererz"}), "3× Kupfererz"
	)
	assert_eq(config.back_button, "Zurück")


func test_the_start_text_says_that_the_fireball_aims_by_itself_and_names_the_keys() -> void:
	var intro := _config().start_intro_format.format({"move": "WASD", "pause": "Esc"})

	assert_string_contains(intro, "Bewegen: WASD")
	assert_string_contains(intro, "Pause: Esc")
	assert_string_contains(intro, "zielt von selbst")
	assert_string_contains(intro, "automatisch auf den jeweils nächsten Gegner")


func test_the_real_config_has_the_new_texts_of_the_godot_version() -> void:
	var config := _config()

	assert_eq(config.retry_button, "Wiederholen")
	assert_eq(config.enemies_format.format({"enemies": "25"}), "Gegner 25")
	assert_eq(config.damage_format.format({"damage": "1.234"}), "Schaden: 1.234")
	assert_eq(config.no_loot_text, "Keine Beute eingesammelt.")
	assert_not_null(config.strength_texts)


func test_a_default_config_with_strength_texts_has_no_problems() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()

	assert_eq(config.validate(), [] as Array[String])


func test_missing_strength_texts_are_rejected() -> void:
	assert_string_contains(" ".join(DungeonUiConfig.new().validate()), "strength_texts")


func test_a_problem_of_the_strength_texts_is_reported_with_a_prefix() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()
	config.strength_texts.piercing_format = "Durchschlag"

	assert_string_contains(" ".join(config.validate()), "strength_texts: piercing_format")


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()
	config.hp_format = "HP: {hp}"

	assert_string_contains(" ".join(config.validate()), "hp_format")
	assert_string_contains(" ".join(config.validate()), "{max_hp}")


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in ["start_title", "enter_button", "retry_button", "no_loot_text"]:
		var config := DungeonUiConfig.new()
		config.strength_texts = UpgradeStrengthTexts.new()
		config.set(property_name, "")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_sizes_of_zero_or_less_are_rejected() -> void:
	for property_name: String in ["level_up_card_min_width_px", "loot_icon_size_px"]:
		var config := DungeonUiConfig.new()
		config.strength_texts = UpgradeStrengthTexts.new()
		config.set(property_name, 0)

		assert_string_contains(" ".join(config.validate()), property_name)
