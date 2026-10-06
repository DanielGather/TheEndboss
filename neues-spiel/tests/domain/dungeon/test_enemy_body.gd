extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): `hitRadiusPx`, `footPointOf` und
# `muzzlePointOf`. Die Position eines Gegners ist die Mitte seiner Hitbox; Werte in Pixeln des
# Sheets werden mit `scale` multipliziert.


func _melee_sprite() -> MeleeSpriteDef:
	var sprite := EnemySpriteFixture.build_melee()
	sprite.scale = 3.0
	sprite.hitbox_radius_px = 8.0
	sprite.hitbox_offset_px = Vector2(0.0, -7.0)
	return sprite


func test_the_hitbox_is_a_circle_around_the_position_with_the_scaled_radius() -> void:
	var hitbox := EnemyBody.get_hitbox(Vector2(100.0, 200.0), _melee_sprite())

	assert_eq(hitbox.center, Vector2(100.0, 200.0))
	assert_eq(hitbox.radius, 24.0)


func test_the_foot_lies_the_scaled_offset_away_from_the_hitbox() -> void:
	# Versatz (0, -7) mal 3: der Fuß liegt 21 unter der Mitte der Hitbox.
	assert_eq(EnemyBody.get_foot(Vector2(100.0, 200.0), _melee_sprite()), Vector2(100.0, 221.0))


func test_a_sideways_hitbox_offset_moves_the_foot_too() -> void:
	var sprite := _melee_sprite()
	sprite.hitbox_offset_px = Vector2(2.0, -7.0)

	assert_eq(EnemyBody.get_foot(Vector2(100.0, 200.0), sprite), Vector2(94.0, 221.0))


func test_the_muzzle_is_the_scaled_offset_from_the_foot_mirrored_with_the_facing() -> void:
	# Schütze: Hitbox-Versatz (0, -9), Mündung (10, -8), Skalierung 3. Fuß = Mitte + (0, 27);
	# Mündung rechts = Fuß + (30, -24), links = Fuß + (-30, -24).
	var sprite := EnemySpriteFixture.build_ranged()
	sprite.scale = 3.0
	sprite.hitbox_offset_px = Vector2(0.0, -9.0)
	sprite.arrow_muzzle_offset_px = Vector2(10.0, -8.0)
	var center := Vector2(500.0, 400.0)

	assert_eq(
		EnemyBody.get_muzzle(center, PlayerMovement.Facing.RIGHT, sprite), Vector2(530.0, 403.0)
	)
	assert_eq(
		EnemyBody.get_muzzle(center, PlayerMovement.Facing.LEFT, sprite), Vector2(470.0, 403.0)
	)


func test_the_depth_is_the_foot_plus_the_scaled_foot_offset() -> void:
	var sprite := EnemySpriteFixture.build_mage()
	sprite.scale = 3.0
	sprite.foot_offset_px = 6.0

	assert_eq(EnemyBody.get_depth_y(Vector2(0.0, 100.0), sprite), 118.0)
