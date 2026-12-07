extends GutTest
## Ein Tier-Fenster einer Quelle (`GearTierWindowDef`): ein bis vier Tiers zwischen T1 und T6, auf
## Wunsch mit eigenen Gewichten je Tier (Daniel 08.12.: breite Fenster ab Stufe 1).


func _window(from_tier: int, best_tier: int, worst_tier: int) -> GearTierWindowDef:
	var window := GearTierWindowDef.new()
	window.from_tier = from_tier
	window.best_tier = best_tier
	window.worst_tier = worst_tier
	return window


func test_a_window_spans_one_to_four_tiers_between_one_and_six() -> void:
	assert_has(
		_window(1, 5, 4).validate(), "best_tier (5) darf nicht schlechter sein als worst_tier (4)."
	)
	assert_eq(_window(1, 1, 4).validate(), [] as Array[String], "T4–T1: vier Tiers")
	assert_has(_window(1, 1, 5).validate(), "Ein Fenster hat höchstens 4 Tiers (hat 5).")
	assert_has(_window(1, 0, 2).validate(), "best_tier muss zwischen 1 und 6 liegen (ist 0).")
	assert_has(_window(1, 5, 7).validate(), "worst_tier muss zwischen 1 und 6 liegen (ist 7).")
	assert_has(_window(0, 4, 4).validate(), "from_tier muss mindestens 1 sein (ist 0).")


func test_own_tier_weights_need_one_positive_weight_per_tier_of_the_window() -> void:
	var window := _window(1, 4, 6)
	window.tier_weights = [4.0, 2.0, 1.0]
	assert_eq(window.validate(), [] as Array[String], "drei Tiers, drei Gewichte")

	window.tier_weights = [4.0, 2.0]
	assert_has(
		window.validate(), "tier_weights braucht 3 Einträge, je Tier des Fensters einen (hat 2)."
	)
	window.tier_weights = [4.0, 0.0, 1.0]
	assert_has(window.validate(), "tier_weights[1] muss über 0 liegen (ist 0.0).")


## Die Gewichte vom schlechtesten zum besten Tier: eigene, sonst geometrisch mit dem Faktor.
func test_the_tier_weights_are_the_own_ones_or_geometric_with_the_factor() -> void:
	var window := _window(1, 4, 6)
	assert_eq(window.get_tier_weights(0.5), [1.0, 0.5, 0.25] as Array[float])
	assert_eq(_window(1, 4, 4).get_tier_weights(0.5), [1.0] as Array[float])

	window.tier_weights = [1.0, 2.0, 2.0]
	assert_eq(window.get_tier_weights(0.5), [1.0, 2.0, 2.0] as Array[float])
