extends GutTest

# Portiert aus `WizardSprite.playCast` (TheIdle): Beim Schuss schaut die Figur zum Ziel, aber erst
# ab einer Totzone (`facingDeadzonePx`, 4 Einheiten der x-Anteil der Zielrichtung), gegen Flackern,
# wenn das Ziel fast senkrecht über oder unter der Figur liegt. Die Referenz hat dazu keinen Test,
# alle Tests sind neu. `aim_dx` ist Zielpunkt minus Körpermitte, die Totzone ist ein Wert der
# `WizardSpriteConfig` (kein Mal Skalierung, wie in der Referenz).

const RIGHT := PlayerMovement.Facing.RIGHT
const LEFT := PlayerMovement.Facing.LEFT


func test_a_target_to_the_right_turns_the_figure_right() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(120.0, LEFT, 4.0), RIGHT)


func test_a_target_to_the_left_turns_the_figure_left() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(-120.0, RIGHT, 4.0), LEFT)


func test_a_target_inside_the_dead_zone_keeps_the_facing() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(3.9, LEFT, 4.0), LEFT)
	assert_eq(PlayerMovement.resolve_facing_toward_aim(-3.9, RIGHT, 4.0), RIGHT)
	assert_eq(PlayerMovement.resolve_facing_toward_aim(0.0, LEFT, 4.0), LEFT)
	assert_eq(PlayerMovement.resolve_facing_toward_aim(0.0, RIGHT, 4.0), RIGHT)


func test_exactly_the_dead_zone_still_keeps_the_facing() -> void:
	# Die Referenz vergleicht mit `>`: Erst mehr als 4 Einheiten drehen die Figur.
	assert_eq(PlayerMovement.resolve_facing_toward_aim(4.0, LEFT, 4.0), LEFT)
	assert_eq(PlayerMovement.resolve_facing_toward_aim(-4.0, RIGHT, 4.0), RIGHT)


func test_just_beyond_the_dead_zone_turns_the_figure() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(4.01, LEFT, 4.0), RIGHT)
	assert_eq(PlayerMovement.resolve_facing_toward_aim(-4.01, RIGHT, 4.0), LEFT)


func test_the_dead_zone_comes_from_the_caller() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(10.0, LEFT, 20.0), LEFT, "Totzone 20")
	assert_eq(PlayerMovement.resolve_facing_toward_aim(10.0, LEFT, 0.0), RIGHT, "keine Totzone")


func test_a_dead_zone_of_zero_still_ignores_a_target_exactly_above() -> void:
	assert_eq(PlayerMovement.resolve_facing_toward_aim(0.0, LEFT, 0.0), LEFT)
