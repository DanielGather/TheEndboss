extends GutTest

# Portiert aus ghostfire.config.ts (GHOSTFIRE_SPRITE_CONFIG, TheIdle, features/dungeon/config/),
# ohne TS-Test (die Referenz hat keinen). Der Magier "Ghostfire": Schweben, Cast in drei
# Abschnitten (Vorwarnung, aktiv, Rückstoß), Tod und der Strahl. Config-Test nach Regel 8 plus die
# Werte der Referenz; der gemeinsame Teil steht in `test_enemy_sprite_def.gd`.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/ghostfire_sprite.tres"
const ASSET_DIRECTORY: String = "res://assets/enemies/ghostfire_mage/"


func test_all_mage_sprite_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, MageSpriteDef)

	assert_gt(all_configs.size(), 0, "Keine MageSpriteDef-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as MageSpriteDef).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference_for_body_and_clips() -> void:
	# GHOSTFIRE_SPRITE_CONFIG: anchorPx (52, 45), footOffsetPx 6, walk Ghostfire_Flying.png 1-6 8 fps
	# Schleife, death Ghostfire_Death.png 1-6 10 fps einmal, cast Ghostfire_Cast.png: windup 1-3
	# 8 fps, active 4-5 10 fps, recoil 6-7 10 fps; hitbox radiusPx 6 offset (0, 0).
	var config := load(CONFIG_PATH) as MageSpriteDef
	assert_not_null(config, "%s lässt sich nicht als MageSpriteDef laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.anchor_px, Vector2(52.0, 45.0))
	assert_eq(config.foot_offset_px, 6.0)
	assert_eq(config.walk.sheet.resource_path, ASSET_DIRECTORY + "Ghostfire_Flying.png")
	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_eq(config.walk.fps, 8.0)
	assert_true(config.walk.loop)
	assert_eq(config.death.sheet.resource_path, ASSET_DIRECTORY + "Ghostfire_Death.png")
	assert_eq(config.death.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_eq(config.death.fps, 10.0)
	assert_false(config.death.loop)
	assert_eq(config.hitbox_radius_px, 6.0)
	assert_eq(config.hitbox_offset_px, Vector2.ZERO)

	var cast_stages: Array[SpriteClipDef] = [
		config.cast_windup, config.cast_active, config.cast_recoil
	]
	var expected_frames: Array[Array] = [[1, 2, 3], [4, 5], [6, 7]]
	var expected_fps: Array[float] = [8.0, 10.0, 10.0]
	for stage_index in cast_stages.size():
		var stage := cast_stages[stage_index]
		assert_eq(stage.sheet.resource_path, ASSET_DIRECTORY + "Ghostfire_Cast.png")
		assert_eq(
			stage.frames, expected_frames[stage_index] as Array[int], "Abschnitt %d" % stage_index
		)
		assert_eq(stage.fps, expected_fps[stage_index], "Abschnitt %d" % stage_index)
		assert_false(stage.loop, "Abschnitt %d" % stage_index)


func test_the_real_config_has_the_values_of_the_reference_for_the_beam() -> void:
	# beam: Ghostfire_Beam.png, scale 1, originRadiusPx 0, rotationOffsetDeg 0, arc sourceRect
	# (0, 32, 14, 22) pivot (8, 10.5), body sourceRect (14, 41, 86, 3) pivot (0, 1.5) startOffsetPx 6,
	# frames telegraph 1 active 2 end 3, telegraph alpha 0.6 showArc aus, endMs 150, endShowArc aus,
	# thicknessScale 1, bodyThicknessMode fitHitbox.
	var config := load(CONFIG_PATH) as MageSpriteDef
	if config == null:
		fail_test("%s lässt sich nicht als MageSpriteDef laden" % CONFIG_PATH)
		return

	assert_eq(config.beam_texture.resource_path, ASSET_DIRECTORY + "Ghostfire_Beam.png")
	assert_eq(config.beam_scale, 1.0)
	assert_eq(config.beam_origin_radius_px, 0.0)
	assert_eq(config.beam_rotation_offset_deg, 0.0)
	assert_eq(config.beam_arc_source_rect, Rect2(0.0, 32.0, 14.0, 22.0))
	assert_eq(config.beam_arc_pivot_px, Vector2(8.0, 10.5))
	assert_eq(config.beam_body_source_rect, Rect2(14.0, 41.0, 86.0, 3.0))
	assert_eq(config.beam_body_pivot_px, Vector2(0.0, 1.5))
	assert_eq(config.beam_body_start_offset_px, 6.0)
	assert_eq(config.beam_frame_telegraph, 1)
	assert_eq(config.beam_frame_active, 2)
	assert_eq(config.beam_frame_end, 3)
	assert_eq(config.beam_telegraph_alpha, 0.6)
	assert_false(config.beam_telegraph_show_arc)
	assert_eq(config.beam_end_ms, 150)
	assert_false(config.beam_end_show_arc)
	assert_eq(config.beam_thickness_scale, 1.0)
	assert_eq(config.beam_body_thickness_mode, MageSpriteDef.BodyThicknessMode.FIT_HITBOX)


func test_a_complete_mage_sprite_def_is_valid() -> void:
	assert_eq(EnemySpriteFixture.build_mage().validate(), [] as Array[String])


func test_a_missing_cast_stage_is_reported_by_name() -> void:
	for stage_name: String in ["cast_windup", "cast_active", "cast_recoil"]:
		var sprite_def := EnemySpriteFixture.build_mage()
		sprite_def.set(stage_name, null)

		assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "%s fehlt" % stage_name)


func test_a_missing_beam_texture_is_reported() -> void:
	var sprite_def := EnemySpriteFixture.build_mage()
	sprite_def.beam_texture = null

	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "beam_texture")


func test_a_beam_frame_beyond_the_sheet_or_below_one_is_reported() -> void:
	for property_name: String in ["beam_frame_telegraph", "beam_frame_active", "beam_frame_end"]:
		for invalid_frame: int in [0, 4]:
			var sprite_def := EnemySpriteFixture.build_mage()
			sprite_def.set(property_name, invalid_frame)

			assert_string_contains(
				EnemySpriteFixture.problems_of(sprite_def),
				property_name,
				"%s %d" % [property_name, invalid_frame]
			)


func test_a_beam_source_rect_outside_the_frame_or_without_area_is_reported() -> void:
	for property_name: String in ["beam_arc_source_rect", "beam_body_source_rect"]:
		for invalid_rect: Rect2 in [
			Rect2(90.0, 0.0, 20.0, 5.0), Rect2(0.0, 0.0, 0.0, 5.0), Rect2(0.0, 0.0, 5.0, 0.0)
		]:
			var sprite_def := EnemySpriteFixture.build_mage()
			sprite_def.set(property_name, invalid_rect)

			assert_string_contains(
				EnemySpriteFixture.problems_of(sprite_def),
				property_name,
				"%s %s" % [property_name, invalid_rect]
			)


func test_a_beam_scale_or_thickness_scale_of_zero_or_below_is_reported() -> void:
	for property_name: String in ["beam_scale", "beam_thickness_scale"]:
		var sprite_def := EnemySpriteFixture.build_mage()
		sprite_def.set(property_name, 0.0)

		assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), property_name)


func test_the_telegraph_alpha_must_lie_between_zero_and_one_and_the_end_time_not_below_zero(
) -> void:
	var sprite_def := EnemySpriteFixture.build_mage()
	sprite_def.beam_telegraph_alpha = 1.5
	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "beam_telegraph_alpha")

	sprite_def = EnemySpriteFixture.build_mage()
	sprite_def.beam_end_ms = -1
	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "beam_end_ms")
