extends GutTest

# Portiert aus `BossGame.updatePlayerMovement` und `WizardSprite.update` (TheIdle): Schritte der
# Spielfigur. Die Geschwindigkeit kommt vom Aufrufer (in der Arena aus `get_final_stats()`, Regel
# 9), die Arena-Grenzen aus der Domain. Die Referenz hat dazu keinen Test, alle Tests sind neu,
# Werte von Hand gerechnet. Die Szene selbst (Bild, Spiegeln, Hitbox): test_player_character.gd.

const PlayerCharacterScene = preload("res://src/features/player/player_character.tscn")
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)

var _player: PlayerCharacter


func before_each() -> void:
	_player = add_child_autofree(PlayerCharacterScene.instantiate()) as PlayerCharacter
	_player.place_at(Vector2(500.0, 500.0))


func test_a_step_moves_by_speed_times_time() -> void:
	# 400 px/s, 100 ms: 40 px nach rechts.
	_player.advance(100.0, Vector2(1.0, 0.0), 400.0, ARENA_SIZE)

	assert_almost_eq(_player.position.x, 540.0, 0.0001)
	assert_almost_eq(_player.position.y, 500.0, 0.0001)


func test_the_speed_is_the_one_the_caller_passes() -> void:
	_player.advance(100.0, Vector2(0.0, 1.0), 600.0, ARENA_SIZE)

	assert_almost_eq(_player.position.y, 560.0, 0.0001)


func test_a_diagonal_step_is_as_long_as_a_straight_one() -> void:
	_player.advance(100.0, Vector2(1.0, 1.0), 400.0, ARENA_SIZE)

	assert_almost_eq(_player.position.distance_to(Vector2(500.0, 500.0)), 40.0, 0.0001)


func test_no_input_means_no_step() -> void:
	_player.advance(100.0, Vector2.ZERO, 400.0, ARENA_SIZE)

	assert_eq(_player.position, Vector2(500.0, 500.0))


func test_the_right_edge_stops_the_figure_one_hitbox_radius_before_the_arena_ends() -> void:
	# Breite 1800 minus Radius 18 (6 px mal Skalierung 3) = 1782.
	_player.place_at(Vector2(1790.0, 500.0))

	_player.advance(1000.0, Vector2(1.0, 0.0), 400.0, ARENA_SIZE)

	assert_eq(_player.position, Vector2(1782.0, 500.0))


func test_the_top_left_corner_stops_the_figure_at_the_radius() -> void:
	_player.place_at(Vector2(20.0, 20.0))

	_player.advance(1000.0, Vector2(-1.0, -1.0), 400.0, ARENA_SIZE)

	assert_eq(_player.position, Vector2(18.0, 18.0))


func test_the_bottom_edge_stops_the_figure_one_radius_before_the_arena_ends() -> void:
	# Höhe 1013 minus 18 = 995.
	_player.place_at(Vector2(900.0, 990.0))

	_player.advance(1000.0, Vector2(0.0, 1.0), 400.0, ARENA_SIZE)

	assert_eq(_player.position, Vector2(900.0, 995.0))


func test_pressing_into_a_wall_still_plays_the_walk_clip() -> void:
	# Die Referenz zählt eine gehaltene Richtung als "läuft", auch wenn die Wand sie aufhält.
	_player.place_at(Vector2(1782.0, 500.0))

	_player.advance(16.0, Vector2(1.0, 0.0), 400.0, ARENA_SIZE)

	assert_eq(_player.get_animation_name(), &"walk")


func test_being_pushed_faster_than_the_threshold_counts_as_walking_without_input() -> void:
	# Etwas anderes (später Blink) setzt die Figur um 100 px in 100 ms: 1000 px/s, über den 5 der
	# Config.
	_player.position += Vector2(100.0, 0.0)

	_player.advance(100.0, Vector2.ZERO, 400.0, ARENA_SIZE)

	assert_eq(_player.get_animation_name(), &"walk")


func test_being_pushed_slower_than_the_threshold_stays_idle() -> void:
	# 0,4 px in 100 ms sind 4 px/s, unter den 5 der Config.
	_player.position += Vector2(0.4, 0.0)

	_player.advance(100.0, Vector2.ZERO, 400.0, ARENA_SIZE)

	assert_eq(_player.get_animation_name(), &"idle")


func test_placing_the_figure_is_not_a_movement() -> void:
	# `place_at` setzt die Figur neu (Start): Das ist kein Weg, die Figur steht.
	_player.place_at(Vector2(1200.0, 800.0))

	_player.advance(100.0, Vector2.ZERO, 400.0, ARENA_SIZE)

	assert_eq(_player.get_animation_name(), &"idle")
	assert_eq(_player.position, Vector2(1200.0, 800.0))


func test_a_frame_without_time_does_not_move_the_figure() -> void:
	_player.advance(0.0, Vector2(1.0, 0.0), 400.0, ARENA_SIZE)

	assert_eq(_player.position, Vector2(500.0, 500.0))
