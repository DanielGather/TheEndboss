extends GutTest

# Portiert aus skeleton-melee.config.ts (SKELETON_MELEE_SPRITE_CONFIG, TheIdle, features/dungeon/
# config/), ohne TS-Test (die Referenz hat keinen). Der Nahkämpfer: Walk, Angriff und Tod, dazu wann
# im Schlag der Schaden fällt. Config-Test nach Regel 8 plus die Werte der Referenz; die Prüfungen
# des gemeinsamen Teils stehen in `test_enemy_sprite_def.gd`.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/skeleton_melee_sprite.tres"
const GHOUL_PATH: String = "res://src/config/dungeon/ghoul_sprite.tres"


func test_all_melee_sprite_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, MeleeSpriteDef)

	assert_gt(all_configs.size(), 0, "Keine MeleeSpriteDef-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as MeleeSpriteDef).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# SKELETON_MELEE_SPRITE_CONFIG: anchorPx (50, 57), footOffsetPx 0, walk Skeleton_Walk.png
	# Bilder 1-8 10 fps Schleife, attack Skeleton_Attack02.png Bilder 1-7 12 fps einmal, death
	# Skeleton_Death.png Bilder 1-4 10 fps einmal, attack.hitFrame 4 mit syncDamageToHitFrame und
	# stopMovement, keepLegacyHitEffect aus, hitbox radiusPx 8 offset (0, -7).
	var config := load(CONFIG_PATH) as MeleeSpriteDef
	assert_not_null(config, "%s lässt sich nicht als MeleeSpriteDef laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.anchor_px, Vector2(50.0, 57.0))
	assert_eq(config.foot_offset_px, 0.0)
	assert_eq(
		config.walk.sheet.resource_path, "res://assets/enemies/skeleton_melee/Skeleton_Walk.png"
	)
	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq(config.walk.fps, 10.0)
	assert_true(config.walk.loop)
	assert_eq(
		config.attack.sheet.resource_path,
		"res://assets/enemies/skeleton_melee/Skeleton_Attack02.png"
	)
	assert_eq(config.attack.frames, [1, 2, 3, 4, 5, 6, 7] as Array[int])
	assert_eq(config.attack.fps, 12.0)
	assert_false(config.attack.loop)
	assert_eq(
		config.death.sheet.resource_path, "res://assets/enemies/skeleton_melee/Skeleton_Death.png"
	)
	assert_eq(config.death.frames, [1, 2, 3, 4] as Array[int])
	assert_eq(config.death.fps, 10.0)
	assert_false(config.death.loop)
	assert_eq(config.attack_hit_frame, 4)
	assert_true(config.sync_damage_to_hit_frame)
	assert_true(config.stop_movement_while_attacking)
	assert_false(config.keep_legacy_hit_effect)
	assert_eq(config.hitbox_radius_px, 8.0)
	assert_eq(config.hitbox_offset_px, Vector2(0.0, -7.0))
	assert_false(config.shadow_enabled)


func test_the_ghoul_has_the_values_of_its_pixel_sheets() -> void:
	# Ghul (Wunsch von Daniel vom 29.11.2026, am selben Tag von den geglätteten HD-Sheets auf
	# Pixel-Art umgestellt): Sheets mit 150 px je Bild, Skalierung 2 (auf dem Bildschirm so groß wie
	# vorher 300 px mal 1), Anker (75, 85.5), Walk 8 Bilder Schleife, Schlag 8 Bilder einmal mit
	# Treffer bei Bild 5. Keine Todes-Animation: Bild 1 des Walk-Sheets, liegt 0 ms und wird nur
	# ausgeblendet. Pixel-Art, also nicht geglättet. Hitbox wie vorher, in Pixeln des Sheets halbiert:
	# Körper etwa 25 x 35 px, Mitte 16,5 px über dem Fuß.
	var config := load(GHOUL_PATH) as MeleeSpriteDef
	assert_not_null(config, "%s lässt sich nicht als MeleeSpriteDef laden" % GHOUL_PATH)
	if config == null:
		return

	assert_eq(config.frame_size, 150)
	assert_eq(config.scale, 2.0)
	assert_eq(config.anchor_px, Vector2(75.0, 85.5))
	assert_eq(config.walk.sheet.resource_path, "res://assets/enemies/ghoul/ghoul_walk_gk.png")
	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_true(config.walk.loop)
	assert_eq(config.attack.sheet.resource_path, "res://assets/enemies/ghoul/ghoul_attack_gk.png")
	assert_eq(config.attack.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_false(config.attack.loop)
	assert_eq(config.attack_hit_frame, 5)
	assert_eq(config.death.sheet.resource_path, "res://assets/enemies/ghoul/ghoul_walk_gk.png")
	assert_eq(config.death.frames, [1] as Array[int])
	assert_false(config.death.loop)
	assert_eq(config.corpse_linger_ms, 0)
	assert_gt(config.corpse_fade_out_ms, 0, "der Ghul blendet aus")
	assert_false(config.smooth_filter)
	assert_eq(config.hitbox_radius_px, 12.5)
	assert_eq(config.hitbox_offset_px, Vector2(0.0, -16.5))


func test_pixel_art_enemies_stay_unsmoothed() -> void:
	assert_false((load(CONFIG_PATH) as MeleeSpriteDef).smooth_filter)
	assert_false(EnemySpriteFixture.build_melee().smooth_filter, "Ausgangswert: aus")


func test_the_hit_frame_must_lie_in_the_attack_clip() -> void:
	for invalid_frame: int in [0, -1, 8]:
		var sprite_def := EnemySpriteFixture.build_melee()
		sprite_def.attack_hit_frame = invalid_frame

		assert_string_contains(
			EnemySpriteFixture.problems_of(sprite_def), "attack_hit_frame", "%d" % invalid_frame
		)

	for valid_frame: int in [1, 7]:
		var sprite_def := EnemySpriteFixture.build_melee()
		sprite_def.attack_hit_frame = valid_frame
		assert_eq(sprite_def.validate(), [] as Array[String], "%d" % valid_frame)


func test_the_hit_frame_counts_positions_in_the_clip_not_sheet_numbers() -> void:
	# Ein Clip, der nur die Bilder 5 bis 7 spielt: "Bild 3" ist die dritte Position (Bild 7).
	var sprite_def := EnemySpriteFixture.build_melee()
	sprite_def.attack.frames = [5, 6, 7] as Array[int]
	sprite_def.attack_hit_frame = 3
	assert_eq(sprite_def.validate(), [] as Array[String])

	sprite_def.attack_hit_frame = 4
	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "attack_hit_frame")
