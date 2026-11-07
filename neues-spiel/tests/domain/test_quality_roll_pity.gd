extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 10, Etappe 3): Mitleid, Effekt-Ziehung,
# erzwungenes Ergebnis und welche Rezepte einen Wurf bekommen (die Chancen: test_quality_roll.gd).
# Erwartet aus den Tabellen des PRDs, nicht aus dem Code: Chance = lerp(Start, Max, Abstand / 10),
# Abstand = Berufslevel - Rezept-Level, begrenzt auf 0 bis 10. Start/Max: Gut 25/30 %, Erlesen
# 10/15 %, Meisterwerk 3/5 %, Kunstwerk 0,1 %. Beispiel des PRDs: Kupferring (Rezept-Level 1) bei
# Juwelier-Level 6 hat 4 % Meisterwerk. Mitleid: spätestens die 30. Herstellung ist mindestens
# Meisterwerk.

const TIER := ItemQuality.Tier
const CLOSE_ENOUGH: float = 0.000001
const ROLLS_PER_DISTANCE: int = 100000
## Erlaubte Abweichung der gewürfelten Verteilung von der Config (PRD Tests: 0,3 Prozentpunkte).
const DISTRIBUTION_TOLERANCE: float = 0.003

var _config: QualityConfig
var _pool: ArtworkEffectPool
var _content: GameContent


func before_all() -> void:
	_config = load("res://src/config/crafting/quality_config.tres") as QualityConfig
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool
	_content = load("res://src/config/game_content.tres") as GameContent


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _config_without_pity() -> QualityConfig:
	var config := _config.duplicate(true) as QualityConfig
	config.pity_enabled = false
	return config


# Mitleids-Zähler


func test_the_counter_counts_up_without_a_masterwork() -> void:
	for plain_tier: ItemQuality.Tier in [TIER.NORMAL, TIER.GOOD, TIER.FINE]:
		assert_eq(QualityRoll.next_pity_counter(_config, plain_tier, 4), 5)


func test_a_masterwork_or_an_artwork_resets_the_counter() -> void:
	assert_eq(QualityRoll.next_pity_counter(_config, TIER.MASTERWORK, 17), 0)
	assert_eq(QualityRoll.next_pity_counter(_config, TIER.ARTWORK, 17), 0)


func test_the_30th_craft_without_a_masterwork_is_at_least_a_masterwork() -> void:
	# Zähler 29 heißt: 29 Herstellungen ohne Meisterwerk, die 30. ist garantiert.
	for seed_value in 300:
		var result := QualityRoll.roll(_config, _pool, 1, 1, 29, _rng(seed_value))

		assert_gte(result.tier, TIER.MASTERWORK, "Seed %d" % seed_value)
		assert_eq(result.new_pity_counter, 0)


func test_the_29th_craft_is_not_guaranteed() -> void:
	var found_plain_result := false
	for seed_value in 300:
		var result := QualityRoll.roll(_config, _pool, 1, 1, 28, _rng(seed_value))
		found_plain_result = found_plain_result or result.tier < TIER.MASTERWORK

	assert_true(found_plain_result, "bei Zähler 28 gibt es noch normale Ergebnisse")


func test_a_rolled_artwork_stays_an_artwork_when_the_pity_hits() -> void:
	var artwork_config := _config.duplicate(true) as QualityConfig
	artwork_config.get_tier_def(TIER.ARTWORK).chance_start = 1.0
	artwork_config.get_tier_def(TIER.ARTWORK).chance_max = 1.0
	artwork_config.get_tier_def(TIER.GOOD).chance_start = 0.0
	artwork_config.get_tier_def(TIER.GOOD).chance_max = 0.0
	artwork_config.get_tier_def(TIER.FINE).chance_start = 0.0
	artwork_config.get_tier_def(TIER.FINE).chance_max = 0.0
	artwork_config.get_tier_def(TIER.MASTERWORK).chance_start = 0.0
	artwork_config.get_tier_def(TIER.MASTERWORK).chance_max = 0.0

	var result := QualityRoll.roll(artwork_config, _pool, 1, 1, 29, _rng(1))

	assert_eq(result.tier, TIER.ARTWORK)
	assert_ne(result.effect_id, "")
	assert_eq(result.new_pity_counter, 0)


