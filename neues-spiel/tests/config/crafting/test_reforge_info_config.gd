extends GutTest

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 8, Regel 8 und 12): die Texte der Seite
# „Schmiede“. Alle `.tres` laden und sind gültig; die Seite hängt an der `DungeonInfoUiConfig`;
# die vier Begriffe des PRD stehen da; leere Texte, Vorlagen ohne Platzhalter und Begriffe ohne
# Erklärung meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const RULES_TEXTS: DungeonInfoUiConfig = preload(
	"res://src/config/dungeon/dungeon_info_ui_config.tres"
)


func test_all_reforge_info_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ReforgeInfoConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq(
			(config as ReforgeInfoConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_rules_texts_reach_the_page() -> void:
	assert_not_null(RULES_TEXTS.reforge_info)
	assert_eq(RULES_TEXTS.validate(), [] as Array[String])


# Seit Item-Umbau Teil 3, Etappe 8 dazu die vier Schritte mit Boss-Ressource.
func test_the_terms_of_both_prds_are_there() -> void:
	var names: Array[String] = []
	for term in RULES_TEXTS.reforge_info.terms:
		names.append(term.term)

	assert_eq(
		names,
		(
			[
				"Umschmieden",
				"Herkunfts-Grenze",
				"Überladen (Ausrüstung)",
				"Zerfall",
				"Nachglühen",
				"Festhalten",
				"Übertragen",
				"Auswählen",
			]
			as Array[String]
		)
	)


func test_empty_texts_missing_placeholders_and_bad_terms_are_reported() -> void:
	var config := ReforgeInfoConfig.new()
	config.intro_heading = " "
	config.reroll_cost_format = "Kosten: {count}"
	config.cap_lines = [] as Array[String]
	config.terms = [StatTermDef.new()]

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "intro_heading")
	assert_string_contains(problems, "reroll_cost_format")
	assert_string_contains(problems, "cap_lines")
	assert_string_contains(problems, "terms[0]")


func test_without_terms_the_config_is_invalid() -> void:
	assert_string_contains(" ".join(ReforgeInfoConfig.new().validate()), "terms")


func test_a_rules_text_with_a_broken_reforge_page_is_invalid() -> void:
	var rules := RULES_TEXTS.duplicate() as DungeonInfoUiConfig
	rules.reforge_info = ReforgeInfoConfig.new()

	assert_string_contains(" ".join(rules.validate()), "reforge_info")
