extends ArenaCombatTestCase

# Portiert aus `BossGame.tryBlink` und `updateInvulnerability` (TheIdle): Die Action `blink`
# (Leertaste) springt in die gehaltene Bewegungsrichtung um die Sprungweite der `BlinkConfig`,
# begrenzt auf die Arena (der Radius der Hitbox ist der Rand), startet die Abklingzeit und macht die
# Figur kurz unverwundbar; die Figur flackert währenddessen (jeder zweite Abschnitt von 100 ms
# abgeblendet auf 0,4). Ohne gehaltene Richtung geschieht nichts, auch keine Abklingzeit. Die
# Referenz hat dazu keinen Test, alle Tests sind neu; die Fähigkeit selbst (9 portierte Tests):
# tests/domain/combat/test_blink_ability.gd. Regel 9 für die Abklingzeit:
# test_boss_arena_stats_blink.gd.
#
# Erwartet wird von Hand gerechnet: Start (900, 893), Sprung 250, Hitbox-Radius 18 (also x von 18
# bis 1782 und y von 18 bis 995), Basis-Abklingzeit 5 s, Unverwundbarkeit 0,2 s. Die Deckkraft
# eines `Color` ist ein 32-Bit-Wert (0,4 wird 0,4000000059), deshalb mit Toleranz.

const ALPHA_TOLERANCE: float = 0.0001


func _blink_event() -> InputEventAction:
	var blink_event := InputEventAction.new()
	blink_event.action = &"blink"
	blink_event.pressed = true
	return blink_event


# Der Sprung


func test_blink_jumps_by_the_distance_in_the_held_direction() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(player_of(arena).position, Vector2(1150.0, 893.0))


func test_blink_works_in_every_direction() -> void:
	var arena := build_arena()
	Input.action_press(&"move_up")
	arena.try_blink()
	assert_eq(player_of(arena).position, Vector2(900.0, 643.0), "oben")
	Input.action_release(&"move_up")
	wait_for_the_blink_cooldown(arena)

	Input.action_press(&"move_left")
	arena.try_blink()
	assert_eq(player_of(arena).position, Vector2(650.0, 643.0), "links")


func test_a_diagonal_blink_is_not_longer_than_a_straight_one() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")
	Input.action_press(&"move_up")

	arena.try_blink()

	assert_almost_eq(player_of(arena).position.distance_to(PLAYER_START), 250.0, 0.01)


func test_only_the_direction_counts_not_the_strength_of_the_input() -> void:
	# Ein analoger Wert (Stick, Stärke 0,6) springt so weit wie die Taste: Die Richtung wird
	# normalisiert (`normalizeMovementVector` der Referenz, die nur Tasten kennt).
	var arena := build_arena()
	Input.action_press(&"move_right", 0.6)

	arena.try_blink()

	assert_almost_eq(player_of(arena).position.x, 1150.0, 0.01)


func test_blink_stops_one_hitbox_radius_before_the_wall() -> void:
	var arena := build_arena()
	player_of(arena).place_at(Vector2(1700.0, 500.0))
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(player_of(arena).position, Vector2(1782.0, 500.0))


func test_blink_stops_at_the_top_and_bottom_walls_too() -> void:
	var arena := build_arena()
	player_of(arena).place_at(Vector2(900.0, 100.0))
	Input.action_press(&"move_up")
	arena.try_blink()
	assert_eq(player_of(arena).position, Vector2(900.0, 18.0), "oben")
	Input.action_release(&"move_up")
	wait_for_the_blink_cooldown(arena)

	Input.action_press(&"move_down")
	arena.try_blink()
	assert_eq(player_of(arena).position, Vector2(900.0, 268.0), "unten, 250 weiter")


func test_without_a_held_direction_blink_does_nothing_and_costs_nothing() -> void:
	var arena := build_arena()

	arena.try_blink()

	assert_eq(player_of(arena).position, PLAYER_START)
	assert_true(arena.get_blink().is_ready())
	assert_false(arena.get_player_vitals().is_invulnerable())


func test_opposite_keys_cancel_each_other_and_do_not_blink() -> void:
	var arena := build_arena()
	Input.action_press(&"move_left")
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(player_of(arena).position, PLAYER_START)
	assert_true(arena.get_blink().is_ready())


# Die Action `blink`


func test_the_blink_action_triggers_the_jump() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena._unhandled_input(_blink_event())

	assert_eq(player_of(arena).position, Vector2(1150.0, 893.0))


func test_the_blink_action_does_not_close_the_arena() -> void:
	var arena := build_arena()
	watch_signals(arena)

	arena._unhandled_input(_blink_event())

	assert_signal_not_emitted(arena, "exit_requested")


# Die Abklingzeit


func test_blink_starts_its_cooldown_and_cannot_be_used_again_at_once() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")
	arena.try_blink()
	assert_false(arena.get_blink().is_ready())

	arena.try_blink()

	assert_eq(player_of(arena).position, Vector2(1150.0, 893.0), "der zweite Sprung blieb aus")


