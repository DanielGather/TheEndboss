extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 2): die Kanal-Runen Bündelung und Streulicht.
# Werte je Stufe aus der Tabelle (Stufe 1 / 2 / 3; die Stufen 4 bis 6 hat Claude Code fortgesetzt,
# NOTES), passen nur zu Zaubern mit dem Tag Kanal, kein Preis an Schaden und Abklingzeit, zählen
# nicht zur Spielerstärke, fallen halb so oft wie die Runen der Zauber (Gewicht 0,3; sonst fände ein
# Feuerball-Spieler seltener eine passende Rune, `test_rune_drop`).

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _tally(rune_id: StringName, level: int) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityEffectTally.from_effects(effects)


func test_both_runes_fit_only_a_channel_and_cost_nothing_but_their_own_price() -> void:
	for rune_id: StringName in [&"focus_beam", &"split_beam"]:
		var rune := _catalog.get_support_rune(rune_id)
		assert_not_null(rune, rune_id)
		assert_eq(rune.required_tags, AbilityTag.Tag.CHANNEL, rune_id)
		assert_true(rune.fits_tags(AbilityTag.Tag.FIRE | AbilityTag.Tag.CHANNEL), rune_id)
		assert_false(rune.fits_tags(AbilityTag.Tag.FIRE | AbilityTag.Tag.PROJECTILE), rune_id)
		assert_eq(rune.validate(_catalog.config.max_effective_level), [] as Array[String])
		for level in range(1, 7):
			assert_eq(rune.get_damage_cost_percent(level), 0.0)
			assert_eq(rune.get_cooldown_cost_percent(level), 0.0)
			assert_eq(rune.get_power_dps_factor(level), 1.0)
			assert_eq(rune.get_effect(level).get_needed_tags(), AbilityTag.Tag.CHANNEL)
		assert_almost_eq(_catalog.drops.weights.get(rune_id, 0.0), 0.3, 0.0001, rune_id)


func test_focus_heats_faster_and_shortens_the_range() -> void:
	var heat: Array[float] = []
	for level in range(1, 4):
		var shape := _tally(&"focus_beam", level).beam_shape
		heat.append(shape.heat_speed_percent)
		assert_almost_eq(shape.range_factor, 0.8, 0.0001)
	assert_eq(heat, [30.0, 45.0, 60.0] as Array[float])
	assert_almost_eq(_tally(&"focus_beam", 1).beam_shape.get_heat_rate(), 1.3, 0.0001)


func test_split_reaches_more_targets_with_part_of_the_damage() -> void:
	var counts: Array[int] = []
	var percents: Array[float] = []
	for level in range(1, 4):
		var shape := _tally(&"split_beam", level).beam_shape
		counts.append(shape.split_count)
		percents.append(shape.split_damage_percent)
	assert_eq(counts, [1, 2, 2] as Array[int])
	assert_eq(percents, [40.0, 40.0, 55.0] as Array[float])


func test_two_split_runes_do_not_count_twice_and_two_focus_runes_add_up() -> void:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(&"split_beam").get_effect(1),
		_catalog.get_support_rune(&"split_beam").get_effect(3),
		_catalog.get_support_rune(&"focus_beam").get_effect(1),
		_catalog.get_support_rune(&"focus_beam").get_effect(1),
	]

	var shape := AbilityEffectTally.from_effects(effects).beam_shape

	assert_eq(shape.split_count, 2)
	assert_eq(shape.split_damage_percent, 55.0)
	assert_eq(shape.heat_speed_percent, 60.0)
	assert_almost_eq(shape.range_factor, 0.64, 0.0001)


func test_unleashed_focus_keeps_its_range() -> void:
	var free := _catalog.get_support_rune(&"focus_beam").get_effect(1).without_price()
	var effects: Array[AbilityUpgradeEffect] = [free]

	assert_eq(AbilityEffectTally.from_effects(effects).beam_shape.range_factor, 1.0)


func test_the_strength_texts_name_the_numbers() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(
		_catalog.get_support_rune(&"focus_beam").get_effect(1).describe_strength(texts),
		"Heizt 30 % schneller auf, −20 % Reichweite"
	)
	assert_eq(
		_catalog.get_support_rune(&"split_beam").get_effect(2).describe_strength(texts),
		"Spaltet sich auf 2 weitere Ziele mit 40 % Schaden"
	)
