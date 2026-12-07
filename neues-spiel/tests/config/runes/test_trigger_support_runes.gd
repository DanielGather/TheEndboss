extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe 11): Widerhall, Todesfunke und Überladung im
# Runen-Katalog. Erwartete Werte aus der Tabelle in 5.4 (Stufe 1 / 2 / 3), die wirkenden Stufen 4
# bis 6 im selben Schritt weiter. Sie passen zu jedem Zauber, haben keinen Preis, zählen nicht zur
# Spielerstärke (Faktor 1) und fallen aus Truhen; die Auslöser-Runen gibt es beim Händler.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const SHOP_PATH: String = "res://src/config/economy/shop_config.tres"
const RUNE_IDS: Array[StringName] = [&"reverb", &"death_spark", &"overcharge"]

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _shape(rune_id: StringName, level: int) -> SupportTriggerShape:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityEffectTally.from_effects(effects).support_triggers


func test_reverb_echoes_crits_at_most_twice_a_second() -> void:
	var percents: Array[float] = []
	for level in range(1, 7):
		var shape := _shape(&"reverb", level)
		percents.append(shape.reverb_percent)
		assert_eq(shape.reverb_per_second, 2)
	assert_eq(percents, [40.0, 50.0, 60.0, 70.0, 80.0, 90.0] as Array[float])


func test_death_spark_novas_at_most_four_a_second_in_a_radius_of_80() -> void:
	var percents: Array[float] = []
	for level in range(1, 7):
		var shape := _shape(&"death_spark", level)
		percents.append(shape.spark_percent)
		assert_eq(shape.spark_radius_px, 80.0)
		assert_eq(shape.spark_per_second, 4)
	assert_eq(percents, [50.0, 65.0, 80.0, 95.0, 110.0, 125.0] as Array[float])


func test_overcharge_makes_every_tenth_cast_stronger_and_twice_as_big() -> void:
	var percents: Array[float] = []
	for level in range(1, 7):
		var shape := _shape(&"overcharge", level)
		percents.append(shape.overcharge_damage_percent)
		assert_eq(shape.overcharge_every, 10)
		assert_eq(shape.overcharge_size_factor, 2.0)
	assert_eq(percents, [250.0, 300.0, 350.0, 400.0, 450.0, 500.0] as Array[float])


func test_they_fit_every_spell_cost_nothing_and_do_not_count_for_the_power() -> void:
	for rune_id in RUNE_IDS:
		var rune := _catalog.get_support_rune(rune_id)
		assert_not_null(rune, rune_id)
		assert_eq(rune.required_tags, 0, "passt zu jedem Zauber")
		assert_eq(rune.power_dps_factor_by_level, [1.0, 1.0, 1.0, 1.0, 1.0, 1.0] as Array[float])
		assert_eq(rune.damage_cost_percent_by_level, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float])
		assert_eq(
			rune.cooldown_cost_percent_by_level, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float]
		)
		assert_almost_eq(_catalog.drops.weights.get(rune_id, 0.0), 0.6, 0.0001, "aus Truhen")


func test_they_have_accent_colors_unlike_each_other() -> void:
	var colors: Array[Color] = []
	for rune_id in RUNE_IDS:
		var color := _catalog.get_support_rune(rune_id).accent_color
		assert_false(colors.has(color), rune_id)
		colors.append(color)


func test_every_trigger_rune_drops_and_the_merchant_sells_none() -> void:
	# Seit dem Shop-Umbau (07.12.) fallen Auslöser-Runen aus Truhen und von Bossen.
	var shop := load(SHOP_PATH) as ShopConfig
	var sold: Array[String] = []
	for offer in shop.offers:
		sold.append(offer.item_id)
	for rune in _catalog.trigger_runes:
		assert_false(sold.has(TriggerRuneItemDef.item_id_for(rune.id, 1)), String(rune.id))
		assert_almost_eq(_catalog.drops.weights.get(rune.id, 0.0), 0.3, 0.0001, String(rune.id))


func test_the_blink_trigger_waits_between_its_casts() -> void:
	assert_eq(_catalog.bound_spell.blink_repeat_interval_ms, 150.0)
	assert_eq(_catalog.bound_spell.validate(), [] as Array[String])
