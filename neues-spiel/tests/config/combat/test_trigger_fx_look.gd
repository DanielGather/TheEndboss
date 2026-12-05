extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.5, Etappe 12): Die Optik der Auslöser (Lichtfaden,
# Aufleuchten am Stab, Widerhall, Nova des Todesfunkens, Überladung) steht in einer eigenen
# Look-Resource am Runen-Katalog (Regel 8). Die echte .tres lädt und ist gültig; ungültige Werte
# erzeugen je eine Meldung, auch über den Katalog.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"


func test_the_catalog_has_a_valid_trigger_look() -> void:
	var catalog := load(CATALOG_PATH) as RuneCatalog

	assert_not_null(catalog.trigger_look)
	assert_eq(catalog.trigger_look.validate(), [] as Array[String])
	assert_eq(catalog.validate(), [] as Array[String])


func test_the_default_look_is_valid() -> void:
	assert_eq(TriggerFxLook.new().validate(), [] as Array[String])


func test_a_broken_look_is_reported() -> void:
	var look := TriggerFxLook.new()
	look.thread_travel_ms = 0.0
	look.thread_core_width_px = 0.0
	look.thread_glow_alpha = 1.5
	look.flare_ms = -1.0
	look.echo_ms = 0.0
	look.nova_ms = 0.0
	look.overcharge_ms = 0.0
	look.max_effects = 0
	look.max_sparks = -1

	assert_eq(look.validate().size(), 9, str(look.validate()))


func test_a_catalog_without_trigger_look_is_reported() -> void:
	var catalog := (load(CATALOG_PATH) as RuneCatalog).duplicate() as RuneCatalog
	catalog.trigger_look = null

	assert_string_contains(" ".join(catalog.validate()), "trigger_look")
