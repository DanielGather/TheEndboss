extends GutTest

# Portiert aus dungeon.config.ts (DUNGEON_CONFIG, TheIdle, features/dungeon/config/) und
# `backgroundColor` aus dungeon-tilemap.config.ts (Beschluss 15), ohne TS-Test (die Referenz hat
# keinen). Config-Test nach Regel 8 plus alle Werte der Referenz: Welt, Figur, Spawn-Grenzen,
# Leveling, Zielwahl, Beute und Debug. Die Ablehnungsfälle
# stehen in `test_dungeon_config_validation.gd`.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"

var _config: DungeonConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as DungeonConfig


func test_all_dungeon_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DungeonConfig)

	assert_gt(all_configs.size(), 0, "Keine DungeonConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as DungeonConfig).validate(), [] as Array[String], config.resource_path)


func test_the_world_the_start_and_the_background_are_the_values_of_the_reference() -> void:
	# world: widthPx 3000, heightPx 1688, playerStart (1500, 844); backgroundColor 0x3a3a3a.
	assert_eq(_config.world_size, Vector2(3000.0, 1688.0))
	assert_eq(_config.player_start, Vector2(1500.0, 844.0))
	assert_eq(_config.background_color, Color8(0x3a, 0x3a, 0x3a))
	# Hintergrund der Pixi-App (DungeonWorld.mount): 0x050506.
	assert_eq(_config.letterbox_color, Color8(0x05, 0x05, 0x06))


func test_the_player_and_the_spawn_limits_are_the_values_of_the_reference() -> void:
	# player: hitboxRadiusPx 24, hpRegenEnabled an; spawnMarginPx 80; enemies.collideWithEachOther an.
	# maxTotalAliveEnemies ist bewusst 5000 statt 150 der Referenz (NOTES.md).
	assert_eq(_config.player_hitbox_radius_px, 24.0)
	assert_true(_config.hp_regen_enabled)
	assert_eq(_config.spawn_margin_px, 80.0)
	assert_eq(_config.max_total_alive_enemies, 5000)
	assert_true(_config.enemies_collide_with_each_other)


func test_the_constants_of_the_enemy_controller_are_the_values_of_the_reference() -> void:
	# EnemyController.ts: KEEP_DISTANCE_HYSTERESIS_PX 15, `margin` der Pfeile 60.
	assert_eq(_config.keep_distance_hysteresis_px, 15.0)
	assert_eq(_config.arrow_exit_margin_px, 60.0)


func test_leveling_is_the_table_of_the_reference() -> void:
	# leveling: xpPerLevel [10, 15, 22, 32, 45, 60, 80, 105, 135, 170, 210, 260, 320, 400, 500,
	# 650, 850, 1100, 1500, 2000], upgradeChoicesPerLevelUp 3, pauseOnLevelUp an. Bewusste Abweichung:
	# ab Level 10 flachere Kurve (docs/migration/NOTES.md).
	var expected_table: Array[int] = [
		10, 15, 22, 32, 45, 60, 80, 105, 135, 165, 200, 240, 285, 335, 390, 450, 520, 600, 690, 790
	]
	assert_eq(_config.xp_per_level, expected_table)
	assert_true(_config.pause_on_level_up)


func test_the_cooldown_keeps_running_without_a_target() -> void:
	# targeting.cooldownWhileNoTarget: "continue".
	assert_eq(_config.cooldown_while_no_target, DungeonConfig.NoTargetCooldown.CONTINUE)


func test_the_exp_orb_is_the_green_sphere_of_the_reference() -> void:
	# loot.expOrb: sprite glowing-green-experience-orb-icon-8e5f.png Skalierung 1, fallbackCircle
	# radiusPx 6 color #09ff00, pickupRadiusPx 40.
	var orb := _config.exp_orb
	assert_eq(
		orb.texture.resource_path, "res://assets/exp_orb/glowing-green-experience-orb-icon-8e5f.png"
	)
	assert_eq(orb.sprite_scale, 1.0)
	assert_eq(orb.fallback_radius_px, 6.0)
	assert_eq(orb.fallback_color, Color8(0x09, 0xff, 0x00))
	assert_eq(orb.pickup_radius_px, 40.0)


func test_the_item_drop_is_the_values_of_the_reference() -> void:
	# loot.itemDrop: spriteScale 1.5, pickupRadiusPx 40, fallbackCircle radiusPx 6 color #ffffff.
	var item_drop := _config.item_drop
	assert_eq(item_drop.sprite_scale, 1.5)
	assert_eq(item_drop.pickup_radius_px, 40.0)
	assert_eq(item_drop.fallback_radius_px, 6.0)
	assert_eq(item_drop.fallback_color, Color.WHITE)


func test_the_magnet_has_the_values_of_the_prd() -> void:
	# PRD_Magnet_Pickup 2.1 (Daniel, 19.11.2026): an, erster nach 60 s, dann alle 60 s, höchstens
	# einer, Rand 150, Abstand 400 bis 1100, bleibt liegen, Aufnahme 40, zieht Orbs und Drops, keine
	# Nachwirkung, Zug × 2,5. Bewegung mit den Werten der Items (effects.config.ts), eigene Resource.
	var magnet := _config.magnet
	assert_true(magnet.enabled)
	assert_eq(magnet.first_spawn_s, 60.0)
	assert_eq(magnet.interval_s, 60.0)
	assert_eq(magnet.max_on_field, 1)
	assert_eq(magnet.edge_margin_px, 150.0)
	assert_eq(magnet.min_distance_from_player_px, 400.0)
	assert_eq(magnet.max_distance_from_player_px, 1100.0)
	assert_eq(magnet.lifetime_s, 0.0)
	assert_eq(magnet.pickup_radius_px, 40.0)
	assert_true(magnet.pulls_exp_orbs)
	assert_true(magnet.pulls_item_drops)
	assert_eq(magnet.pull_duration_s, 0.0)
	assert_eq(magnet.pull_speed_factor, 2.5)
	var motion := magnet.motion
	assert_eq(motion.pop_arc_height_px, 20.0)
	assert_eq(motion.pop_duration_ms, 300.0)
	assert_eq(motion.landing_spread_px, 24.0)
	assert_eq(motion.bob_amplitude_px, 2.0)
	assert_eq(motion.bob_period_ms, 900.0)
	assert_eq(motion.magnet_acceleration, 1400.0)
	assert_eq(motion.magnet_max_speed, 900.0)
	assert_eq(motion.magnet_reach_distance_px, 12.0)
	assert_almost_eq(motion.shrink_fraction, 0.8, 0.0001)
	assert_ne(motion, _config.item_drop.motion, "eine eigene")


func test_the_magnet_looks_like_the_prd() -> void:
	# PRD_Magnet_Pickup 2.1: magnet_24x24.png 1,5-fach (wie Items), Leuchtkreis #ff4d4d Radius 26,
	# Puls 900 ms; Ring Rot mit Deckkraft 0,6, 450 ms bis Radius 1800; Text „Magnet!“. Neu (nicht im
	# PRD): schwächster Puls 0,4 und Ringbreite 8.
	var magnet := _config.magnet
	assert_eq(magnet.texture.resource_path, "res://assets/items/magnet_24x24.png")
	assert_eq(magnet.sprite_scale, 1.5)
	assert_eq(magnet.glow_color, Color("ff4d4d"))
	assert_eq(magnet.glow_radius_px, 26.0)
	assert_eq(magnet.glow_pulse_period_ms, 900.0)
	assert_almost_eq(magnet.glow_pulse_min_strength, 0.4, 0.0001)
	assert_true(magnet.pulse_ring_color.is_equal_approx(Color(1.0, 0.35, 0.35, 0.6)))
	assert_eq(magnet.pulse_ring_duration_ms, 450.0)
	assert_eq(magnet.pulse_ring_max_radius_px, 1800.0)
	assert_eq(magnet.pulse_ring_width_px, 8.0)
	assert_eq(magnet.collect_text, "Magnet!")


func test_the_hitbox_debug_starts_off() -> void:
	# debug.showHitboxes: false.
	assert_false(_config.debug_show_hitboxes)
