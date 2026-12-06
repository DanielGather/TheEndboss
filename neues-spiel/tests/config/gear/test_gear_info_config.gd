extends GutTest

# Neu (PRD Item-Affixe 8, Etappe 11; Regel 8): die Texte der Seite „Ausrüstung und Affixe“. Alle
# `.tres` laden und sind gültig; leere Texte, Vorlagen ohne Platzhalter, ein Beispiel außerhalb der
# Tiers und Begriffe ohne Erklärung meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const RULES_TEXTS: DungeonInfoUiConfig = preload(
	"res://src/config/dungeon/dungeon_info_ui_config.tres"
)


func test_all_gear_info_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, GearInfoConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq((config as GearInfoConfig).validate(), [] as Array[String], config.resource_path)


func test_the_rules_texts_reach_the_page() -> void:
	assert_not_null(RULES_TEXTS.gear_info)
	assert_eq(RULES_TEXTS.validate(), [] as Array[String])


func test_the_five_terms_are_there() -> void:
	var names: Array[String] = []
	for term in RULES_TEXTS.gear_info.terms:
		names.append(term.term)

	assert_eq(names, ["Grundwert", "Affix", "Tier", "Wurf", "Qualität"] as Array[String])


func test_empty_texts_missing_placeholders_and_a_bad_example_are_reported() -> void:
	var config := GearInfoConfig.new()
	config.build_heading = " "
	config.pool_line_format = "{slot}: {bases}"
	config.example_tier = 7
	config.example_roll_t = 1.5
	config.terms = [StatTermDef.new()]

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "build_heading")
	assert_string_contains(problems, "pool_line_format")
	assert_string_contains(problems, "example_tier")
	assert_string_contains(problems, "example_roll_t")
	assert_string_contains(problems, "terms[0]")
