extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 3): die Begleiter-Runen Rudel und Opferglut.
# Werte je Stufe aus der Tabelle (Stufe 1 / 2 / 3; die Stufen 4 bis 6 hat Claude Code fortgesetzt,
# NOTES), passen nur zu Zaubern mit dem Tag Begleiter, zählen nicht zur Spielerstärke. Sie fallen
# nicht aus Truhen (sonst fände ein Feuerball-Spieler seltener eine passende Rune,
# `test_rune_drop`), sondern liegen beim Händler.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const SHOP_PATH: String = "res://src/config/economy/shop_config.tres"

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _tally(effects: Array[AbilityUpgradeEffect]) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(effects)


func _effect(rune_id: StringName, level: int) -> AbilityUpgradeEffect:
	return _catalog.get_support_rune(rune_id).get_effect(level)


func test_both_runes_fit_only_a_companion_and_count_nothing_for_the_power() -> void:
	var shop_items: Array[String] = []
	for offer in (load(SHOP_PATH) as ShopConfig).offers:
		shop_items.append(offer.item_id)
	for rune_id: StringName in [&"pack", &"burnout"]:
		var rune := _catalog.get_support_rune(rune_id)
		assert_not_null(rune, rune_id)
		assert_eq(rune.required_tags, AbilityTag.Tag.COMPANION, rune_id)
		assert_true(rune.fits_tags(AbilityTag.Tag.FIRE | AbilityTag.Tag.COMPANION), rune_id)
		assert_false(rune.fits_tags(AbilityTag.Tag.FIRE | AbilityTag.Tag.PROJECTILE), rune_id)
		assert_eq(rune.validate(_catalog.config.max_effective_level), [] as Array[String])
		for level in range(1, 7):
			assert_eq(rune.get_cooldown_cost_percent(level), 0.0)
			assert_eq(rune.get_power_dps_factor(level), 1.0)
			assert_eq(rune.get_effect(level).get_needed_tags(), AbilityTag.Tag.COMPANION)
		# Seit dem Shop-Umbau (07.12.) aus Truhen, nicht mehr beim Händler.
		assert_almost_eq(_catalog.drops.weights.get(rune_id, 0.0), 0.3, 0.0001, "aus Truhen")
		assert_does_not_have(shop_items, "rune_%s_1" % rune_id, "nicht beim Händler")


func test_pack_adds_spirits_for_a_damage_price() -> void:
	var spirits: Array[int] = []
	var prices: Array[float] = []
	var rune := _catalog.get_support_rune(&"pack")
	for level in range(1, 7):
		spirits.append(_tally([_effect(&"pack", level)]).companion_shape.extra_spirits)
		prices.append(rune.get_damage_cost_percent(level))
	assert_eq(spirits, [1, 1, 2, 3, 4, 5] as Array[int])
	assert_eq(prices, [15.0, 10.0, 15.0, 20.0, 25.0, 30.0] as Array[float])


func test_two_packs_add_up() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_effect(&"pack", 1), _effect(&"pack", 3)]
	assert_eq(_tally(effects).companion_shape.extra_spirits, 3)


func test_burnout_shortens_the_life_and_explodes_stronger_by_level() -> void:
	var percents: Array[float] = []
	for level in range(1, 7):
		var shape := _tally([_effect(&"burnout", level)]).companion_shape
		percents.append(shape.burnout_percent)
		assert_true(shape.has_burnout())
		assert_eq(shape.burnout_lifetime_ms, 6000.0)
		assert_eq(shape.burnout_radius_px, 90.0)
		assert_eq(shape.get_lifetime_ms(12000.0), 6000.0)
	assert_eq(percents, [150.0, 200.0, 250.0, 300.0, 350.0, 400.0] as Array[float])
	assert_eq(_catalog.get_support_rune(&"burnout").get_damage_cost_percent(1), 0.0, "kein Preis")


func test_two_burnouts_do_not_count_twice() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_effect(&"burnout", 1), _effect(&"burnout", 3)]

	var shape := _tally(effects).companion_shape

	assert_eq(shape.burnout_percent, 250.0)
	assert_eq(shape.burnout_lifetime_ms, 6000.0)
	assert_false(_effect(&"burnout", 1).stacks_with_copies())


func test_without_runes_the_spirits_live_their_full_time() -> void:
	var shape := CompanionShape.new()
	assert_false(shape.has_burnout())
	assert_eq(shape.get_lifetime_ms(12000.0), 12000.0)
	assert_eq(shape.extra_spirits, 0)


func test_the_strength_texts_name_the_numbers() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(_effect(&"pack", 3).describe_strength(texts), "+2 Glutgeister")
	assert_eq(
		_effect(&"burnout", 2).describe_strength(texts),
		"Geister erlöschen nach 6 s und explodieren mit 200 % eines Treffers im Umkreis 90"
	)
