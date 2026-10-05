extends GutTest

# Portiert aus WizardSprite.ts (`getHitbox`, `getMuzzlePosition`, `footY`, TheIdle,
# features/player/); die Referenz hat dazu keinen Test, alle Tests sind neu, Werte von Hand
# gerechnet. Die Hitbox ist nur ein Kreis aus Daten (`CircleHitbox`): Wer getroffen wird,
# entscheidet die Domain, nicht die Szene (Regel 10). Mit den Werten der Referenz
# (`WizardSpriteConfig`-Standard): Skalierung 3, Hitbox-Radius 6 gibt 18, Mündungspunkt
# (24, 3) gibt (72, 9), Fußversatz 9 gibt 27.

const POSITION: Vector2 = Vector2(100.0, 200.0)

# get_hitbox: Radius und Versatz aus der Config, mit der Skalierung malgenommen


func test_the_hitbox_sits_on_the_body_center_with_the_scaled_radius() -> void:
	var hitbox := PlayerBody.get_hitbox(POSITION, WizardSpriteConfig.new())

	assert_eq(hitbox.center, Vector2(100.0, 200.0))
	assert_eq(hitbox.radius, 18.0)


func test_the_hitbox_offset_is_scaled_and_not_mirrored() -> void:
	# Versatz (2, -1) mal Skalierung 3 = (6, -3). Die Referenz spiegelt ihn nicht mit.
	var config := WizardSpriteConfig.new()
	config.hitbox_offset_px = Vector2(2.0, -1.0)

	var hitbox := PlayerBody.get_hitbox(POSITION, config)

	assert_eq(hitbox.center, Vector2(106.0, 197.0))


func test_the_hitbox_follows_the_scale_and_the_radius_of_the_config() -> void:
	# Radius 10 mal Skalierung 2 = 20, unabhängig von der Größe des Bildes.
	var config := WizardSpriteConfig.new()
	config.scale = 2.0
	config.hitbox_radius_px = 10.0

	var hitbox := PlayerBody.get_hitbox(POSITION, config)

	assert_eq(hitbox.radius, 20.0)


func test_the_hitbox_does_not_depend_on_the_frame_size() -> void:
	# Hitbox-Radius und sichtbare Größe sind bewusst unabhängige Werte.
	var config := WizardSpriteConfig.new()
	config.frame_size = 48

	assert_eq(PlayerBody.get_hitbox(POSITION, config).radius, 18.0)


# get_muzzle_position: Stabspitze, x wird mit der Blickrichtung gespiegelt


func test_the_muzzle_is_right_of_the_body_when_facing_right() -> void:
	# (24, 3) mal 3 = (72, 9).
	var muzzle := PlayerBody.get_muzzle_position(
		POSITION, PlayerMovement.Facing.RIGHT, WizardSpriteConfig.new()
	)

	assert_eq(muzzle, Vector2(172.0, 209.0))


func test_the_muzzle_is_left_of_the_body_when_facing_left() -> void:
	# Nur x wird gespiegelt, y bleibt.
	var muzzle := PlayerBody.get_muzzle_position(
		POSITION, PlayerMovement.Facing.LEFT, WizardSpriteConfig.new()
	)

	assert_eq(muzzle, Vector2(28.0, 209.0))


func test_the_muzzle_follows_the_offset_and_the_scale_of_the_config() -> void:
	var config := WizardSpriteConfig.new()
	config.scale = 2.0
	config.muzzle_offset_px = Vector2(10.0, -5.0)

	var muzzle := PlayerBody.get_muzzle_position(POSITION, PlayerMovement.Facing.RIGHT, config)

	assert_eq(muzzle, Vector2(120.0, 190.0))


# get_foot_y: Sortierwert und Lage des Schattens


func test_the_feet_are_below_the_body_center_by_the_scaled_offset() -> void:
	# 9 mal 3 = 27.
	assert_eq(PlayerBody.get_foot_y(POSITION, WizardSpriteConfig.new()), 227.0)


func test_the_feet_follow_the_offset_and_the_scale_of_the_config() -> void:
	var config := WizardSpriteConfig.new()
	config.scale = 2.0
	config.foot_offset_px = 12.0

	assert_eq(PlayerBody.get_foot_y(POSITION, config), 224.0)
