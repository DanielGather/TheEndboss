extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 10 und 17.16/17): Lebensraub und Ausrüstung in der Welt. Die Werte
# kommen gewichtet (Ausrüstung zählt im Dungeon nur zum Teil), Lebensraub heilt Schaden mal
# gewichtetem Lebensraub mal Koeffizient der Fähigkeit, höchstens 2 % des maximalen Lebens pro
# Sekunde; Funken und die Explosion der Phönixasche heilen nie.

const LIFESTEAL: float = 0.2

var _world: DungeonWorld


func before_each() -> void:
	super.before_each()
	without_waves()
	_world = build_world()
	_world.run_frame(FRAME_S)
	_world.get_player_vitals().hp = _world.get_player_vitals().max_hp * 0.1
	_world._ability_character_stats.lifesteal = LIFESTEAL


func _enemy() -> DungeonEnemy:
	var enemy := spawn_enemy(_world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0
	return enemy


func _heal_of(hit: AbilityHit) -> float:
	var hp_before := _world.get_player_vitals().hp
	_world._apply_hits([hit] as Array[AbilityHit])
	return _world.get_player_vitals().hp - hp_before


func test_a_fireball_hit_heals_damage_times_lifesteal() -> void:
	var hit := AbilityHit.create(str(_enemy().id), 10.0)

	assert_almost_eq(_heal_of(hit), 10.0 * LIFESTEAL, 0.0001)


func test_the_coefficient_of_the_ability_scales_the_heal() -> void:
	var hit := AbilityHit.create(str(_enemy().id), 10.0)
	hit.lifesteal_coefficient = 0.1

	assert_almost_eq(_heal_of(hit), 10.0 * LIFESTEAL * 0.1, 0.0001)


func test_a_coefficient_of_zero_heals_nothing() -> void:
	var hit := AbilityHit.create(str(_enemy().id), 10.0)
	hit.lifesteal_coefficient = 0.0

	assert_eq(_heal_of(hit), 0.0)


func test_the_heal_per_second_is_capped_by_the_budget() -> void:
	var budget_limit := _world.get_player_vitals().max_hp * 0.02
	var enemy := _enemy()

	var healed := 0.0
	for hit_index in 20:
		healed += _heal_of(AbilityHit.create(str(enemy.id), 100000.0))

	assert_almost_eq(healed, budget_limit, budget_limit * 0.05, "ohne Zeit nur der Vorrat")


func test_with_the_rule_switched_off_there_is_no_lifesteal() -> void:
	_world._content.lifesteal_rules = _world._content.lifesteal_rules.duplicate() as LifestealRules
	_world._content.lifesteal_rules.enabled = false

	assert_eq(_heal_of(AbilityHit.create(str(_enemy().id), 10.0)), 0.0)


func test_the_real_abilities_carry_the_coefficients_of_the_prd() -> void:
	var abilities := game_content.dungeon.abilities
	var storm := abilities.firestorm

	assert_eq(abilities.fireball.traits.lifesteal_coefficient, 1.0)
	assert_eq(abilities.flame_cloak.traits.lifesteal_coefficient, 0.1)
	assert_eq(abilities.firewave.traits.lifesteal_coefficient, 0.3)
	assert_eq(storm.traits.lifesteal_coefficient, 0.1)
	assert_eq(storm.pulse_lifesteal_coefficient, 0.3)


func test_sparks_and_the_phoenix_explosion_do_not_heal() -> void:
	var params := SparkSoulsParams.new()
	var field := SparkField.new()
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(100.0, 0.0), 20.0)]
	field.spawn(
		Vector2.ZERO,
		1,
		0,
		params,
		enemies,
		FireballCombatStats.create(10.0, 0.0, 2.0, 0.0),
		seeded(1)
	)
	var spark_hits: Array[AbilityHit] = []
	for step in 40:
		spark_hits.append_array(field.advance(16.0, enemies, params))
	var effect := PhoenixAshEffect.new()
	var bonuses := AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect])
	var vitals := PlayerVitals.create(100.0)
	vitals.hp = 0.0
	var revive := PhoenixRevive.try_revive(bonuses, RunUpgradeState.new(), vitals, 10.0)

	assert_gt(spark_hits.size(), 0)
	assert_eq(spark_hits[0].lifesteal_coefficient, 0.0)
	assert_eq(revive.create_hits(Vector2.ZERO, enemies)[0].lifesteal_coefficient, 0.0)


func test_the_world_uses_the_weighted_values_of_the_dungeon() -> void:
	var weighted := DungeonStatCalc.compute_dungeon_stats(GameState.get_final_stats(), game_content)

	assert_eq(_world.get_player_vitals().max_hp, weighted.max_hp.total)
