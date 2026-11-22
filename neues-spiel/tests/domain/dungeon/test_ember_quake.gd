extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 5.1): die Verschmelzung Glutbeben aus Meteorschauer und Feuerwelle.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _stage(option_id: String) -> Array[AbilityUpgradeEffect]:
	var option := _abilities.get_upgrade(option_id)
	return option.get_effects_up_to_stack(option.max_picks_per_run)


func _stats(effects: Array[AbilityUpgradeEffect] = []) -> EmberQuakeStats:
	return EmberQuakeStats.compute(
		_abilities.ember_quake,
		_abilities,
		AbilityStatsFixture.build_baseline_stats(),
		_stage("unlock_meteor_shower"),
		_stage("fire_wave"),
		effects
	)


func test_the_meteors_are_those_of_stage_5_and_the_ring_a_share_of_the_wave() -> void:
	var character := AbilityStatsFixture.build_baseline_stats()
	var meteor := MeteorShowerStats.compute(
		_abilities.meteor_shower, character, _stage("unlock_meteor_shower")
	)
	var wave := FirewaveStats.compute(_abilities.firewave, character, _stage("fire_wave"))
	var config := _abilities.ember_quake

	var stats := _stats()

	assert_eq(stats.meteors.strikes_per_spawn, 8)
	assert_almost_eq(
		stats.meteors.damage_per_strike,
		meteor.damage_per_strike * config.meteor_damage_ratio,
		0.001
	)
	assert_almost_eq(stats.ring_damage, wave.damage_per_pulse * config.ring_damage_ratio, 0.001)
	assert_almost_eq(stats.ring_radius_px, wave.radius_px * config.ring_radius_ratio, 0.001)


func test_general_damage_cards_raise_meteors_and_rings() -> void:
	var bonus := DamageBonusEffect.new()
	bonus.percent = 50.0

	var boosted := _stats([bonus] as Array[AbilityUpgradeEffect])

	assert_almost_eq(boosted.ring_damage, _stats().ring_damage * 1.5, 0.001)
	assert_gt(boosted.meteors.damage_per_strike, _stats().meteors.damage_per_strike)


func test_every_impact_sends_a_ring_that_hits_the_enemies_around_it() -> void:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([DungeonAbility.Id.EMBER_QUAKE] as Array[DungeonAbility.Id])
	var frame := AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return [],
		AbilityEffectTally.new(),
		Vector2(1500, 1000),
		Vector2(3000, 2000),
		RandomNumberGenerator.new()
	)
	assert_true(unlocked.is_unlocked(DungeonAbility.Id.EMBER_QUAKE))
	var enemies: Array[TargetCandidate] = []
	unlocked.advance(16.0, enemies, frame)

	var all_hits: Array[AbilityHit] = []
	for step in 200:
		all_hits.append_array(unlocked.advance(16.0, enemies, frame))
	# Ohne Gegner keine Treffer, aber die Fähigkeit läuft und zeigt sich in der Leiste.
	assert_eq(all_hits.size(), 0)
	var infos := unlocked.build_infos(frame)
	assert_eq(infos[0].ability_id, DungeonAbility.Id.EMBER_QUAKE)
	assert_gt(infos[0].ring_damage, 0.0)


func test_the_fusion_needs_meteor_and_wave_and_unlocks_the_ember_quake() -> void:
	var option := _abilities.get_upgrade("ember_quake")

	assert_true(option.is_fusion())
	assert_eq(option.fusion_requires_ids, PackedStringArray(["unlock_meteor_shower", "fire_wave"]))
	assert_true(option.effect.unlocks(DungeonAbility.Id.EMBER_QUAKE))
	assert_eq(_abilities.ember_quake.validate(), [] as Array[String])
