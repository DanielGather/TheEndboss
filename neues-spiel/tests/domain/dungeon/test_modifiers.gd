extends GutTest

# Neu (PRD_Dungeon_Skalierung 8.4 und Akzeptanzkriterium 18): Dungeon-Modifikatoren wirken auf das
# jeweilige Ziel (Gegner, Director, Figur), werden pro Dungeon und pro Stufe zugeordnet, geprüft und
# nur im Lauf angewendet (die Endwerte des Spielstands bleiben unberührt).

const TOLERANCE: float = 0.001

var _content: DungeonContent


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func _active(ids: Array[String]) -> ActiveModifiers:
	return ActiveModifiers.create(_content.find_modifiers(PackedStringArray(ids)))


func _scaled(enemy_id: String, modifiers: ActiveModifiers) -> EnemyDef:
	var run_scaling := RunEnemyScaling.create(
		_content.create_resolver(),
		DungeonConfigFixture.build_dungeon(),
		_content.enemies,
		1,
		modifiers
	)
	return run_scaling.scale(enemy_id, 0.0)


func test_the_three_example_modifiers_exist_and_are_valid() -> void:
	for modifier_id: String in ["long_lasers", "swarm", "fragile"]:
		var modifier := _content.get_modifier(modifier_id)

		assert_not_null(modifier, modifier_id)
		assert_eq(modifier.validate(), [] as Array[String], modifier_id)
		assert_false(modifier.description.is_empty())
	assert_eq(_content.validate(), [] as Array[String])


func test_long_lasers_lengthen_the_mage_laser_only() -> void:
	var base_mage := _content.get_enemy("cultist_mage") as MageEnemyDef
	var modified := _scaled("cultist_mage", _active(["long_lasers"])) as MageEnemyDef

	assert_almost_eq(modified.laser_duration_sec, base_mage.laser_duration_sec * 1.3, TOLERANCE)
	assert_almost_eq(modified.laser_length_px, base_mage.laser_length_px * 1.2, TOLERANCE)
	assert_eq(modified.laser_width_px, base_mage.laser_width_px)
	assert_eq(modified.laser_damage, base_mage.laser_damage)
	assert_eq(modified.hp, base_mage.hp)


func test_swarm_weakens_the_melee_only() -> void:
	var skeleton := _content.get_enemy("skeleton_melee")
	var archer := _content.get_enemy("goblin_ranged")
	var modifiers := _active(["swarm"])

	assert_almost_eq(_scaled("skeleton_melee", modifiers).hp, skeleton.hp * 0.7, TOLERANCE)
	assert_eq(_scaled("goblin_ranged", modifiers).hp, archer.hp, "Schützen bleiben")


func test_swarm_raises_the_credits_per_second_by_forty_percent() -> void:
	var modifiers := _active(["swarm"])

	assert_almost_eq(
		modifiers.get_director_multiplier(ModifierEffect.DirectorKey.CREDITS_PER_SEC),
		1.4,
		TOLERANCE
	)
	assert_eq(modifiers.get_director_multiplier(ModifierEffect.DirectorKey.ELITE_CHANCE), 1.0)


func test_the_director_buys_more_with_the_swarm_modifier() -> void:
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 100
	director.max_banked_credits = 1000.0
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var normal := DirectorRun.create(
		director, DirectorFixture.build_no_elites(), entries, PackedFloat64Array([1.0]), 1
	)
	var swarm := DirectorRun.create(
		director,
		DirectorFixture.build_no_elites(),
		entries,
		PackedFloat64Array([1.0]),
		1,
		_active(["swarm"])
	)
	var rng := DirectorFixture.seeded(1)

	var normal_count := normal.advance(10.0, 10000.0, {}, 0, 100000, rng).get_total_count()
	var swarm_count := swarm.advance(10.0, 10000.0, {}, 0, 100000, rng).get_total_count()

	assert_eq(normal_count, 10, "10 s mal 1 Credit")
	assert_between(swarm_count, 13, 14, "10 s mal 1,4 Credits (Rundung der letzten Credit)")
	assert_gt(swarm_count, normal_count)


func test_fragile_lowers_the_player_max_hp_in_a_copy_only() -> void:
	var game_content := SaveFixture.load_content()
	var stats := CharacterStats.compute_final_stats([], {}, game_content)
	var base_hp := stats.max_hp.total
	var other := stats.attack_damage.total

	_active(["fragile"]).apply_to_player(stats)

	assert_almost_eq(stats.max_hp.total, base_hp * 0.8, TOLERANCE)
	assert_eq(stats.attack_damage.total, other, "andere Werte bleiben")
	var fresh := CharacterStats.compute_final_stats([], {}, game_content)
	assert_eq(fresh.max_hp.total, base_hp, "ein neu berechneter Satz ist unberührt")


func test_modifiers_multiply_when_several_apply() -> void:
	var first := EnemyModifierEffect.new()
	first.stat = EnemyModifierEffect.Stat.HP
	first.multiply = 2.0
	var second := EnemyModifierEffect.new()
	second.stat = EnemyModifierEffect.Stat.HP
	second.multiply = 3.0
	var modifier_a := DungeonModifierDef.new()
	modifier_a.effects = [first] as Array[ModifierEffect]
	var modifier_b := DungeonModifierDef.new()
	modifier_b.effects = [second] as Array[ModifierEffect]
	var multipliers := EnemyStatMultipliers.new()

	ActiveModifiers.create([modifier_a, modifier_b] as Array[DungeonModifierDef]).apply_to_enemy(
		EnemyFixture.build_melee(), multipliers
	)

	assert_eq(multipliers.hp, 6.0)


