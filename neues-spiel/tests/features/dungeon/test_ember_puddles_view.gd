extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 7, Etappe 10): Der Boden der Rune Verweilen glüht und pulsiert
# langsam; die Pfützen von Glutsamen glühen nicht (`glow_alpha` 0). Werte aus der echten Config:
# Verweilen `glow_alpha` 0,35, 1,5 Schläge je Sekunde, Schwankung 0,35.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"


func _puddle(spec: FirePuddleParams, age_ms: float) -> EmberPuddle:
	var puddle := EmberPuddle.new()
	puddle.spec = spec
	puddle.position = Vector2.ZERO
	puddle.radius_px = 150.0
	puddle.duration_ms = spec.duration_ms
	puddle.remaining_ms = spec.duration_ms - age_ms
	return puddle


func test_the_lingering_ground_glows_and_pulses() -> void:
	var catalog := load(CATALOG_PATH) as RuneCatalog
	var effect := catalog.get_support_rune(&"lingering").get_effect(1) as LingeringAreaEffect
	var spec := effect.ground

	# Bei 0 s steht der Sinus auf 0: Welle 0,5, also 0,35 × (1 − 0,35 × 0,5).
	assert_almost_eq(
		EmberPuddlesView.get_glow_alpha(_puddle(spec, 0.0)), 0.35 * (1.0 - 0.35 * 0.5), 0.0001
	)
	# Nach einem Sechstel Sekunde (Viertel einer Schwingung bei 1,5/s) ist die Welle oben: 0,35 × 0,65.
	assert_almost_eq(
		EmberPuddlesView.get_glow_alpha(_puddle(spec, 1000.0 / 6.0)), 0.35 * 0.65, 0.0001
	)
	var view := EmberPuddlesView.new()
	add_child_autofree(view)
	view.show_puddles([_puddle(spec, 100.0)] as Array[EmberPuddle])
	assert_eq(view.get_shown_count(), 1)


func test_ember_seed_puddles_do_not_glow() -> void:
	var spec := FirePuddleParams.new()

	assert_eq(EmberPuddlesView.get_glow_alpha(_puddle(spec, 0.0)), 0.0)
	assert_eq(spec.validate(), [] as Array[String])
