extends GutTest

# Portiert aus dungeon-enemies.config.ts (DUNGEON_ENEMY_DEFS, TheIdle, features/dungeon/config/):
# die drei echten Gegner mit ihren Werten, und 1 der 9 Tests von dungeon-enemies.config.test.ts
# ("only drops copper ore and copper ingots", design: Dungeon-Gegner füttern die Kupferwirtschaft).
# Config-Test nach Regel 8 für alle drei Gegner-Klassen plus die Werte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const ENEMY_DIRECTORY: String = "res://src/config/dungeon/enemies/"


func _load_melee() -> MeleeEnemyDef:
	return load(ENEMY_DIRECTORY + "skeleton_melee.tres") as MeleeEnemyDef


func _load_ranged() -> RangedEnemyDef:
	return load(ENEMY_DIRECTORY + "goblin_ranged.tres") as RangedEnemyDef


func _load_mage() -> MageEnemyDef:
	return load(ENEMY_DIRECTORY + "cultist_mage.tres") as MageEnemyDef


func _drop_summary(enemy_def: EnemyDef) -> Array[String]:
	var summary: Array[String] = []
	for drop in enemy_def.drops:
		summary.append(
			(
				"%s %s %d-%d"
				% [drop.item_id, drop.drop_chance_percent, drop.quantity_min, drop.quantity_max]
			)
		)
	return summary


func test_all_enemy_files_of_every_kind_are_valid() -> void:
	for enemy_script: Script in [MeleeEnemyDef, RangedEnemyDef, MageEnemyDef]:
		var all_enemies := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, enemy_script)

		assert_gt(
			all_enemies.size(), 0, "Keine .tres der Klasse %s" % enemy_script.get_global_name()
		)
		for enemy_def in all_enemies:
			assert_eq(
				(enemy_def as EnemyDef).validate(), [] as Array[String], enemy_def.resource_path
			)


func test_the_melee_enemy_has_the_values_of_the_reference() -> void:
	# DUNGEON_ENEMY_DEFS.skeleton_melee: Skelett, #d9d4c0, sizePx 48, hp 10, moveSpeedPx 240,
	# xpReward 12, contactDamage 8, contactDamageCooldownMs 800, meleeVisualEffect slash 150 ms.
	var enemy_def := _load_melee()
	assert_not_null(enemy_def)
	if enemy_def == null:
		return

	assert_eq(enemy_def.id, "skeleton_melee")
	assert_eq(enemy_def.display_name, "Skelett")
	assert_eq(enemy_def.death_puff_color, Color8(0xd9, 0xd4, 0xc0))
	assert_eq(enemy_def.size_px, 48.0)
	assert_eq(enemy_def.hp, 10.0)
	assert_eq(enemy_def.move_speed_px, 240.0)
	assert_eq(enemy_def.xp_reward, 22)
	assert_eq(enemy_def.contact_damage, 15.0)
	assert_eq(enemy_def.contact_damage_cooldown_ms, 800.0)
	assert_eq(enemy_def.hit_effect, MeleeEnemyDef.HitEffect.SLASH)
	assert_eq(enemy_def.hit_effect_duration_ms, 150.0)
	assert_eq(
		_drop_summary(enemy_def),
		["raw_ore_copper 15.0 1-2", "ingot_copper 0.0 1-1", "glow_coal 2.0 1-1"] as Array[String]
	)


func test_the_ghoul_is_a_skeleton_with_more_hp_and_damage() -> void:
	# Ghul (Daniel, 29.11.2026): Kampfwerte und Beute vorerst wie das Skelett, Daniel stellt sie
	# später selbst ein. Eigene ID, eigener Name, eigene Sprites.
	var ghoul := load(ENEMY_DIRECTORY + "ghoul.tres") as MeleeEnemyDef
	var skeleton := _load_melee()
	assert_not_null(ghoul)
	if ghoul == null:
		return

	assert_eq(ghoul.id, "ghoul")
	assert_eq(ghoul.display_name, "Ghul")
	assert_eq(ghoul.sprite.resource_path, "res://src/config/dungeon/ghoul_sprite.tres")
	for property_name: String in [
		"size_px",
		"move_speed_px",
		"xp_reward",
		"spawn_cost",
		"contact_damage_cooldown_ms",
		"hit_effect",
		"hit_effect_duration_ms",
	]:
		assert_eq(ghoul.get(property_name), skeleton.get(property_name), property_name)
	assert_gt(ghoul.hp, skeleton.hp)
	assert_gt(ghoul.contact_damage, skeleton.contact_damage)
	assert_eq(_drop_summary(ghoul), _drop_summary(skeleton))


