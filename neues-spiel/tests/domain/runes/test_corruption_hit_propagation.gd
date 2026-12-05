extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 7): Der Weg eines Zusatzbonus vom Effekt bis
# zum Treffer. `CorruptionBonusEffect` → `AbilityStats.compute` → `EffectiveAbilityStats` →
# Feuerball-Salve, Flug, Explosion und Splitter bzw. Kettenblitz und Pulsschlag → `AbilityHit`.
# Jeder Treffer des Zaubers trägt dieselbe Form; ohne Bonus trägt er keine.

const CHAIN_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const CORRUPTION_PATH: String = "res://src/config/runes/corruption/rune_corruption_config.tres"

var _corruption: RuneCorruptionConfig


func before_all() -> void:
	_corruption = load(CORRUPTION_PATH) as RuneCorruptionConfig


func _first_strike() -> Array[AbilityUpgradeEffect]:
	return (
		[CorruptionBonusEffect.create(_corruption.get_bonus(&"first_strike"), Element.Kind.NONE)]
		as Array[AbilityUpgradeEffect]
	)


func _fireball_stats(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var fireball := AbilityStatsFixture.build_fireball()
	fireball.traits = AbilityTraits.new()
	fireball.traits.tags = AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE
	return AbilityStats.compute(
		fireball,
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		null,
		effects
	)


func _instant_stats(ability: AbilityDef) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		ability, AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0), _first_strike()
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(30.0 + index * gap, 0.0)))
	return enemies


func test_without_a_bonus_the_stats_carry_no_shape() -> void:
	assert_null(_fireball_stats([] as Array[AbilityUpgradeEffect]).corruption_shape)


func test_every_hit_of_the_volley_carries_the_shape() -> void:
	var effects := _first_strike()
	var explosion := ExplosionOnImpactEffect.new()
	explosion.radius_px = 100.0
	explosion.damage_multiplier = 0.5
	effects.append(explosion)
	var stats := _fireball_stats(effects)
	var flights := FireballVolley.launch(stats, 0.0, Vector2.ZERO, _rng())
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("1", Vector2(10.0, 0.0), 24.0),
		TargetCandidate.create("2", Vector2(40.0, 0.0), 24.0),
	]

	var strike := flights[0].strike_crowd(targets, 22.5)

	assert_not_null(stats.corruption_shape)
	assert_eq(strike.hits.size(), 2, "Haupttreffer und Explosion")
	for hit in strike.hits:
		assert_same(hit.corruption, stats.corruption_shape)
	assert_same(stats.with_damage_factor(0.5).corruption_shape, stats.corruption_shape)


func test_shards_inherit_the_shape() -> void:
	var shape := CorruptionShape.new()
	var parent := FireballFlight.launch(Vector2.ZERO, 0.0, 700.0, DamageRoll.create(10.0, false))
	parent.corruption = shape
	parent.talents = (
		AbilityEffectTally
		. from_effects([ShatterEffect.new()] as Array[AbilityUpgradeEffect])
		. fireball_talents
	)

	var shards := FireballShatter.split(parent, 10.0)

	assert_false(shards.is_empty())
	for shard in shards:
		assert_same(shard.corruption, shape)


func test_every_hit_of_the_chain_lightning_carries_the_shape() -> void:
	var config := load(CHAIN_PATH) as ChainLightningConfig
	var stats := _instant_stats(config)

	var hits := ChainLightningStartSpell.create(config, 0).strike(
		stats, Vector2.ZERO, "e0", _row(4, config.jump_radius_px * 0.5), _rng()
	)

	assert_gt(hits.size(), 1)
	for hit in hits:
		assert_same(hit.corruption, stats.corruption_shape)


func test_every_hit_of_the_pulse_carries_the_shape() -> void:
	var config := load(PULSE_PATH) as PulseConfig
	var stats := _instant_stats(config)

	var hits := PulseStartSpell.create(config, 0).strike(
		stats, Vector2.ZERO, "e0", _row(2, 10.0), _rng()
	)

	assert_eq(hits.size(), 2)
	for hit in hits:
		assert_not_null(hit.corruption)
		assert_same(hit.corruption, stats.corruption_shape)
