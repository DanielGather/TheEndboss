extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 10, Etappe 3): die reine Wurf-Funktion.
# Erwartet aus den Tabellen des PRDs, nicht aus dem Code. Seit dem Wegfall der Stations-Level
# (Daniel, 06.12.2026) wachsen die Chancen nicht mehr mit dem Level-Abstand, es gelten fest die
# Startwerte: Gut 25 %, Erlesen 10 %, Meisterwerk 3 %, Kunstwerk 0,1 %. Mitleid: spätestens die
# 30. Herstellung ist mindestens
# Meisterwerk.

const TIER := ItemQuality.Tier
const CLOSE_ENOUGH: float = 0.000001
const ROLLS_PER_DISTANCE: int = 100000
## Erlaubte Abweichung der gewürfelten Verteilung von der Config (PRD Tests: 0,3 Prozentpunkte).
const DISTRIBUTION_TOLERANCE: float = 0.003

var _config: QualityConfig
var _pool: ArtworkEffectPool


func before_all() -> void:
	_config = load("res://src/config/crafting/quality_config.tres") as QualityConfig
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _config_without_pity() -> QualityConfig:
	var config := _config.duplicate(true) as QualityConfig
	config.pity_enabled = false
	return config


# Feste Chancen


func test_the_chances_are_the_fixed_values_of_the_config() -> void:
	var chances := QualityRoll.get_chances(_config)

	assert_almost_eq(chances[TIER.GOOD], 0.25, CLOSE_ENOUGH)
	assert_almost_eq(chances[TIER.FINE], 0.10, CLOSE_ENOUGH)
	assert_almost_eq(chances[TIER.MASTERWORK], 0.03, CLOSE_ENOUGH)
	assert_almost_eq(chances[TIER.ARTWORK], 0.001, CLOSE_ENOUGH)


func test_the_chances_contain_every_tier_except_normal() -> void:
	var chances := QualityRoll.get_chances(_config)

	assert_eq(chances.size(), 4)
	assert_false(chances.has(TIER.NORMAL))


# Von oben nach unten prüfen


func test_one_random_value_picks_the_tier_from_the_top_down() -> void:
	# Kunstwerk bis 0,001, Meisterwerk bis 0,031, Erlesen bis 0,131, Gut bis 0,381.
	var chances := QualityRoll.get_chances(_config)

	assert_eq(QualityRoll.pick_tier(chances, 0.0005), TIER.ARTWORK)
	assert_eq(QualityRoll.pick_tier(chances, 0.02), TIER.MASTERWORK)
	assert_eq(QualityRoll.pick_tier(chances, 0.10), TIER.FINE)
	assert_eq(QualityRoll.pick_tier(chances, 0.30), TIER.GOOD)
	assert_eq(QualityRoll.pick_tier(chances, 0.50), TIER.NORMAL)
	assert_eq(QualityRoll.pick_tier(chances, 0.999), TIER.NORMAL)


func test_the_boundaries_between_the_tiers_belong_to_the_lower_tier() -> void:
	var chances := QualityRoll.get_chances(_config)

	assert_eq(QualityRoll.pick_tier(chances, 0.001), TIER.MASTERWORK, "ab 0,1 % kein Kunstwerk")
	assert_eq(QualityRoll.pick_tier(chances, 0.031), TIER.FINE)
	assert_eq(QualityRoll.pick_tier(chances, 0.131), TIER.GOOD)
	assert_eq(QualityRoll.pick_tier(chances, 0.381), TIER.NORMAL)


# Verteilung (100.000 Würfe, fester Seed)


func test_the_distribution_matches_the_config() -> void:
	var config := _config_without_pity()
	var expected: Dictionary[ItemQuality.Tier, float] = {
		TIER.GOOD: 0.25, TIER.FINE: 0.10, TIER.MASTERWORK: 0.03, TIER.ARTWORK: 0.001
	}
	var counts: Dictionary[ItemQuality.Tier, int] = {}
	var rng := _rng(4711)
	for roll_index in ROLLS_PER_DISTANCE:
		var result := QualityRoll.roll(config, _pool, 0, rng)
		counts[result.tier] = counts.get(result.tier, 0) + 1

	for tier: ItemQuality.Tier in expected:
		var measured := float(counts.get(tier, 0)) / ROLLS_PER_DISTANCE
		assert_almost_eq(
			measured, expected[tier], DISTRIBUTION_TOLERANCE, ItemQuality.get_key_name(tier)
		)
