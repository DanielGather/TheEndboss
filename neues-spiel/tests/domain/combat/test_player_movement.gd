extends GutTest

# Portiert aus playerMovement.ts (`normalizeMovementVector`, TheIdle, features/player/) und aus
# `WizardSprite.update`/`resolveState`/`BossGame.updatePlayerMovement` (Blickrichtung, Zustand
# der Animation, Schritt der Bewegung); die Referenz hat dazu keinen Test, alle Tests sind neu,
# Werte von Hand gerechnet. Abweichung: `resolveFacingDirection` (vier Richtungen, `diagonalFacing`)
# gehört zur alten Sprite-Schiene (`PlayerSprite.ts`, nicht portiert). Die Spielfigur hat nur zwei
# Blickrichtungen (rechts, gespiegelt links), die Regel ist die von `WizardSprite.update`: Nur die
# horizontale Achse ändert sie (siehe docs/migration/NOTES.md).
#
# Dieser Teil: Richtung (`normalize_movement_vector`) und Blickrichtung. Der Schritt der Bewegung
# steht in test_player_movement_step.gd, die Animation in test_player_movement_state.gd.

# normalize_movement_vector: Diagonal darf nicht schneller sein als geradeaus (PRD 3.1)


func test_no_input_gives_no_movement() -> void:
	assert_eq(PlayerMovement.normalize_movement_vector(Vector2.ZERO), Vector2.ZERO)


func test_a_single_axis_gives_a_unit_vector() -> void:
	assert_eq(PlayerMovement.normalize_movement_vector(Vector2(1.0, 0.0)), Vector2(1.0, 0.0))
	assert_eq(PlayerMovement.normalize_movement_vector(Vector2(0.0, -1.0)), Vector2(0.0, -1.0))
	assert_eq(PlayerMovement.normalize_movement_vector(Vector2(-1.0, 0.0)), Vector2(-1.0, 0.0))


func test_a_diagonal_has_length_one() -> void:
	# (1, 1) geteilt durch hypot(1, 1) = 1,41421: je 0,70711.
	var direction := PlayerMovement.normalize_movement_vector(Vector2(1.0, 1.0))

	assert_almost_eq(direction.x, 0.70711, 0.00001)
	assert_almost_eq(direction.y, 0.70711, 0.00001)
	assert_almost_eq(direction.length(), 1.0, 0.00001)


func test_the_signs_of_a_diagonal_are_kept() -> void:
	var direction := PlayerMovement.normalize_movement_vector(Vector2(-1.0, 1.0))

	assert_almost_eq(direction.x, -0.70711, 0.00001)
	assert_almost_eq(direction.y, 0.70711, 0.00001)


func test_a_vector_that_is_already_normalized_stays() -> void:
	# Input.get_vector liefert die Diagonale schon normalisiert; die Regel ändert dann nichts.
	var from_input := Vector2(0.70710678, 0.70710678)

	var direction := PlayerMovement.normalize_movement_vector(from_input)

	assert_almost_eq(direction.x, from_input.x, 0.00001)
	assert_almost_eq(direction.y, from_input.y, 0.00001)


func test_only_the_direction_counts_not_the_strength_of_the_input() -> void:
	# Die Referenz kennt nur Tasten (-1, 0, 1): Halbe Stärke gibt es dort nicht.
	assert_eq(PlayerMovement.normalize_movement_vector(Vector2(0.5, 0.0)), Vector2(1.0, 0.0))


# resolve_facing: nur die horizontale Achse ändert die Blickrichtung (WizardSprite.update)


func test_moving_right_faces_right_and_moving_left_faces_left() -> void:
	var facing_right := PlayerMovement.resolve_facing(Vector2(1.0, 0.0), PlayerMovement.Facing.LEFT)
	var facing_left := PlayerMovement.resolve_facing(
		Vector2(-1.0, 0.0), PlayerMovement.Facing.RIGHT
	)

	assert_eq(facing_right, PlayerMovement.Facing.RIGHT)
	assert_eq(facing_left, PlayerMovement.Facing.LEFT)


func test_standing_still_keeps_the_facing() -> void:
	for previous_facing: PlayerMovement.Facing in PlayerMovement.Facing.values():
		assert_eq(
			PlayerMovement.resolve_facing(Vector2.ZERO, previous_facing),
			previous_facing,
			"Blick %d" % previous_facing
		)


func test_moving_straight_up_or_down_keeps_the_facing() -> void:
	for previous_facing: PlayerMovement.Facing in PlayerMovement.Facing.values():
		assert_eq(
			PlayerMovement.resolve_facing(Vector2(0.0, -1.0), previous_facing), previous_facing
		)
		assert_eq(
			PlayerMovement.resolve_facing(Vector2(0.0, 1.0), previous_facing), previous_facing
		)


func test_a_diagonal_follows_its_horizontal_part() -> void:
	# `diagonalFacing: "horizontal"` der Referenz.
	assert_eq(
		PlayerMovement.resolve_facing(Vector2(-0.7, 0.7), PlayerMovement.Facing.RIGHT),
		PlayerMovement.Facing.LEFT
	)
	assert_eq(
		PlayerMovement.resolve_facing(Vector2(0.7, -0.7), PlayerMovement.Facing.LEFT),
		PlayerMovement.Facing.RIGHT
	)


func test_the_sign_of_a_facing_is_one_for_right_and_minus_one_for_left() -> void:
	# `facing: 1 | -1` der Referenz: Es spiegelt die Figur und den Mündungspunkt.
	assert_eq(PlayerMovement.get_facing_sign(PlayerMovement.Facing.RIGHT), 1.0)
	assert_eq(PlayerMovement.get_facing_sign(PlayerMovement.Facing.LEFT), -1.0)
