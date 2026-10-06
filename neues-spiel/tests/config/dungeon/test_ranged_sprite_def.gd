extends GutTest

# Portiert aus skeleton-archer.config.ts (SKELETON_ARCHER_SPRITE_CONFIG, TheIdle, features/dungeon/
# config/), ohne TS-Test (die Referenz hat keinen). Der Schütze: Walk, Angriff und Tod, wann im
# Schuss der Pfeil entsteht und der Pfeil selbst. Config-Test nach Regel 8 plus die Werte der
# Referenz; der gemeinsame Teil steht in `test_enemy_sprite_def.gd`.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/skeleton_archer_sprite.tres"


func test_all_ranged_sprite_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, RangedSpriteDef)

	assert_gt(all_configs.size(), 0, "Keine RangedSpriteDef-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as RangedSpriteDef).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# SKELETON_ARCHER_SPRITE_CONFIG: anchorPx (50, 58), walk Archer_Walk.png 1-8 10 fps Schleife,
	# attack Archer_Attack.png 1-9 12 fps einmal, death Archer_Death.png 1-4 10 fps einmal,
	# attack: releaseFrame 7, syncArrowToReleaseFrame, aimAt release, stopMovement; arrow:
	# Archer_Arrow.png, sourceRect (41, 47, 20, 7), scale 3, muzzleOffsetPx (10, -8),
	# rotationOffsetDeg 0, hitbox radiusPx 4; hitbox radiusPx 8 offset (0, -9).
	var config := load(CONFIG_PATH) as RangedSpriteDef
	assert_not_null(config, "%s lässt sich nicht als RangedSpriteDef laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.anchor_px, Vector2(50.0, 58.0))
	assert_eq(
		config.walk.sheet.resource_path, "res://assets/enemies/skeleton_archer/Archer_Walk.png"
	)
	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq(config.walk.fps, 10.0)
	assert_true(config.walk.loop)
	assert_eq(
		config.attack.sheet.resource_path, "res://assets/enemies/skeleton_archer/Archer_Attack.png"
	)
	assert_eq(config.attack.frames, [1, 2, 3, 4, 5, 6, 7, 8, 9] as Array[int])
	assert_eq(config.attack.fps, 12.0)
	assert_false(config.attack.loop)
	assert_eq(
		config.death.sheet.resource_path, "res://assets/enemies/skeleton_archer/Archer_Death.png"
	)
	assert_eq(config.death.frames, [1, 2, 3, 4] as Array[int])
	assert_eq(config.death.fps, 10.0)
	assert_false(config.death.loop)
	assert_eq(config.release_frame, 7)
	assert_true(config.sync_arrow_to_release_frame)
	assert_eq(config.aim_at, RangedSpriteDef.AimTime.RELEASE)
	assert_true(config.stop_movement_while_attacking)
	assert_eq(
		config.arrow_texture.resource_path, "res://assets/enemies/skeleton_archer/Archer_Arrow.png"
	)
	assert_eq(config.arrow_source_rect, Rect2(41.0, 47.0, 20.0, 7.0))
	assert_eq(config.arrow_scale, 3.0)
	assert_eq(config.arrow_muzzle_offset_px, Vector2(10.0, -8.0))
	assert_eq(config.arrow_rotation_offset_deg, 0.0)
	assert_eq(config.arrow_hitbox_radius_px, 4.0)
	assert_eq(config.hitbox_radius_px, 8.0)
	assert_eq(config.hitbox_offset_px, Vector2(0.0, -9.0))


func test_a_complete_ranged_sprite_def_is_valid() -> void:
	assert_eq(EnemySpriteFixture.build_ranged().validate(), [] as Array[String])


func test_the_release_frame_must_lie_in_the_attack_clip() -> void:
	for invalid_frame: int in [0, -1, 10]:
		var sprite_def := EnemySpriteFixture.build_ranged()
		sprite_def.release_frame = invalid_frame

		assert_string_contains(
			EnemySpriteFixture.problems_of(sprite_def), "release_frame", "%d" % invalid_frame
		)

	for valid_frame: int in [1, 9]:
		var sprite_def := EnemySpriteFixture.build_ranged()
		sprite_def.release_frame = valid_frame
		assert_eq(sprite_def.validate(), [] as Array[String], "%d" % valid_frame)


func test_a_missing_arrow_texture_is_reported() -> void:
	var sprite_def := EnemySpriteFixture.build_ranged()
	sprite_def.arrow_texture = null

	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "arrow_texture")


func test_an_arrow_source_rect_outside_the_image_or_without_area_is_reported() -> void:
	for invalid_rect: Rect2 in [
		Rect2(90.0, 47.0, 20.0, 7.0),
		Rect2(-1.0, 0.0, 10.0, 10.0),
		Rect2(10.0, 10.0, 0.0, 5.0),
		Rect2(10.0, 10.0, 5.0, 0.0)
	]:
		var sprite_def := EnemySpriteFixture.build_ranged()
		sprite_def.arrow_source_rect = invalid_rect

		assert_string_contains(
			EnemySpriteFixture.problems_of(sprite_def), "arrow_source_rect", "%s" % invalid_rect
		)


func test_an_arrow_scale_or_hitbox_radius_of_zero_or_below_is_reported() -> void:
	for property_name: String in ["arrow_scale", "arrow_hitbox_radius_px"]:
		for invalid_value: float in [0.0, -1.0, NAN]:
			var sprite_def := EnemySpriteFixture.build_ranged()
			sprite_def.set(property_name, invalid_value)

			assert_string_contains(
				EnemySpriteFixture.problems_of(sprite_def),
				property_name,
				"%s %s" % [property_name, invalid_value]
			)
