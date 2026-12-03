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

	assert_eq(config.enter_button, "Dungeon betreten")
	assert_eq(config.hp_format.format({"hp": "87", "max_hp": "100"}), "HP: 87 / 100")
	assert_eq(
		config.xp_format.format({"level": "2", "xp": "3", "threshold": "15"}),
		"Level 2 · 3 / 15 EXP"
	)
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
	for property_name: String in [
		"panel_title", "enter_button", "retry_button", "no_loot_text", "tile_lock_symbol"
	]:
		var config := DungeonUiConfig.new()
		config.strength_texts = UpgradeStrengthTexts.new()
		config.set(property_name, "")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_sizes_of_zero_or_less_are_rejected() -> void:
	for property_name: String in [
		"level_up_card_min_width_px", "loot_icon_size_px", "tile_record_lines"
	]:
		var config := DungeonUiConfig.new()
		config.strength_texts = UpgradeStrengthTexts.new()
		config.set(property_name, 0)

		assert_string_contains(" ".join(config.validate()), property_name)


func test_the_three_kinds_have_different_texts_and_colors() -> void:
	var config := DungeonUiConfig.new()
	var texts: Array[String] = []
	var colors: Array[Color] = []
	for kind: UpgradeKind.Kind in UpgradeKind.Kind.values():
		texts.append(config.get_kind_text(kind))
		colors.append(config.get_kind_color(kind))

	assert_eq(texts.size(), 3)
	assert_ne(texts[0], texts[1])
	assert_ne(texts[1], texts[2])
	assert_ne(colors[0], colors[1])
	assert_ne(colors[1], colors[2])


func test_an_empty_kind_text_or_a_negative_gap_is_rejected() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()
	config.upgrade_kind_stat_boost_text = ""
	config.level_up_card_gap_px = -1

	var problems := " ".join(config.validate())
	assert_string_contains(problems, "upgrade_kind_stat_boost_text")
	assert_string_contains(problems, "level_up_card_gap_px")


func _option_with_limit(max_picks: int) -> AbilityUpgradeOption:
	var option := AbilityUpgradeOption.new()
	option.max_picks_per_run = max_picks
	return option


func test_a_limited_option_shows_how_many_picks_are_left() -> void:
	var config := DungeonUiConfig.new()

	assert_eq(config.get_picks_text(_option_with_limit(3), 0), "Noch 3 von 3 Wahlen")
	assert_eq(config.get_picks_text(_option_with_limit(3), 1), "Noch 2 von 3 Wahlen")


func test_the_last_pick_and_an_unlimited_option_have_their_own_text() -> void:
	var config := DungeonUiConfig.new()

	assert_eq(config.get_picks_text(_option_with_limit(3), 2), config.picks_last_text)
	assert_eq(config.get_picks_text(_option_with_limit(1), 0), config.picks_last_text)
	assert_eq(config.get_picks_text(_option_with_limit(0), 7), config.picks_unlimited_text)


func test_the_pick_template_needs_its_placeholders() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()
	config.picks_remaining_format = "Noch {remaining}"

	assert_string_contains(" ".join(config.validate()), "{max}")


# --- Stufenwahl mit Pfeilen und Detailfenster (PRD UI-Überarbeitung, Etappe 7) ---


func test_the_tier_arrows_have_their_texts() -> void:
	var config := _config()

	assert_eq(config.tier_label_format.format({"tier": "3"}), "Stufe 3")
	assert_eq(config.tier_down_tooltip, "Eine Stufe leichter")
	assert_eq(config.tier_up_tooltip, "Eine Stufe schwerer")
	assert_eq(
		config.tier_up_locked_tooltip_format.format({"tier": "2", "next": "3"}),
		"Schaffe Stufe 2, um Stufe 3 zu öffnen."
	)
	assert_eq(config.tier_max_tooltip_format.format({"tier": "4"}), "Stufe 4 ist die höchste.")
	assert_eq(config.rules_button, "Alle Regeln")
	assert_gt(config.detail_left_width_px, 0)


func test_tier_arrow_templates_need_their_placeholders() -> void:
	var config := DungeonUiConfig.new()
	config.strength_texts = UpgradeStrengthTexts.new()
	config.tier_up_locked_tooltip_format = "Gesperrt"
	config.tier_max_tooltip_format = "Ende"
	config.detail_left_width_px = 0

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "tier_up_locked_tooltip_format")
	assert_string_contains(problems, "tier_max_tooltip_format")
	assert_string_contains(problems, "detail_left_width_px")


# PRD GUI-Untermenüs P8: Überschrift der Gruppe Stufe und das Bild im Kopf des Detailfensters.


func test_the_detail_window_has_its_tier_heading_and_portrait_sizes() -> void:
	var config := _config()

	assert_eq(config.tier_group_heading, "Stufe")
	assert_gt(config.detail_portrait_size_px, 0)
	assert_lt(config.detail_portrait_size_px, config.tile_portrait_height_px, "kleiner als Kachel")
	assert_gt(config.detail_portrait_zoom, 0.0)


func test_an_empty_tier_heading_or_a_portrait_size_of_zero_is_rejected() -> void:
	var cases: Dictionary[String, Variant] = {
		"tier_group_heading": "", "detail_portrait_size_px": 0, "detail_portrait_zoom": 0.0
	}
	for property_name in cases:
		var config := DungeonUiConfig.new()
		config.strength_texts = UpgradeStrengthTexts.new()
		config.set(property_name, cases[property_name])

		assert_string_contains(" ".join(config.validate()), property_name)
