extends GutTest

# Neu (PRD_Dungeon_Skalierung 4, 6.2 und Akzeptanzkriterien 6 und 13): `RunEnemyScaling` löst die
# Gegner eines Laufs beim Start auf und gibt jedem beim Spawnen sein Abbild nach Laufzeit. Der
# migrierte Bestands-Dungeon (Krypta) spielt sich auf Stufe 1 wie vor dem Umbau.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.001

var _content: DungeonContent


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func _scaling_for(dungeon: DungeonDef, tier: int) -> RunEnemyScaling:
	return RunEnemyScaling.create(_content.create_resolver(), dungeon, _content.enemies, tier)


func test_the_real_dungeon_content_is_valid() -> void:
	assert_eq(_content.validate(), [] as Array[String])


func test_the_crypt_plays_on_tier_one_like_before_at_any_time() -> void:
	var run_scaling := _scaling_for(_content.get_dungeon("crypt"), 1)

	for elapsed_seconds: float in [0.0, 150.0, 300.0]:
		for enemy_def in _content.enemies:
			var scaled_def := run_scaling.scale(enemy_def.id, elapsed_seconds)

			var label := "%s nach %s s" % [enemy_def.id, elapsed_seconds]
			assert_eq(scaled_def.hp, enemy_def.hp, label)
			assert_eq(scaled_def.move_speed_px, enemy_def.move_speed_px, label)
			assert_eq(scaled_def.xp_reward, enemy_def.xp_reward, label)
	var melee := run_scaling.scale("skeleton_melee", 300.0) as MeleeEnemyDef
	var base_melee := _content.get_enemy("skeleton_melee") as MeleeEnemyDef
	assert_eq(melee.contact_damage, base_melee.contact_damage)
	assert_eq(melee.contact_damage_cooldown_ms, base_melee.contact_damage_cooldown_ms)
	var archer := run_scaling.scale("goblin_ranged", 300.0) as RangedEnemyDef
	var base_archer := _content.get_enemy("goblin_ranged") as RangedEnemyDef
	assert_eq(archer.arrow_damage, base_archer.arrow_damage)
	assert_eq(archer.arrow_speed_px, base_archer.arrow_speed_px)
	assert_eq(archer.attack_cooldown_ms, base_archer.attack_cooldown_ms)
	var mage := run_scaling.scale("cultist_mage", 300.0) as MageEnemyDef
	var base_mage := _content.get_enemy("cultist_mage") as MageEnemyDef
	assert_eq(mage.laser_damage, base_mage.laser_damage)
	assert_eq(mage.laser_cooldown_ms, base_mage.laser_cooldown_ms)
	assert_eq(mage.laser_telegraph_ms, base_mage.laser_telegraph_ms)


func test_a_higher_tier_of_the_crypt_makes_the_enemies_stronger_by_the_tier_curve() -> void:
	var run_scaling := _scaling_for(_content.get_dungeon("crypt"), 10)
	var base_def := _content.get_enemy("skeleton_melee")

	var scaled_def := run_scaling.scale("skeleton_melee", 0.0) as MeleeEnemyDef

	assert_almost_eq(scaled_def.hp, base_def.hp * pow(1.3, 9.0), TOLERANCE)
	assert_almost_eq(
		scaled_def.contact_damage,
		(base_def as MeleeEnemyDef).contact_damage * pow(1.13, 9.0),
		TOLERANCE
	)
	assert_eq(run_scaling.get_tier(), 10)


func test_time_scaling_works_at_spawn_and_a_living_enemy_keeps_its_values() -> void:
	# Ein Dungeon ohne die Überschreibung der Krypta: Die globale Zeit-Kurve (+25 % Leben je Minute).
	var run_scaling := _scaling_for(DungeonConfigFixture.build_dungeon(), 1)
	var base_hp := _content.get_enemy("skeleton_melee").hp

	var early := run_scaling.scale("skeleton_melee", 0.0)
	var late := run_scaling.scale("skeleton_melee", 300.0)

	assert_eq(early.hp, base_hp, "Minute 0: genau die Basis")
	assert_almost_eq(late.hp, base_hp * 2.25, TOLERANCE, "Minute 5: +125 %")
	assert_eq(early.hp, base_hp, "Der früher gespawnte Gegner bleibt, wie er war")


func test_the_resolved_values_are_computed_once_and_cached() -> void:
	var run_scaling := _scaling_for(_content.get_dungeon("crypt"), 1)

	assert_same(
		run_scaling.get_resolved("skeleton_melee"), run_scaling.get_resolved("skeleton_melee")
	)


func test_the_crypt_hp_override_comes_from_the_tier_level() -> void:
	var resolved := _scaling_for(_content.get_dungeon("crypt"), 1).get_resolved("skeleton_melee")

	assert_eq(resolved.get_origin("scaling.hp.per_minute"), ResolvedValues.Origin.TIER)
	assert_eq(resolved.get_origin("scaling.damage.per_minute"), ResolvedValues.Origin.DUNGEON)
	assert_eq(resolved.get_origin("scaling.hp.per_tier"), ResolvedValues.Origin.GLOBAL)
	assert_eq(resolved.get_origin("scaling.attack_speed.per_tier"), ResolvedValues.Origin.GLOBAL)


func test_both_dungeons_grow_over_time_from_tier_2_and_fully_from_tier_3() -> void:
	var growth_by_tier: Dictionary[int, float] = {1: 1.0, 2: 1.5, 3: 2.25, 10: 2.25}
	for dungeon_id: String in ["crypt", "graveyard"]:
		var dungeon := _content.get_dungeon(dungeon_id)
		var enemy_id := dungeon.enemy_pool[0].enemy_id
		for tier in growth_by_tier:
			var run_scaling := _scaling_for(dungeon, tier)
			var growth := (
				run_scaling.scale(enemy_id, 300.0).hp / run_scaling.scale(enemy_id, 0.0).hp
			)
			assert_almost_eq(
				growth, growth_by_tier[tier], TOLERANCE, "%s Stufe %d" % [dungeon_id, tier]
			)
