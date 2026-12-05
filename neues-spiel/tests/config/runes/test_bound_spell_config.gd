extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.2, Etappe 10): Wie stark und wie lange ein ausgelöster
# gebundener Zauber wirkt, steht in der `BoundSpellConfig` des Runen-Katalogs und prüft sich selbst.

const CONFIG_PATH: String = "res://src/config/runes/bound_spell_config.tres"
const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"


func test_the_config_has_the_values_of_the_prd_and_is_valid() -> void:
	var config := load(CONFIG_PATH) as BoundSpellConfig

	assert_not_null(config)
	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.triggered_damage_percent, 60.0)
	assert_almost_eq(config.get_damage_factor(), 0.6, 0.0001)
	assert_eq(config.beam_duration_ms, 1000.0)
	assert_eq(config.spirit_lifetime_ms, 6000.0)
	assert_eq(config.max_extra_spirits, 2)


func test_the_rune_catalog_carries_the_config() -> void:
	var catalog := load(CATALOG_PATH) as RuneCatalog

	assert_eq(catalog.bound_spell.resource_path, CONFIG_PATH)
	assert_eq(catalog.validate(), [] as Array[String])


func test_invalid_values_are_reported() -> void:
	var config := BoundSpellConfig.new()
	config.triggered_damage_percent = 0.0
	config.beam_duration_ms = 0.0
	config.spirit_lifetime_ms = -1.0
	config.max_extra_spirits = 0
	config.info = TriggerInfoConfig.new()

	assert_eq(config.validate().size(), 4)


# Etappe 12: Ohne die Texte der Seite „Zweitzauber und Auslöser“ ist die Config unvollständig.
func test_missing_texts_of_the_rules_page_are_reported() -> void:
	var config := BoundSpellConfig.new()

	assert_eq(config.validate(), ["info fehlt."] as Array[String])


func test_a_catalog_without_the_config_is_invalid() -> void:
	var catalog := (load(CATALOG_PATH) as RuneCatalog).duplicate() as RuneCatalog
	catalog.bound_spell = null

	assert_true(catalog.validate().has("bound_spell fehlt."))
