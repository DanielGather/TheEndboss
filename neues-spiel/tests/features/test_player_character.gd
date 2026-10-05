extends GutTest

# Portiert aus WizardSprite.ts und `BossGame.updatePlayerMovement` (TheIdle): die Szene der
# Spielfigur mit `AnimatedSprite2D` (Phase 7a: Idle und Walk; Zauber und Tod kommen in 7b und 7d).
# Die Referenz hat dazu keinen Test, alle Tests sind neu. Die Entscheidungen stehen in der Domain
# (`PlayerMovement`, `PlayerBody`, tests/domain/combat/); hier wird geprüft, dass die Szene sie
# richtig verdrahtet: Bild und Anker aus der Config, Spiegeln, Animationswechsel, Position nach
# einem Schritt, Hitbox und Mündungspunkt. Schritte und Arena-Rand: test_player_character_step.gd.

const PlayerCharacterScene = preload("res://src/features/player/player_character.tscn")

var _player: PlayerCharacter


func before_each() -> void:
	_player = add_child_autofree(PlayerCharacterScene.instantiate()) as PlayerCharacter


func _sprite() -> AnimatedSprite2D:
	return _player.get_node("%Sprite") as AnimatedSprite2D


func test_the_figure_starts_standing_and_looking_right() -> void:
	assert_eq(_player.get_animation_name(), &"idle")
	assert_eq(_player.facing, PlayerMovement.Facing.RIGHT)
	assert_true(_sprite().is_playing())


func test_the_sprite_has_the_four_animations_of_the_config() -> void:
	var sprite_frames := _sprite().sprite_frames

	for animation_name: StringName in [&"idle", &"walk", &"cast", &"death"]:
		assert_true(sprite_frames.has_animation(animation_name), String(animation_name))
	assert_eq(sprite_frames.get_frame_count(&"idle"), 6)
	assert_eq(sprite_frames.get_frame_count(&"walk"), 8)
	assert_eq(sprite_frames.get_frame_count(&"cast"), 5)
	assert_eq(sprite_frames.get_frame_count(&"death"), 4)


func test_the_sprite_is_scaled_and_sits_with_its_anchor_on_the_position() -> void:
	# Skalierung 3, Anker (50, 48): Das Bild ist um den Anker nach links oben verschoben, nicht
	# zentriert.
	assert_eq(_sprite().scale, Vector2(3.0, 3.0))
	assert_eq(_sprite().offset, Vector2(-50.0, -48.0))
	assert_false(_sprite().centered)


func test_looking_left_mirrors_the_sprite_around_the_anchor() -> void:
	_player.advance(16.0, Vector2(-1.0, 0.0), 400.0, Vector2(1800.0, 1013.0))

	assert_eq(_player.facing, PlayerMovement.Facing.LEFT)
	assert_eq(_sprite().scale, Vector2(-3.0, 3.0))
	assert_eq(_sprite().offset, Vector2(-50.0, -48.0))


func test_looking_right_again_unmirrors_the_sprite() -> void:
	_player.advance(16.0, Vector2(-1.0, 0.0), 400.0, Vector2(1800.0, 1013.0))
	_player.advance(16.0, Vector2(1.0, 0.0), 400.0, Vector2(1800.0, 1013.0))

	assert_eq(_sprite().scale, Vector2(3.0, 3.0))


func test_walking_plays_the_walk_clip_and_stopping_the_idle_clip() -> void:
	_player.advance(16.0, Vector2(1.0, 0.0), 400.0, Vector2(1800.0, 1013.0))
	assert_eq(_player.get_animation_name(), &"walk")

	_player.advance(16.0, Vector2.ZERO, 400.0, Vector2(1800.0, 1013.0))
	assert_eq(_player.get_animation_name(), &"idle")


func test_standing_still_keeps_the_mirroring() -> void:
	_player.advance(16.0, Vector2(-1.0, 0.0), 400.0, Vector2(1800.0, 1013.0))
	_player.advance(16.0, Vector2.ZERO, 400.0, Vector2(1800.0, 1013.0))

	assert_eq(_sprite().scale.x, -3.0)


