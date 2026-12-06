extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.2, Etappe 5): Die Kurzzeile unter dem
# Herstellen-Knopf nennt die Chancen für das gewählte Rezept und den Mitleids-Stand. Erwartet
# aus dem PRD, nicht aus dem Code: Meisterwerk 3 %, Kunstwerk 0,1 % (feste Werte, seit die
# Stationen kein Level mehr haben, Daniel 06.12.2026).
# Mitleid: spätestens die 30. Herstellung ist mindestens Meisterwerk, "in 30" bei Zähler 0.

var _config: QualityConfig


func before_all() -> void:
	_config = load("res://src/config/crafting/quality_config.tres") as QualityConfig


func test_the_line_shows_the_fixed_chances_and_the_pity() -> void:
	var line := QualityRecipeLine.build(_config, 0)

	assert_eq(line, "Meisterwerk 3 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 30")


func test_the_pity_part_counts_down_with_the_counter() -> void:
	assert_string_contains(QualityRecipeLine.build(_config, 12), "garantiert Meisterwerk in 18")
	assert_string_contains(QualityRecipeLine.build(_config, 29), "garantiert Meisterwerk in 1")


func test_without_pity_the_line_has_only_the_chances() -> void:
	var config := _config.duplicate() as QualityConfig
	config.pity_enabled = false

	var line := QualityRecipeLine.build(config, 0)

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