func test_with_pity_the_masterwork_comes_within_30_crafts_for_every_seed() -> void:
	for seed_value in 200:
		var rng := _rng(seed_value)
		var counter := 0
		var crafts_until_masterwork := 0
		while true:
			var result := QualityRoll.roll(_config, _pool, 1, 1, counter, rng)
			crafts_until_masterwork += 1
			counter = result.new_pity_counter
			if result.tier >= TIER.MASTERWORK:
				break
		assert_lte(crafts_until_masterwork, 30, "Seed %d" % seed_value)


func test_with_the_pity_switched_off_there_is_no_guarantee_and_the_counter_stays() -> void:
	var config := _config_without_pity()
	var any_plain_result := false
	for seed_value in 300:
		var result := QualityRoll.roll(config, _pool, 1, 1, 29, _rng(seed_value))
		any_plain_result = any_plain_result or result.tier < TIER.MASTERWORK
		assert_eq(result.new_pity_counter, 29)

	assert_true(any_plain_result)


# Effekt-Ziehung


func test_only_an_artwork_gets_an_effect() -> void:
	for seed_value in 200:
		var result := QualityRoll.roll(_config, _pool, 1, 1, 0, _rng(seed_value))

		assert_eq(result.effect_id != "", result.tier == TIER.ARTWORK)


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


# Erzwungenes Ergebnis (Dev)


func test_a_forced_result_updates_the_counter_like_a_rolled_one() -> void:
	var forced_good := QualityRoll.build_forced(_config, TIER.GOOD, "", 7)
	var forced_masterwork := QualityRoll.build_forced(_config, TIER.MASTERWORK, "", 7)

	assert_eq(forced_good.tier, TIER.GOOD)
	assert_eq(forced_good.new_pity_counter, 8)
	assert_eq(forced_masterwork.new_pity_counter, 0)


func test_a_forced_artwork_keeps_the_chosen_effect() -> void:
	var forced := QualityRoll.build_forced(_config, TIER.ARTWORK, "ember_core", 3)

	assert_eq(forced.effect_id, "ember_core")


# Wo gewürfelt wird


func test_jewelry_of_the_jeweler_gets_a_roll() -> void:
	var content := _content

	assert_true(
		QualityRoll.is_quality_recipe(
			content.get_jewelcrafting_recipe("craft_copper_ring"), content
		)
	)
	assert_true(
		QualityRoll.is_quality_recipe(
			content.get_jewelcrafting_recipe("craft_copper_necklace"), content
		)
	)


func test_frames_never_get_a_roll() -> void:
	var content := _content

	assert_false(
		QualityRoll.is_quality_recipe(
			content.get_jewelcrafting_recipe("craft_copper_wedge_frame"), content
		)
	)
	assert_false(
		QualityRoll.is_quality_recipe(
			content.get_jewelcrafting_recipe("craft_copper_setting_frame"), content
		)
	)


func test_smithing_and_smelting_get_no_roll_while_only_the_jeweler_is_enabled() -> void:
	var content := _content

	assert_false(
		QualityRoll.is_quality_recipe(content.get_smithing_recipe("craft_iron_hat"), content)
	)
	assert_false(
		QualityRoll.is_quality_recipe(content.get_smelting_recipe("smelt_ingot_copper"), content)
	)


func test_enabling_the_smithing_skill_in_the_config_is_enough_to_roll_there() -> void:
	var content := _content.duplicate() as GameContent
	content.quality_config = _config.duplicate(true) as QualityConfig
	content.quality_config.quality_enabled_skills = [
		Skills.SkillType.JEWELCRAFTING, Skills.SkillType.SMITHING
	]

	assert_true(
		QualityRoll.is_quality_recipe(content.get_smithing_recipe("craft_iron_hat"), content)
	)
