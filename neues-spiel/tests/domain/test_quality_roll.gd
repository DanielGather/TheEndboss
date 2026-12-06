extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3): die Ziehung des Kunstwerk-Effekts. Seit dem
# Item-Umbau (PRD Item-Affixe 5) würfelt kein Rezept mehr eine Qualität; Chancen, Mitleid und das
# erzwungene Ergebnis sind entfallen. Die Stufe eines Fundes prüft test_gear_find.gd.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_the_draw_walks_through_the_pool_by_weight() -> void:
	# Sechs Effekte mit Gewicht 1: jeder deckt ein Sechstel von 0 bis 1 ab, in Pool-Reihenfolge.
	assert_eq(QualityRoll.draw_effect(_pool, 0.0), "twin_fire")
	assert_eq(QualityRoll.draw_effect(_pool, 0.20), "ember_core")
	assert_eq(QualityRoll.draw_effect(_pool, 0.40), "spark_shield")
	assert_eq(QualityRoll.draw_effect(_pool, 0.55), "crit_ember")
	assert_eq(QualityRoll.draw_effect(_pool, 0.70), "phoenix_feather")
	assert_eq(QualityRoll.draw_effect(_pool, 0.999), "melting_point")


func test_a_higher_weight_makes_an_effect_more_likely() -> void:
	var weighted_pool := _pool.duplicate(true) as ArtworkEffectPool
	weighted_pool.entries[0].weight = 5

	# Gesamtgewicht 10: Zwillingsfeuer deckt die erste Hälfte ab.
	assert_eq(QualityRoll.draw_effect(weighted_pool, 0.49), "twin_fire")
	assert_eq(QualityRoll.draw_effect(weighted_pool, 0.51), "ember_core")


func test_the_effects_are_drawn_evenly() -> void:
	var rng := _rng(99)
	var counts: Dictionary[String, int] = {}
	var draws := 60000
	for draw_index in draws:
		var effect_id := QualityRoll.draw_effect(_pool, rng.randf())
		counts[effect_id] = counts.get(effect_id, 0) + 1

	assert_eq(counts.size(), 6)
	for effect_id in counts:
		assert_almost_eq(float(counts[effect_id]) / draws, 1.0 / 6.0, 0.01, effect_id)
