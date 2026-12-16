extends GutTest

# Regel 8: Config-Test des Berufungs-Fensters (PRD Berufungen und Passivbaum 4.5, Etappe 4), lädt
# jede `.tres` der Klasse und ruft `validate()`; dazu die Texte der Karten aus dem Katalog (der
# Text eines Knotens steht nur einmal in der Config, die Karte kürzt ihn auf einen Satz).

const CONFIG_DIRECTORY: String = "res://src/config"
const UI_CONFIG_PATH: String = "res://src/config/meta/vocations/vocation_ui_config.tres"
const CATALOG_PATH: String = "res://src/config/meta/vocations/vocation_catalog.tres"


func test_all_vocation_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, VocationUiConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq(
			(config as VocationUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_a_broken_config_names_its_problems() -> void:
	var config := load(UI_CONFIG_PATH).duplicate() as VocationUiConfig
	config.title_text = ""
	config.rise_s = 10.0
	config.core_radius_px = 1.0
	config.next_point_format = "Nächster Punkt"
	config.next_point_locked_format = ""

	var problems := config.validate()

	assert_has(problems, "title_text fehlt.")
	assert_has(problems, "rise_s darf nicht länger als show_duration_s sein.")
	assert_has(problems, "core_radius_px muss mindestens node_radius_px sein.")
	assert_has(problems, "next_point_format braucht {conditions}.")
	assert_has(problems, "next_point_locked_format fehlt.")


func test_every_core_rule_fits_on_the_card_in_one_sentence() -> void:
	var catalog := load(CATALOG_PATH) as VocationCatalog
	var expected: Dictionary[StringName, String] = {
		&"scheiterhaufen": "Brand stapelt ohne Obergrenze.",
		&"feuertod": "Brennende Gegner explodieren beim Tod.",
		&"sturmfront": "Schock springt über.",
		&"schmerzrausch": "Schaden steigt mit fehlendem Leben.",
		&"ueberfluss": "Überheilung wird zu Barriere.",
	}
	for vocation in catalog.vocations:
		for node_def in vocation.nodes:
			if not node_def.is_core:
				continue
			var summary := node_def.get_summary()
			assert_true(summary.ends_with("."), summary)
			assert_eq(summary.count("."), 1, "ein Satz: %s" % summary)
			if expected.has(node_def.id):
				assert_eq(summary, expected[node_def.id])


func test_the_lock_names_the_boss_and_each_vocation_has_its_own_look() -> void:
	var catalog := load(CATALOG_PATH) as VocationCatalog
	var accents: Array[Color] = []
	var emblems: Array[VocationDef.Emblem] = []

	assert_true(catalog.locked_format.contains("{boss}"))
	for vocation in catalog.vocations:
		assert_false(accents.has(vocation.accent_color), "Akzent doppelt: %s" % vocation.id)
		assert_false(emblems.has(vocation.emblem), "Zeichen doppelt: %s" % vocation.id)
		accents.append(vocation.accent_color)
		emblems.append(vocation.emblem)


func test_a_catalog_without_boss_in_the_lock_text_is_invalid() -> void:
	var catalog := VocationFixture.catalog()
	catalog.locked_format = "Gesperrt."

	assert_has(catalog.validate(), "locked_format braucht {boss}.")