func test_the_hitbox_is_a_circle_on_the_body_with_the_radius_of_the_config() -> void:
	_player.place_at(Vector2(300.0, 400.0))

	var hitbox := _player.get_hitbox()

	assert_eq(hitbox.center, Vector2(300.0, 400.0))
	assert_eq(hitbox.radius, 18.0)


func test_the_hitbox_does_not_depend_on_the_scale_of_the_sprite() -> void:
	# Hitbox und sichtbare Größe sind unabhängige Werte: Ein größeres Bild ändert den Kreis nicht.
	_sprite().scale = Vector2(6.0, 6.0)

	assert_eq(_player.get_hitbox().radius, 18.0)


func test_the_muzzle_is_at_the_staff_and_mirrors_with_the_facing() -> void:
	_player.place_at(Vector2(300.0, 400.0))
	assert_eq(_player.get_muzzle_position(), Vector2(372.0, 409.0))

	_player.advance(16.0, Vector2(-1.0, 0.0), 0.0, Vector2(1800.0, 1013.0))
	assert_eq(_player.get_muzzle_position(), Vector2(228.0, 409.0))


func test_the_figure_is_fully_visible_by_default() -> void:
	assert_eq(_player.get_figure_alpha(), 1.0)
	assert_eq(_sprite().modulate.a, 1.0)


func test_the_alpha_of_the_figure_dims_the_sprite() -> void:
	# Blink: Während der Unverwundbarkeit flackert die Figur (abgeblendet auf 0,4).
	_player.set_figure_alpha(0.4)

	# Die Deckkraft eines `Color` ist ein 32-Bit-Wert (0,4 wird 0,4000000059).
	assert_almost_eq(_player.get_figure_alpha(), 0.4, 0.0001)
	assert_almost_eq(_sprite().modulate.a, 0.4, 0.0001)


func test_the_alpha_dims_only_the_sprite_not_the_debug_markers() -> void:
	var overlay := _player.get_node("%DebugOverlay") as PlayerDebugOverlay

	_player.set_figure_alpha(0.4)

	assert_eq(overlay.modulate.a, 1.0)
	assert_eq(_player.modulate.a, 1.0)


func test_the_feet_are_below_the_body_center() -> void:
	_player.place_at(Vector2(300.0, 400.0))

	assert_eq(_player.get_foot_y(), 427.0)


func test_the_debug_markers_start_hidden_and_the_switch_shows_them() -> void:
	var overlay := _player.get_node("%DebugOverlay") as PlayerDebugOverlay
	assert_false(overlay.visible)
	assert_false(_player.is_debug_visible())

	_player.set_debug_visible(true)

	assert_true(overlay.visible)
	assert_true(_player.is_debug_visible())


func test_the_debug_markers_show_hitbox_and_muzzle_relative_to_the_body() -> void:
	var overlay := _player.get_node("%DebugOverlay") as PlayerDebugOverlay
	_player.place_at(Vector2(300.0, 400.0))
	_player.set_debug_visible(true)

	assert_eq(overlay.hitbox_center, Vector2.ZERO)
	assert_eq(overlay.hitbox_radius, 18.0)
	assert_eq(overlay.muzzle_position, Vector2(72.0, 9.0))


func test_the_debug_markers_follow_the_facing() -> void:
	var overlay := _player.get_node("%DebugOverlay") as PlayerDebugOverlay
	_player.set_debug_visible(true)

	_player.advance(16.0, Vector2(-1.0, 0.0), 0.0, Vector2(1800.0, 1013.0))

	assert_eq(overlay.muzzle_position, Vector2(-72.0, 9.0))


func test_the_debug_markers_draw_above_everything() -> void:
	var overlay := _player.get_node("%DebugOverlay") as PlayerDebugOverlay

	assert_eq(overlay.z_index, RenderingServer.CANVAS_ITEM_Z_MAX)
	assert_false(overlay.z_as_relative)
