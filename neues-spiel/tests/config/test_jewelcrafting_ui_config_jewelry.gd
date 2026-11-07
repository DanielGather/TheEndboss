extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 6): die Texte für Schmuck im Juwelier-Fenster.


func test_the_jewelry_group_and_the_stats_heading_have_texts() -> void:
	var config := JewelcraftingUiConfig.new()

	assert_eq(config.jewelry_group_title, "Schmuck")
	assert_eq(config.stats_heading, "Werte")
	assert_eq(config.validate(), [] as Array[String])


func test_an_empty_jewelry_group_title_or_stats_heading_is_rejected() -> void:
	var config := JewelcraftingUiConfig.new()
	config.jewelry_group_title = " "
	config.stats_heading = ""

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "jewelry_group_title")
	assert_string_contains(problems, "stats_heading")


func test_the_effect_part_of_the_craft_message_has_a_text() -> void:
	var config := JewelcraftingUiConfig.new()

	assert_eq(config.crafted_effect_format, "Effekt: %s.")
	assert_eq(config.validate(), [] as Array[String])


func test_an_effect_message_without_its_placeholder_is_rejected() -> void:
	var config := JewelcraftingUiConfig.new()
	config.crafted_effect_format = "Effekt"

	assert_string_contains(" ".join(config.validate()), "crafted_effect_format")
