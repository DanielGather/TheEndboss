extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.2, Etappe 5): Die Kurzzeile unter dem
# Herstellen-Knopf nennt die Chancen für das gewählte Rezept und den Mitleids-Stand. Erwartet aus dem PRD, nicht aus
# dem Code: Chance = lerp(Start, Max, Abstand / 10). Meisterwerk 3 % bis 5 %, Kunstwerk 0,1 %.
# Kupferring (Rezept-Level 1) bei Juwelier-Level 6 hat 4 % Meisterwerk. Mitleid: spätestens die
# 30. Herstellung ist mindestens Meisterwerk, "in 30" bei Zähler 0.

var _config: QualityConfig


func before_all() -> void:
	_config = load("res://src/config/crafting/quality_config.tres") as QualityConfig


func test_at_the_recipe_level_the_line_shows_the_start_chances() -> void:
	var line := QualityRecipeLine.build(_config, 1, 1, 0)

	assert_eq(line, "Meisterwerk 3 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 30")


func test_five_levels_above_the_recipe_the_masterwork_chance_is_four_percent() -> void:
	var line := QualityRecipeLine.build(_config, 6, 1, 0)

	assert_string_contains(line, "Meisterwerk 4 %")


func test_ten_levels_above_the_recipe_the_masterwork_chance_is_at_its_maximum() -> void:
	var line := QualityRecipeLine.build(_config, 20, 1, 0)

	assert_string_contains(line, "Meisterwerk 5 %")


func test_the_pity_part_counts_down_with_the_counter() -> void:
	assert_string_contains(
		QualityRecipeLine.build(_config, 1, 1, 12), "garantiert Meisterwerk in 18"
	)
	assert_string_contains(
		QualityRecipeLine.build(_config, 1, 1, 29), "garantiert Meisterwerk in 1"
	)


func test_without_pity_the_line_has_only_the_chances() -> void:
	var config := _config.duplicate() as QualityConfig
	config.pity_enabled = false

	var line := QualityRecipeLine.build(config, 1, 1, 0)

	assert_eq(line, "Meisterwerk 3 % · Kunstwerk 0,1 %")


func test_crafts_until_pity_is_the_threshold_minus_the_counter() -> void:
	assert_eq(QualityRoll.get_crafts_until_pity(_config, 0), 30)
	assert_eq(QualityRoll.get_crafts_until_pity(_config, 29), 1)


func test_crafts_until_pity_is_zero_when_pity_is_off() -> void:
	var config := _config.duplicate() as QualityConfig
	config.pity_enabled = false

	assert_eq(QualityRoll.get_crafts_until_pity(config, 5), 0)


func test_the_new_display_texts_of_the_config_are_valid() -> void:
	assert_eq(_config.validate(), [] as Array[String])
