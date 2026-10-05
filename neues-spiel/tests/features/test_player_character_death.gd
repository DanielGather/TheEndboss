extends GutTest

# Portiert aus `WizardSprite.playDeath` und `resolveState` (TheIdle): Der Tod der Spielfigur spielt
# den Clip `death` (Wizard_Death.png, Bilder 1-4, 8 fps, einmal, bleibt auf dem letzten Bild
# liegen) und hat in der Animation Vorrang vor allem anderen (Priorität Tod, Zauber, Laufen,
# Stehen). Die Referenz hat dazu keinen Test, alle Tests sind neu. Die Entscheidung "welche
# Animation" steht in der Domain (`PlayerMovement.resolve_animation_state`, schon seit 7a mit
# `is_dead`); hier wird geprüft, dass die Szene sie verdrahtet: Eine tote Figur steht still, schaut
# in dieselbe Richtung weiter und wirft nicht mehr. Die Verzögerung des Ergebnis-Bildschirms
# (`death_result_delay_ms`) gehört dem Kampf (`BossEncounter`), nicht der Figur.

const PlayerCharacterScene = preload("res://src/features/player/player_character.tscn")
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)

var _player: PlayerCharacter


func before_each() -> void:
	_player = add_child_autofree(PlayerCharacterScene.instantiate()) as PlayerCharacter
	_player.place_at(Vector2(300.0, 400.0))


func _sprite() -> AnimatedSprite2D:
	return _player.get_node("%Sprite") as AnimatedSprite2D


func _step(delta_ms: float, movement_input: Vector2 = Vector2.ZERO) -> void:
	_player.advance(delta_ms, movement_input, 400.0, ARENA_SIZE)


func test_a_living_figure_is_not_dead() -> void:
	assert_false(_player.is_dead())


func test_dying_plays_the_death_clip_once() -> void:
	_player.play_death()

	assert_true(_player.is_dead())
	assert_eq(_player.get_animation_name(), &"death")
	assert_true(_sprite().is_playing())
	assert_false(
		_sprite().sprite_frames.get_animation_loop(&"death"), "bleibt auf dem letzten Bild"
	)


func test_the_death_clip_is_the_one_of_the_config() -> void:
	# Wizard_Death.png, Bilder 1-4, 8 fps (Referenz): vier Bilder, 500 ms.
	assert_eq(_sprite().sprite_frames.get_frame_count(&"death"), 4)
	assert_eq(_sprite().sprite_frames.get_animation_speed(&"death"), 8.0)


func test_dying_from_walking_switches_the_animation_at_once() -> void:
	_step(100.0, Vector2.RIGHT)
	assert_eq(_player.get_animation_name(), &"walk")

	_player.play_death()

	assert_eq(_player.get_animation_name(), &"death")


func test_dying_during_a_cast_wins_over_the_cast() -> void:
	_player.play_cast(100.0, func() -> void: pass)
	assert_eq(_player.get_animation_name(), &"cast")

	_player.play_death()
	_step(50.0)

	assert_eq(_player.get_animation_name(), &"death")


func test_dying_twice_does_not_restart_the_clip() -> void:
	_player.play_death()
	_sprite().set_frame_and_progress(2, 0.3)

	_player.play_death()

	assert_eq(_sprite().frame, 2)
	assert_almost_eq(_sprite().frame_progress, 0.3, 0.0001)


func test_a_dead_figure_does_not_move_even_with_input() -> void:
	_player.play_death()

	_step(1000.0, Vector2.RIGHT)

	assert_eq(_player.position, Vector2(300.0, 400.0))
	assert_eq(_player.get_animation_name(), &"death", "kein Wechsel zu walk")


func test_a_dead_figure_keeps_looking_the_way_it_was() -> void:
	_step(16.0, Vector2.LEFT)
	_player.play_death()

	_step(16.0, Vector2.RIGHT)

	assert_eq(_player.facing, PlayerMovement.Facing.LEFT)


func test_a_dead_figure_does_not_cast_and_does_not_release_a_shot() -> void:
	var released: Array[bool] = []
	_player.play_death()

	_player.play_cast(100.0, func() -> void: released.append(true))

	assert_eq(released.size(), 0)
	assert_eq(_player.get_animation_name(), &"death")


func test_a_shot_that_waited_for_its_release_frame_is_dropped_by_the_death() -> void:
	var synced := _player.config.duplicate() as WizardSpriteConfig
	synced.cast_sync_projectile_to_release_frame = true
	synced.cast_release_frame = 3
	_player.config = synced
	var released: Array[bool] = []
	_player.play_cast(100.0, func() -> void: released.append(true))

	_player.play_death()
	_step(1000.0)

	assert_eq(released.size(), 0, "der Tod nimmt den wartenden Schuss mit")


func test_the_position_and_the_hitbox_stay_where_the_figure_fell() -> void:
	_player.play_death()
	_step(500.0, Vector2.DOWN)

	assert_eq(_player.get_hitbox().center, Vector2(300.0, 400.0))
