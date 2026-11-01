extends GutTest

# Portiert aus dungeon.config.ts (DUNGEON_CONFIG, TheIdle, features/dungeon/config/) und
# `backgroundColor` aus dungeon-tilemap.config.ts (Beschluss 15), ohne TS-Test (die Referenz hat
# keinen). Config-Test nach Regel 8 plus alle Werte der Referenz: Welt, Figur, Spawn-Grenzen,
# die zehn Wellen, die Endbedingung, Leveling, Zielwahl, Beute und Debug. Die Ablehnungsfälle
# stehen in `test_dungeon_config_validation.gd`.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"

# Die zehn Wellen (je 30 s): Gegner-ID, Anzahl, Intervall in ms. Bewusst anders als die Referenz:
# Daniel hat sie für mehr Gegner eingestellt (docs/migration/NOTES.md). Anzahl 0 heißt, dass der
# Eintrag nicht spawnt.
const EXPECTED_WAVES: Array = [
	[["skeleton_melee", 75, 200.0], ["goblin_ranged", 0, 3000.0], ["cultist_mage", 0, 2000.0]],
	[["skeleton_melee", 125, 300.0], ["goblin_ranged", 0, 3000.0]],
	[["goblin_ranged", 10, 2500.0], ["skeleton_melee", 75, 300.0]],
	[["cultist_mage", 3, 6000.0], ["skeleton_melee", 75, 400.0]],
	[["goblin_ranged", 10, 2200.0], ["cultist_mage", 3, 6000.0], ["skeleton_melee", 100, 250.0]],
	[["skeleton_melee", 80, 300.0], ["goblin_ranged", 8, 1000.0]],
	[["cultist_mage", 5, 4500.0], ["goblin_ranged", 8, 2200.0]],
	[["skeleton_melee", 75, 300.0], ["cultist_mage", 3, 3000.0]],
	[["goblin_ranged", 12, 2000.0], ["cultist_mage", 5, 4500.0], ["skeleton_melee", 45, 800.0]],
	[["skeleton_melee", 350, 100.0], ["goblin_ranged", 5, 500.0], ["cultist_mage", 10, 1000.0]],
]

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


func test_there_are_ten_waves_of_thirty_seconds_in_a_row() -> void:
	assert_eq(_config.waves.size(), 10)
	for wave_index in _config.waves.size():
		assert_eq(
			_config.waves[wave_index].start_at_sec, 30.0 * wave_index, "Welle %d" % wave_index
		)
		assert_eq(
			_config.waves[wave_index].end_at_sec, 30.0 * (wave_index + 1), "Welle %d" % wave_index
		)


func test_every_wave_spawns_the_enemies_counts_and_intervals_of_the_reference() -> void:
	for wave_index in EXPECTED_WAVES.size():
		var expected_entries: Array = EXPECTED_WAVES[wave_index]
		var wave := _config.waves[wave_index]
		assert_eq(wave.spawns.size(), expected_entries.size(), "Welle %d" % wave_index)
		for entry_index in expected_entries.size():
			var expected_entry: Array = expected_entries[entry_index]
			var entry := wave.spawns[entry_index]
			var label := "Welle %d, Eintrag %d" % [wave_index, entry_index]
			assert_eq(entry.enemy_id, expected_entry[0], label)
			assert_eq(entry.count, expected_entry[1], label)
			assert_eq(entry.interval_ms, expected_entry[2], label)
			assert_false(entry.has_alive_limit(), label)


func test_the_run_ends_when_the_last_wave_has_ended_and_no_enemy_is_left() -> void:
	# endCondition: defeatAllEnemies, lastWaveEndsAtSec = MAX_WAVES * WAVE_DURATION_SEC = 300.
	assert_true(_config.end_condition is DefeatAllEnemiesEndCondition)
	assert_eq((_config.end_condition as DefeatAllEnemiesEndCondition).last_wave_ends_at_sec, 300.0)


func test_leveling_is_the_table_of_the_reference() -> void:
	# leveling: xpPerLevel [10, 15, 22, 32, 45, 60, 80, 105, 135, 170, 210, 260, 320, 400, 500,
	# 650, 850, 1100, 1500, 2000], upgradeChoicesPerLevelUp 3, pauseOnLevelUp an.
	var expected_table: Array[int] = [
		10,
		15,
		22,
		32,
		45,
		60,
		80,
		105,
		135,
		170,
		210,
		260,
		320,
		400,
		500,
		650,
		850,
		1100,
		1500,
		2000
	]
	assert_eq(_config.xp_per_level, expected_table)
	assert_eq(_config.upgrade_choices_per_level_up, 3)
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


func test_the_hitbox_debug_starts_off() -> void:
	# debug.showHitboxes: false.
	assert_false(_config.debug_show_hitboxes)
