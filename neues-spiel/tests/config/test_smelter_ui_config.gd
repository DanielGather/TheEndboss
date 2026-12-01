extends GutTest

# Neu (PRD Inventar 5.2, Regel 8): `SmelterUiConfig`, die Texte des Schmelzofen-Fensters. Die echte
# `.tres` ist gültig und trägt die Texte des PRD; die Selbstprüfung verlangt jeden Text und seine
# Platzhalter.

const CONFIG_PATH: String = "res://src/config/smelter_ui_config.tres"


func test_the_real_config_is_valid_and_has_the_texts_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as SmelterUiConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.fill_button_text, "Alles Erz einfüllen")
	assert_eq(config.smelt_one_button_text, "1 Barren")
	assert_eq(config.smelt_all_format, "Alles schmelzen · {ingots} Barren")
	assert_eq(config.empty_button_text, "Ausgabe → Lager")
	assert_eq(config.output_full_text, "Ausgabe voll – erst leeren")


func test_every_text_has_to_be_set() -> void:
	var config := SmelterUiConfig.new()
	config.fill_button_text = " "
	config.output_full_text = ""

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "fill_button_text")
	assert_string_contains(problems, "output_full_text")


func test_the_formats_need_their_placeholders() -> void:
	var config := SmelterUiConfig.new()
	config.info_format = "Im Ofen"
	config.rule_format = "Regel"
	config.smelted_format = "geschmolzen"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "info_format braucht den Platzhalter {ingots}")
	assert_string_contains(problems, "rule_format braucht den Platzhalter {coal_ore}")
	assert_string_contains(problems, "smelted_format")