func test_blink_is_ready_again_after_the_base_cooldown() -> void:
	var arena := build_arena()
	Input.action_press(&"move_left")
	arena.try_blink()

	for second in 4:
		arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))
	assert_false(arena.get_blink().is_ready(), "4 s")
	arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))
	assert_true(arena.get_blink().is_ready(), "5 s")


func test_blink_cooldown_is_independent_of_the_fireball_cooldown() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")
	assert_false(weapon_of(arena).can_throw())

	Input.action_press(&"move_right")
	arena.try_blink()

	assert_eq(player_of(arena).position, Vector2(1150.0, 893.0))


# Unverwundbarkeit und Flackern


func test_blink_makes_the_figure_invulnerable_for_200_ms() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()
	assert_true(arena.get_player_vitals().is_invulnerable())
	assert_eq(arena.get_player_vitals().get_invulnerability_remaining_ms(), 200.0)

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))
	assert_true(arena.get_player_vitals().is_invulnerable(), "100 ms später")
	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))
	assert_false(arena.get_player_vitals().is_invulnerable(), "200 ms später")


func test_the_invulnerability_comes_from_the_blink_config() -> void:
	var longer := load("res://src/config/blink_config.tres").duplicate() as BlinkConfig
	longer.invulnerability_duration_s = 0.75
	var arena := build_arena(true, longer)
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(arena.get_player_vitals().get_invulnerability_remaining_ms(), 750.0)


func test_the_figure_flickers_during_the_invulnerability() -> void:
	# Rest 200 ms: Abschnitt 2 (gerade): abgeblendet auf 0,4; 100 ms: Abschnitt 1: voll; 50 ms:
	# Abschnitt 0: abgeblendet; danach wieder voll.
	var arena := build_arena()
	Input.action_press(&"move_right")
	arena.try_blink()
	arena.run_frame_with_aim(0.0, Vector2(100.0, 902.0))
	assert_almost_eq(player_of(arena).get_figure_alpha(), 0.4, ALPHA_TOLERANCE, "200 ms")

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))
	assert_eq(player_of(arena).get_figure_alpha(), 1.0, "100 ms")
	arena.run_frame_with_aim(0.05, Vector2(100.0, 902.0))
	assert_almost_eq(player_of(arena).get_figure_alpha(), 0.4, ALPHA_TOLERANCE, "50 ms")
	arena.run_frame_with_aim(0.05, Vector2(100.0, 902.0))
	assert_eq(player_of(arena).get_figure_alpha(), 1.0, "vorbei")


func test_the_flicker_alpha_comes_from_the_player_combat_config() -> void:
	var arena := build_arena()
	var other := arena.player_combat_config.duplicate() as PlayerCombatConfig
	other.invulnerability_flicker_alpha = 0.25
	arena.player_combat_config = other
	Input.action_press(&"move_right")
	arena.try_blink()

	# Rest 200 ms bei Periode 100: Abschnitt 2 (gerade): abgeblendet auf 0,25.
	arena.run_frame_with_aim(0.0, Vector2(100.0, 902.0))

	assert_almost_eq(player_of(arena).get_figure_alpha(), 0.25, ALPHA_TOLERANCE)


func test_the_flicker_period_comes_from_the_player_combat_config() -> void:
	# Rest 200 ms: Mit Periode 150 ist es Abschnitt 1 (ungerade): voll sichtbar; mit Periode 400
	# Abschnitt 0 (gerade): abgeblendet. Mit den 100 der echten Config wäre es abgeblendet.
	var arena := build_arena()
	var slow := arena.player_combat_config.duplicate() as PlayerCombatConfig
	slow.invulnerability_flicker_period_ms = 150.0
	arena.player_combat_config = slow
	Input.action_press(&"move_right")
	arena.try_blink()
	arena.run_frame_with_aim(0.0, Vector2(100.0, 902.0))
	assert_eq(player_of(arena).get_figure_alpha(), 1.0, "Periode 150")

	var slower := arena.player_combat_config.duplicate() as PlayerCombatConfig
	slower.invulnerability_flicker_period_ms = 400.0
	arena.player_combat_config = slower
	arena.run_frame_with_aim(0.0, Vector2(100.0, 902.0))
	assert_almost_eq(player_of(arena).get_figure_alpha(), 0.4, ALPHA_TOLERANCE, "Periode 400")


func test_a_figure_without_invulnerability_is_fully_visible() -> void:
	var arena := build_arena()

	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(player_of(arena).get_figure_alpha(), 1.0)


func test_after_a_blink_the_figure_counts_as_walking_for_a_frame() -> void:
	# Etwas hat die Figur geschoben (250 Einheiten in einem Frame): Über der Laufschwelle zählt sie
	# als laufend, auch ohne gehaltene Richtung (wie in der Referenz).
	var arena := build_arena()
	Input.action_press(&"move_right")
	arena.try_blink()
	Input.action_release(&"move_right")

	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(player_of(arena).get_animation_name(), &"walk")
