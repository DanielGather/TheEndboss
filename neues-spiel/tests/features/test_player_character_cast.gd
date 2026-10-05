extends GutTest

# Portiert aus `WizardSprite.playCast`, `update` und `releasePendingIfDue` (TheIdle): die
# Cast-Animation der Spielfigur beim Schuss. Die Referenz hat dazu keinen Test, alle Tests sind
# neu. Der Clip hat 5 Bilder bei 16 fps und dauert 312,5 ms; `cast_release_frame` ist 1 und
# `cast_sync_projectile_to_release_frame` aus (der Feuerball erscheint sofort). Die Entscheidungen
# (Blick zum Ziel, Dauer, Release-Bild) stehen in der Domain (tests/domain/combat/); hier wird
# geprüft, dass die Szene sie verdrahtet. Erwartet wird von Hand gerechnet: Körpermitte (300, 400),
# Mündungspunkt 72 / 9 vom Körper (Skalierung 3), Totzone 4.

const PlayerCharacterScene = preload("res://src/features/player/player_character.tscn")
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)

var _player: PlayerCharacter


func before_each() -> void:
	_player = add_child_autofree(PlayerCharacterScene.instantiate()) as PlayerCharacter
	_player.place_at(Vector2(300.0, 400.0))


func _sprite() -> AnimatedSprite2D:
	return _player.get_node("%Sprite") as AnimatedSprite2D


## Eine Release-Funktion, die in `calls` mitschreibt, wo die Stabspitze beim Release war.
func _recording_release(calls: Array[Vector2]) -> Callable:
	return func() -> void: calls.append(_player.get_muzzle_position())


func _synced_config(release_frame: int) -> WizardSpriteConfig:
	var synced := _player.config.duplicate() as WizardSpriteConfig
	synced.cast_sync_projectile_to_release_frame = true
	synced.cast_release_frame = release_frame
	return synced


func _step(delta_ms: float, movement_input: Vector2 = Vector2.ZERO) -> void:
	_player.advance(delta_ms, movement_input, 400.0, ARENA_SIZE)


# Die Animation


func test_a_cast_plays_the_cast_clip() -> void:
	_player.play_cast(100.0, func() -> void: pass)

	assert_eq(_player.get_animation_name(), &"cast")
	assert_true(_sprite().is_playing())
	assert_false(_sprite().sprite_frames.get_animation_loop(&"cast"))


func test_a_cast_starts_again_from_the_first_frame_even_when_one_is_running() -> void:
	_player.play_cast(100.0, func() -> void: pass)
	_sprite().set_frame_and_progress(3, 0.4)

	_player.play_cast(100.0, func() -> void: pass)

	assert_eq(_sprite().frame, 0)
	assert_eq(_sprite().frame_progress, 0.0)


func test_the_cast_wins_over_walking_until_its_clip_is_over() -> void:
	# 5 Bilder bei 16 fps: 312,5 ms. Laufen allein würde `walk` zeigen.
	_player.play_cast(100.0, func() -> void: pass)

	_step(100.0, Vector2.RIGHT)
	assert_eq(_player.get_animation_name(), &"cast")
	_step(212.4, Vector2.RIGHT)
	assert_eq(_player.get_animation_name(), &"cast", "312,4 ms")
	_step(0.2, Vector2.RIGHT)
	assert_eq(_player.get_animation_name(), &"walk", "312,6 ms")


func test_after_the_cast_the_figure_stands_when_nothing_is_held() -> void:
	_player.play_cast(100.0, func() -> void: pass)

	_step(400.0)

	assert_eq(_player.get_animation_name(), &"idle")


func test_a_second_cast_restarts_the_duration() -> void:
	_player.play_cast(100.0, func() -> void: pass)
	_step(200.0)

	_player.play_cast(100.0, func() -> void: pass)
	_step(200.0)

	assert_eq(_player.get_animation_name(), &"cast", "400 ms seit dem ersten, 200 seit dem zweiten")


# Blick zum Ziel


