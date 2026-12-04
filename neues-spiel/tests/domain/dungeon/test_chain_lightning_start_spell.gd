extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.1, Etappe 3): der Kettenblitz als Start-Zauber im Dungeon. Er
# zielt mit dem Takt der Basisklasse, trifft sofort und springt; seine Treffer gehören ihm, tragen
# sein Element und je ihren Krit. Werte aus der echten Config nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _stats(crit_chance: float = 0.0) -> EffectiveAbilityStats:
	var stats := AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, crit_chance, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect]
	)
	return stats


func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * gap, 0.0)))
	return enemies


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func test_it_is_the_chain_lightning() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	var abilities := DungeonAbilitiesConfig.new()
	abilities.chain_lightning = _config

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.CHAIN_LIGHTNING)
	assert_eq(spell.get_source_id(), AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_same(spell.get_ability_def(abilities), _config)
	assert_true(DungeonAbility.can_be_start_spell(DungeonAbility.Id.CHAIN_LIGHTNING))


func test_it_targets_the_nearest_enemy_in_its_range() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("far", Vector2(_config.base_range_px + 10.0, 0.0)),
		TargetCandidate.create("near", Vector2(_config.base_range_px - 10.0, 0.0)),
	]

	var target := spell.plan_cast(
		16.0, Vector2.ZERO, enemies, _stats(), DungeonConfig.NoTargetCooldown.CONTINUE
	)

	assert_eq(target.id, "near")
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), _config.base_cooldown_ms, 0.001)


func test_a_strike_jumps_with_the_damage_of_the_config() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	var stats := _stats()
	var enemies := _row(6, _config.jump_radius_px * 0.5)

	var hits := spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())

	assert_eq(hits.size(), 1 + _config.jump_count)
	var expected_first := 10.0 * _config.base_damage_factor
	assert_almost_eq(stats.damage_per_hit, expected_first, 0.0001)
	for index in hits.size():
		assert_eq(hits[index].target_id, "e%d" % index)
		assert_almost_eq(
			hits[index].amount,
			expected_first * pow(_config.jump_damage_percent / 100.0, index),
			0.0001
		)
		assert_eq(hits[index].source_ability_id, AbilityHit.SOURCE_CHAIN_LIGHTNING)
		assert_eq(hits[index].element, Element.Kind.LIGHTNING)
	assert_eq(spell.get_last_path().size(), hits.size())


func test_every_hit_carries_its_crit_flag() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	var hits := spell.strike(_stats(1.0), Vector2.ZERO, "e0", _row(4, 50.0), _rng())

	assert_eq(hits.size(), 4)
	for hit in hits:
		assert_true(hit.is_crit)


func test_a_dead_first_target_is_replaced_by_the_nearest_in_range() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)

	var hits := spell.strike(_stats(), Vector2.ZERO, "gone", _row(1, 0.0), _rng())

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "e0")
	assert_true(spell.strike(_stats(), Vector2.ZERO, "gone", [], _rng()).is_empty())


func test_after_a_blink_all_hits_of_the_next_casts_are_critical() -> void:
	var spell := ChainLightningStartSpell.create(_config, 1)
	spell.on_blink()

	var blinked := spell.strike(_stats(), Vector2.ZERO, "e0", _row(3, 50.0), _rng())
	var normal := spell.strike(_stats(), Vector2.ZERO, "e0", _row(3, 50.0), _rng())

	for hit in blinked:
		assert_true(hit.is_crit)
	for hit in normal:
		assert_false(hit.is_crit)


func test_soul_harvest_counts_the_kills_and_raises_the_damage() -> void:
	var harvest := StaffTraitSoulHarvest.new()
	var effects: Array[AbilityUpgradeEffect] = [SoulHarvestEffect.create(harvest)]
	var stats := AbilityStats.compute(
		_config, AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0), effects
	)
	var spell := ChainLightningStartSpell.create(_config, 0)
	spell.strike(stats, Vector2.ZERO, "e0", _row(2, 50.0), _rng())
	spell.track_kills(16.0, _row(2, 50.0))

	spell.track_kills(16.0, _row(1, 50.0))

	assert_eq(spell.get_soul_harvest_count(), 1)
	var hits := spell.strike(stats, Vector2.ZERO, "e0", _row(1, 0.0), _rng())
	var factor := 1.0 + harvest.damage_percent_per_stack / 100.0
	assert_almost_eq(hits[0].amount, stats.damage_per_hit * factor, 0.0001)