func test_the_ranged_enemy_has_the_values_of_the_reference() -> void:
	# DUNGEON_ENEMY_DEFS.goblin_ranged: Skelett-Schütze, #4bc96b, sizePx 34, hp 14, moveSpeedPx 110,
	# xpReward 18, arrowDamage 6, arrowSpeedPx 280, preferredRangePx 850, attackCooldownMs 3000.
	var enemy_def := _load_ranged()
	assert_not_null(enemy_def)
	if enemy_def == null:
		return

	assert_eq(enemy_def.id, "goblin_ranged")
	assert_eq(enemy_def.display_name, "Skelett-Schütze")
	assert_eq(enemy_def.death_puff_color, Color8(0x4b, 0xc9, 0x6b))
	assert_eq(enemy_def.size_px, 34.0)
	assert_eq(enemy_def.hp, 16.0)
	assert_eq(enemy_def.move_speed_px, 110.0)
	assert_eq(enemy_def.xp_reward, 26)
	assert_eq(enemy_def.arrow_damage, 8.0)
	assert_eq(enemy_def.arrow_speed_px, 290.0)
	assert_eq(enemy_def.preferred_range_px, 850.0)
	assert_eq(enemy_def.attack_cooldown_ms, 2700.0)
	assert_eq(
		_drop_summary(enemy_def),
		["raw_ore_copper 30.0 1-2", "ingot_copper 0.0 1-1", "glow_coal 2.0 1-1"] as Array[String]
	)


func test_the_mage_enemy_has_the_values_of_the_reference() -> void:
	# DUNGEON_ENEMY_DEFS.cultist_mage: Kultist, #8a4bc9, sizePx 30, hp 26, moveSpeedPx 90,
	# xpReward 24, preferredRangePx 700, laserDamage 4, laserDurationSec 2.5, laserLengthPx 900,
	# laserWidthPx 12, laserTelegraphMs 500, laserCooldownMs 1500, laserHitIntervalMs 400.
	var enemy_def := _load_mage()
	assert_not_null(enemy_def)
	if enemy_def == null:
		return

	assert_eq(enemy_def.id, "cultist_mage")
	assert_eq(enemy_def.display_name, "Kultist")
	assert_eq(enemy_def.death_puff_color, Color8(0x8a, 0x4b, 0xc9))
	assert_eq(enemy_def.size_px, 30.0)
	assert_eq(enemy_def.hp, 26.0)
	assert_eq(enemy_def.move_speed_px, 90.0)
	assert_eq(enemy_def.xp_reward, 35)
	assert_eq(enemy_def.preferred_range_px, 700.0)
	assert_eq(enemy_def.laser_damage, 8.0)
	assert_eq(enemy_def.laser_duration_sec, 2.5)
	assert_eq(enemy_def.laser_length_px, 1200.0)
	assert_eq(enemy_def.laser_width_px, 12.0)
	assert_eq(enemy_def.laser_telegraph_ms, 500.0)
	assert_eq(enemy_def.laser_cooldown_ms, 1500.0)
	assert_eq(enemy_def.laser_hit_interval_ms, 400.0)
	assert_eq(
		_drop_summary(enemy_def),
		["raw_ore_copper 0.0 1-3", "ingot_copper 5.0 1-1", "glow_coal 2.0 1-1"] as Array[String]
	)


func test_only_drops_copper_ore_copper_ingots_and_glow_coal() -> void:
	# Design: Die Gegner des Dungeons füttern die Kupferwirtschaft, dazu die Glutkohle (PRD Inventar
	# 5.4) für den Schmelzofen. Eisen- und Mithril-Erz droppt
	# noch kein Gegner (Beschluss 21: Daniel stellt es später in der Gegner-Config ein).
	var dropped_item_ids: Dictionary[String, bool] = {}
	for enemy_def: EnemyDef in [_load_melee(), _load_ranged(), _load_mage()]:
		for drop in enemy_def.drops:
			dropped_item_ids[drop.item_id] = true

	var sorted_ids: Array[String] = []
	sorted_ids.assign(dropped_item_ids.keys())
	sorted_ids.sort()
	assert_eq(sorted_ids, ["glow_coal", "ingot_copper", "raw_ore_copper"] as Array[String])


func test_the_sprites_of_the_enemies_are_the_ones_of_their_kind() -> void:
	assert_true(_load_melee().get_sprite() is MeleeSpriteDef)
	assert_true(_load_ranged().get_sprite() is RangedSpriteDef)
	assert_true(_load_mage().get_sprite() is MageSpriteDef)
