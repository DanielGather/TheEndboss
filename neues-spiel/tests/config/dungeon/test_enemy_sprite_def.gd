extends GutTest

# Zu `AnimatedEnemySpriteBase` (skeleton-melee.config.ts, TheIdle) gibt es in der Referenz keinen
# Test; alle Tests sind neu. Geprüft wird der gemeinsame Teil aller drei Arten (Bild, Körper,
# Clips, Leichen, Hitbox) an einem Nahkämpfer aus erzeugten Bildern (`EnemySpriteFixture`). Der
# Angriff je Art und die Werte der echten `.tres` stehen in `test_melee_sprite_def.gd`,
# `test_ranged_sprite_def.gd` und `test_mage_sprite_def.gd`.


func test_a_complete_sprite_def_has_no_problems() -> void:
	assert_eq(EnemySpriteFixture.build_melee().validate(), [] as Array[String])


func test_a_fresh_sprite_def_is_invalid() -> void:
	assert_false(MeleeSpriteDef.new().validate().is_empty())


func test_a_frame_size_of_zero_or_below_is_reported_and_stops_the_check() -> void:
	for invalid_size: int in [0, -100]:
		var sprite_def := EnemySpriteFixture.build_melee()
		sprite_def.frame_size = invalid_size

		var problems := sprite_def.validate()

		assert_eq(problems.size(), 1, "%d" % invalid_size)
		assert_string_contains(problems[0], "frame_size")


func test_a_missing_clip_is_reported_by_name() -> void:
	for clip_name: String in ["walk", "death", "attack"]:
		var sprite_def := EnemySpriteFixture.build_melee()
		sprite_def.set(clip_name, null)

		assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "%s fehlt" % clip_name)


func test_a_clip_problem_is_reported_with_the_name_of_the_clip() -> void:
	var sprite_def := EnemySpriteFixture.build_melee()
	sprite_def.walk.frames = [1, 99] as Array[int]

	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "walk: frames[1]")


func test_a_clip_that_does_not_fit_the_frame_size_is_reported() -> void:
	var sprite_def := EnemySpriteFixture.build_melee()
	sprite_def.frame_size = 64

	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "walk: sheet")


func test_a_scale_or_hitbox_radius_of_zero_below_zero_or_not_finite_is_reported() -> void:
	for property_name: String in ["scale", "hitbox_radius_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var sprite_def := EnemySpriteFixture.build_melee()
			sprite_def.set(property_name, invalid_value)

			assert_string_contains(
				EnemySpriteFixture.problems_of(sprite_def),
				property_name,
				"%s %s" % [property_name, invalid_value]
			)


func test_a_negative_facing_deadzone_is_reported_but_zero_is_valid() -> void:
	var sprite_def := EnemySpriteFixture.build_melee()
	sprite_def.facing_deadzone_px = 0.0
	assert_eq(sprite_def.validate(), [] as Array[String])

	sprite_def.facing_deadzone_px = -1.0
	assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), "facing_deadzone_px")


func test_negative_corpse_times_or_a_negative_corpse_limit_are_reported_but_zero_is_valid() -> void:
	for property_name: String in ["corpse_linger_ms", "corpse_fade_out_ms", "max_corpses"]:
		var sprite_def := EnemySpriteFixture.build_melee()
		sprite_def.set(property_name, 0)
		assert_eq(sprite_def.validate(), [] as Array[String], "%s 0" % property_name)

		sprite_def.set(property_name, -1)
		assert_string_contains(EnemySpriteFixture.problems_of(sprite_def), property_name)


func test_the_defaults_are_the_values_of_the_reference() -> void:
	# AnimatedEnemySpriteBase der drei Gegner: frameSize 100, scale 3, facingDeadzonePx 4,
	# randomizeWalkStart an, death: linger 600, fadeOut 300, renderBelowLiving an,
	# belowLivingZIndexOffset 1_000_000, maxCorpses 60, shadow aus.
	var sprite_def := MeleeSpriteDef.new()

	assert_eq(sprite_def.frame_size, 100)
	assert_eq(sprite_def.scale, 3.0)
	assert_eq(sprite_def.facing_deadzone_px, 4.0)
	assert_true(sprite_def.randomize_walk_start)
	assert_eq(sprite_def.corpse_linger_ms, 600)
	assert_eq(sprite_def.corpse_fade_out_ms, 300)
	assert_true(sprite_def.corpses_below_living)
	assert_eq(sprite_def.below_living_z_index_offset, 1000000)
	assert_eq(sprite_def.max_corpses, 60)
	assert_false(sprite_def.shadow_enabled)