func test_an_enemy_effect_can_target_ids_and_archetypes() -> void:
	var effect := EnemyModifierEffect.new()
	effect.stat = EnemyModifierEffect.Stat.MOVE_SPEED
	effect.multiply = 2.0
	effect.enemy_ids = PackedStringArray(["goblin_ranged"])
	var by_id := EnemyStatMultipliers.new()
	effect.modify_enemy(EnemyFixture.build_ranged("goblin_ranged"), by_id)
	var wrong_id := EnemyStatMultipliers.new()
	effect.modify_enemy(EnemyFixture.build_ranged("other"), wrong_id)
	assert_eq(by_id.move_speed, 2.0)
	assert_eq(wrong_id.move_speed, 1.0)

	effect.enemy_ids = PackedStringArray()
	effect.archetypes = EnemyDef.Archetype.MAGE
	var wrong_kind := EnemyStatMultipliers.new()
	effect.modify_enemy(EnemyFixture.build_melee(), wrong_kind)
	assert_eq(wrong_kind.move_speed, 1.0)


func test_every_enemy_stat_has_its_own_multiplier() -> void:
	for stat: EnemyModifierEffect.Stat in EnemyModifierEffect.Stat.values():
		var effect := EnemyModifierEffect.new()
		effect.stat = stat
		effect.multiply = 2.0
		var multipliers := EnemyStatMultipliers.new()

		effect.modify_enemy(EnemyFixture.build_melee(), multipliers)

		var all_values := [
			multipliers.hp,
			multipliers.damage,
			multipliers.move_speed,
			multipliers.attack_speed,
			multipliers.projectile_speed,
			multipliers.xp_reward,
			multipliers.laser_duration,
			multipliers.laser_length,
			multipliers.laser_width,
			multipliers.preferred_range,
		]
		assert_eq(all_values.count(2.0), 1, "Stat %d" % stat)


func test_preferred_range_scales_archers_and_mages() -> void:
	var effect := EnemyModifierEffect.new()
	effect.stat = EnemyModifierEffect.Stat.PREFERRED_RANGE
	effect.multiply = 0.5
	var multipliers := EnemyStatMultipliers.new()
	effect.modify_enemy(EnemyFixture.build_ranged(), multipliers)
	var limits := ScalingFixture.build_limits()

	var archer := EnemyFixture.build_ranged().scaled(multipliers, limits) as RangedEnemyDef
	var mage := EnemyFixture.build_mage().scaled(multipliers, limits) as MageEnemyDef

	assert_eq(archer.preferred_range_px, EnemyFixture.build_ranged().preferred_range_px * 0.5)
	assert_eq(mage.preferred_range_px, EnemyFixture.build_mage().preferred_range_px * 0.5)


func test_the_elite_chance_modifier_raises_the_chance_before_the_cap() -> void:
	var elite := ScalingFixture.build_elite()
	elite.base_chance = 0.1
	elite.max_chance = 0.35

	assert_almost_eq(EliteRoll.get_chance(elite, 1, 0.0, 2.0), 0.2, TOLERANCE)
	assert_eq(EliteRoll.get_chance(elite, 1, 0.0, 100.0), 0.35)


func test_modifiers_come_from_the_dungeon_and_from_the_tier() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.modifiers = PackedStringArray(["swarm"])
	var tier_override := ScalingFixture.build_tier_override(5)
	tier_override.add_modifiers = PackedStringArray(["fragile"])
	dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_eq(dungeon.get_modifier_ids(1), PackedStringArray(["swarm"]))
	assert_eq(dungeon.get_modifier_ids(5), PackedStringArray(["swarm", "fragile"]))
	assert_eq(dungeon.modifiers, PackedStringArray(["swarm"]), "die Liste des Dungeons bleibt")


func test_the_content_reports_unknown_and_duplicate_modifiers() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].modifiers = PackedStringArray(["ghost"])
	var tier_override := ScalingFixture.build_tier_override(2)
	tier_override.add_modifiers = PackedStringArray(["phantom"])
	content.dungeons[0].tier_overrides = [tier_override] as Array[TierOverrideDef]
	var swarm := _content.get_modifier("swarm")
	content.modifiers = [swarm, swarm] as Array[DungeonModifierDef]
	var problems := " ".join(content.validate())

	assert_string_contains(problems, 'Modifikator "ghost" ist unbekannt')
	assert_string_contains(problems, 'Modifikator "phantom" ist unbekannt')
	assert_string_contains(problems, 'doppelte Modifikator-ID "swarm"')


func test_a_modifier_checks_its_values() -> void:
	var modifier := DungeonModifierDef.new()
	var problems := " ".join(modifier.validate())
	assert_string_contains(problems, "id fehlt")
	assert_string_contains(problems, "label fehlt")
	assert_string_contains(problems, "effects ist leer")

	var effect := EnemyModifierEffect.new()
	effect.multiply = 0.0
	effect.archetypes = 99
	assert_string_contains(" ".join(effect.validate()), "multiply")
	assert_string_contains(" ".join(effect.validate()), "archetypes")
	var player_effect := PlayerModifierEffect.new()
	player_effect.multiply = -1.0
	assert_false(player_effect.validate().is_empty())
	var director_effect := DirectorModifierEffect.new()
	director_effect.multiply = 0.0
	assert_false(director_effect.validate().is_empty())
