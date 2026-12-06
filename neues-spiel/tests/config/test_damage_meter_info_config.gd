extends GutTest

# Neu (PRD Damage-Meter A9, Etappe 8; Regel 8): Die Texte der Seite „Schadensstatistik“. Alle
# `.tres` laden und sind gültig; leere Texte und Begriffe ohne Erklärung meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const RULES_TEXTS: DungeonInfoUiConfig = preload(
	"res://src/config/dungeon/dungeon_info_ui_config.tres"
)


func test_all_damage_meter_info_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DamageMeterInfoConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq(
			(config as DamageMeterInfoConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_rules_texts_reach_the_meter_page() -> void:
	var texts := RULES_TEXTS

	assert_not_null(texts.damage_meter_info)


func test_empty_texts_and_terms_are_reported() -> void:
	var config := DamageMeterInfoConfig.new()
	config.intro_heading = " "
	config.intro_lines = [] as Array[String]
	var broken_term := StatTermDef.new()
	config.terms = [broken_term] as Array[StatTermDef]

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "intro_heading")
	assert_string_contains(problems, "intro_lines")
	assert_string_contains(problems, "terms[0]")


func test_problems_of_the_info_config_are_reported_by_the_rules_texts() -> void:
	var texts := RULES_TEXTS.duplicate() as DungeonInfoUiConfig
	texts.damage_meter_info = DamageMeterInfoConfig.new()

	assert_string_contains(" ".join(texts.validate()), "damage_meter_info: terms")


func test_without_info_config_the_rules_texts_stay_valid() -> void:
	# Testinhalte bauen `DungeonInfoUiConfig.new()`; ohne Texte hat die Seite keine Abschnitte.
	var texts := DungeonInfoUiConfig.new()

	assert_eq(texts.validate(), [] as Array[String])
	assert_eq(DamageMeterInfoBuilder.build(texts).size(), 0)