func test_the_figure_turns_toward_the_target() -> void:
	_player.play_cast(-100.0, func() -> void: pass)

	assert_eq(_player.facing, PlayerMovement.Facing.LEFT)
	assert_eq(_sprite().scale, Vector2(-3.0, 3.0))
	assert_eq(_player.get_muzzle_position(), Vector2(228.0, 409.0))


func test_a_target_inside_the_dead_zone_keeps_the_facing() -> void:
	_player.play_cast(3.9, func() -> void: pass)
	assert_eq(_player.facing, PlayerMovement.Facing.RIGHT)

	_player.play_cast(-100.0, func() -> void: pass)
	_player.play_cast(-3.9, func() -> void: pass)
	assert_eq(_player.facing, PlayerMovement.Facing.LEFT)


func test_the_dead_zone_comes_from_the_config() -> void:
	var wide_zone := _player.config.duplicate() as WizardSpriteConfig
	wide_zone.facing_deadzone_px = 200.0
	_player.config = wide_zone

	_player.play_cast(-100.0, func() -> void: pass)

	assert_eq(_player.facing, PlayerMovement.Facing.RIGHT)


func test_walking_afterwards_turns_the_figure_toward_the_walking_direction() -> void:
	# Wie in der Referenz (`update`): Die Bewegung setzt den Blick, auch mitten im Cast.
	_player.play_cast(100.0, func() -> void: pass)

	_step(16.0, Vector2.LEFT)

	assert_eq(_player.facing, PlayerMovement.Facing.LEFT)


# Release: wann der Feuerball erscheint


func test_by_default_the_shot_is_released_at_once() -> void:
	var calls: Array[Vector2] = []

	_player.play_cast(100.0, _recording_release(calls))

	assert_eq(calls.size(), 1)


func test_the_muzzle_at_the_release_already_follows_the_new_facing() -> void:
	# Die Stabspitze zählt wie beim Abschuss: Zielt der Befehl nach links, startet er links.
	var calls: Array[Vector2] = []

	_player.play_cast(-100.0, _recording_release(calls))

	assert_eq(calls, [Vector2(228.0, 409.0)] as Array[Vector2])


func test_a_synced_shot_waits_for_the_release_frame() -> void:
	# Release-Bild 3 ist Index 2 und beginnt bei 125 ms.
	_player.config = _synced_config(3)
	var calls: Array[Vector2] = []

	_player.play_cast(100.0, _recording_release(calls))
	assert_eq(calls.size(), 0, "nicht sofort")
	_step(100.0)
	assert_eq(calls.size(), 0, "100 ms")
	_step(25.0)
	assert_eq(calls.size(), 1, "125 ms")
	_step(200.0)
	assert_eq(calls.size(), 1, "nur einmal")


func test_a_synced_shot_with_release_frame_1_comes_with_the_first_step() -> void:
	_player.config = _synced_config(1)
	var calls: Array[Vector2] = []

	_player.play_cast(100.0, _recording_release(calls))
	assert_eq(calls.size(), 0)
	_step(0.0)

	assert_eq(calls.size(), 1)


func test_a_new_cast_releases_a_pending_shot_first() -> void:
	# Ein noch wartender Schuss darf nicht verloren gehen.
	_player.config = _synced_config(5)
	var first_calls: Array[Vector2] = []
	var second_calls: Array[Vector2] = []

	_player.play_cast(100.0, _recording_release(first_calls))
	_step(50.0)
	_player.play_cast(100.0, _recording_release(second_calls))

	assert_eq(first_calls.size(), 1, "der erste kam mit dem zweiten Befehl")
	assert_eq(second_calls.size(), 0, "der zweite wartet")


func test_a_cast_without_a_release_function_only_plays_the_animation() -> void:
	_player.play_cast(100.0, Callable())
	_player.config = _synced_config(1)
	_player.play_cast(100.0, Callable())
	_step(16.0)

	assert_eq(_player.get_animation_name(), &"cast")
