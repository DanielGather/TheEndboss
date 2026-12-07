extends GutTest

# Item-Umbau Teil 3, Etappe 8 (PRD Boss-Ressourcen und Unikate 7, Regel 8 und 12): die Texte der
# Seite „Unikate“. Alle `.tres` laden und sind gültig; die Seite hängt an der
# `DungeonInfoUiConfig`; die Begriffe Unikat und Selbstbrand stehen da; leere Texte, Vorlagen ohne
# Platzhalter und Begriffe ohne Erklärung meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const RULES_TEXTS: DungeonInfoUiConfig = preload(
	"res://src/config/dungeon/dungeon_info_ui_config.tres"
)


func test_all_unique_info_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, UniqueInfoConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq(
			(config as UniqueInfoConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_rules_texts_reach_the_page() -> void:
	assert_not_null(RULES_TEXTS.unique_info)
	assert_eq(RULES_TEXTS.validate(), [] as Array[String])


func test_the_two_terms_of_the_page_are_there() -> void:
	var names: Array[String] = []
	for term in RULES_TEXTS.unique_info.terms:
		names.append(term.term)

	assert_eq(names, ["Unikat", "Selbstbrand"] as Array[String])


func test_empty_texts_missing_placeholders_and_bad_terms_are_reported() -> void:
	var config := UniqueInfoConfig.new()
	config.rules_heading = " "
	config.piece_guarantee_format = "Garantie: {count}"
	config.self_burn_lines = [] as Array[String]
	config.rules_lines = ["Ohne Essenz."] as Array[String]
	config.terms = [StatTermDef.new()]

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "rules_heading")
	assert_string_contains(problems, "piece_guarantee_format")
	assert_string_contains(problems, "self_burn_lines")
	assert_string_contains(problems, "rules_lines braucht {essence}")
	assert_string_contains(problems, "terms[0]")


func test_without_terms_the_config_is_invalid() -> void:
	assert_string_contains(" ".join(UniqueInfoConfig.new().validate()), "terms")


func test_a_rules_text_with_a_broken_unique_page_is_invalid() -> void:
	var rules := RULES_TEXTS.duplicate() as DungeonInfoUiConfig
	rules.unique_info = UniqueInfoConfig.new()

	assert_string_contains(" ".join(rules.validate()), "unique_info")


func test_the_new_terms_stand_only_once_in_all_configs() -> void:
	# Teil 2 nannte den Ausgang des Verderbens „Überladen (Ausrüstung)“, weil die Runen schon ein
	# „Überladen“ haben: Ein Begriff mit gleichem Namen hätte zwei „i“ mit verschiedenem Inhalt.
	var counts: Dictionary[String, int] = {}
	for path in ResourceScan._list_tres_files(CONFIG_DIRECTORY):
		for line in FileAccess.get_file_as_string(path).split(String.chr(10)):
			if line.begins_with('term = "'):
				var term_name := line.trim_prefix('term = "').trim_suffix('"')
				counts[term_name] = counts.get(term_name, 0) + 1
	for term_name: String in [
		"Unikat", "Selbstbrand", "Nachglühen", "Festhalten", "Übertragen", "Auswählen"
	]:
		assert_eq(counts.get(term_name, 0), 1, term_name)
