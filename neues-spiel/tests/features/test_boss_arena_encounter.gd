extends ArenaCombatTestCase

# Portiert aus `BossGame.update`, `applyDamageToPlayer`, `applyDamageToBoss`, `beginDefeat` und
# `finish` (BossGame.ts, TheIdle): Der Kampf der Arena folgt der Zustandsfolge von `BossEncounter`
# (bereit, läuft, Sieg oder Niederlage, Ergebnis). Der Boss mit 0 Leben ist der Sieg, die Spielfigur
# mit 0 Leben die Niederlage; entschieden wird am Ende des Frames, ein Sieg im selben Frame
# schlägt eine Niederlage (in der Referenz beendet `finish("victory")` den Kampf auch nach
# `beginDefeat`). Mit der Entscheidung ist der Kampf vorbei (keine Eingabe mehr), nur der
# Ergebnis-Bildschirm wartet auf die Animation. Die Referenz hat dazu keinen Test, alle Tests sind
# neu. Zahlen: ein Frame 16 ms, Wartezeit nach dem Tod der Figur 1200 ms (die Entscheidung selbst
# zählt nicht: Nach 75 weiteren Frames ist das Ergebnis da), nach dem Sieg ebenfalls 1200 ms.
# Ablauf nach der Entscheidung (Boss, Feuerbälle, Einfrieren): test_boss_arena_aftermath.gd.

const FRAMES_OF_THE_DELAY: int = 75
const AIM: Vector2 = Vector2(900.0, 300.0)


func before_each() -> void:
	super.before_each()
	start_a_new_game()


func _phase_of(arena: BossArena) -> BossEncounter.Phase:
	return arena.get_encounter().get_phase()


# Bereit und läuft


func test_the_fight_runs_as_soon_as_the_arena_is_open() -> void:
	var arena := build_arena_with_boss()

	assert_eq(_phase_of(arena), BossEncounter.Phase.RUNNING)
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.NONE)


func test_a_fight_without_a_decision_keeps_running() -> void:
	var arena := build_arena_with_boss()

	run_frames(arena, 200, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.RUNNING)


func test_an_arena_without_a_boss_has_a_fight_too_and_it_runs_on() -> void:
	var arena := build_arena()

	run_frames(arena, 50, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.RUNNING)


# Sieg


func test_a_defeated_boss_is_the_victory_at_the_end_of_the_frame() -> void:
	var arena := build_arena_with_boss()
	defeat_the_boss(arena)
	assert_eq(
		_phase_of(arena), BossEncounter.Phase.RUNNING, "noch nicht: erst der Frame entscheidet"
	)

	run_frames(arena, 1, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.VICTORY)
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)


func test_a_lethal_fireball_hit_is_the_victory() -> void:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.max_hp = 1.0
	var arena := build_arena_with_boss(gameplay)
	player_of(arena).place_at(Vector2(900.0, 893.0))
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 506.0))
	Input.action_release(&"fire")

	run_frames(arena, 120, Vector2(900.0, 506.0))

	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)


# Niederlage


func test_a_player_without_life_is_the_defeat_at_the_end_of_the_frame() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.DEFEAT)
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.DEFEAT)


func test_the_defeat_plays_the_death_animation_of_the_player() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	assert_false(player_of(arena).is_dead())

	run_frames(arena, 1, AIM)

	assert_true(player_of(arena).is_dead())
	assert_eq(player_of(arena).get_animation_name(), &"death")


func test_the_life_the_boss_takes_is_the_defeat() -> void:
	# Kontakt und Geschoss bis zum Tod: Der Boss berührt die Figur (10 Schaden je Sekunde).
	var arena := build_arena_with_boss()
	arena.get_player_vitals().take_damage(95.0)
	player_of(arena).place_at(Vector2(900.0, 546.5))

	run_frames(arena, 5, AIM)

	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.DEFEAT)
	assert_eq(arena.get_player_vitals().hp, 0.0)


func test_the_flicker_of_the_invulnerability_ends_with_the_death() -> void:
	# Die Unverwundbarkeit lässt die Figur flackern (nach dem Tick des Frames noch 884 ms: der
	# 8. Abschnitt, gerade, also abgeblendet); in der Todesanimation ist sie voll sichtbar.
	var arena := build_arena_with_boss()
	arena.get_player_vitals().grant_invulnerability(900.0)
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_eq(player_of(arena).get_figure_alpha(), 1.0)
	assert_true(player_of(arena).is_dead())


# Sieg und Niederlage im selben Frame


func test_a_victory_in_the_same_frame_beats_the_defeat() -> void:
	var arena := build_arena_with_boss()
	defeat_the_boss(arena)
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)
	assert_false(player_of(arena).is_dead(), "der Sieger fällt nicht um")


# Nach der Entscheidung ist die Eingabe gesperrt


func test_a_player_without_life_does_not_fire_in_the_frame_of_the_death() -> void:
	# Das Leben ist schon 0, als der Frame beginnt: Der Schuss kommt nicht mehr (die Referenz sperrt
	# `tryFireAtAim` mit dem Beginn der Niederlage).
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	Input.action_press(&"fire")

	run_frames(arena, 3, AIM)

	assert_eq(weapon_of(arena).get_projectiles().size(), 0)


func test_after_the_defeat_the_player_does_not_fire() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 1, AIM)
	Input.action_press(&"fire")

	run_frames(arena, 10, AIM)

	assert_eq(weapon_of(arena).get_projectiles().size(), 0)
	assert_eq(arena.get_damage_dealt(), 0.0)


func test_after_the_victory_the_player_does_not_fire() -> void:
	var arena := build_arena_with_boss()
	defeat_the_boss(arena)
	run_frames(arena, 1, AIM)
	Input.action_press(&"fire")

	run_frames(arena, 5, AIM)

	assert_eq(weapon_of(arena).get_projectiles().size(), 0)


func test_after_the_defeat_the_player_does_not_walk() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 1, AIM)
	var position_of_the_fall := player_of(arena).position
	Input.action_press(&"move_left")

	run_frames(arena, 20, AIM)

	assert_eq(player_of(arena).position, position_of_the_fall)


func test_after_the_victory_the_player_does_not_walk() -> void:
	var arena := build_arena_with_boss()
	defeat_the_boss(arena)
	run_frames(arena, 1, AIM)
	var position_at_the_end := player_of(arena).position
	Input.action_press(&"move_left")

	run_frames(arena, 20, AIM)

	assert_eq(player_of(arena).position, position_at_the_end)


func test_after_the_decision_blink_does_nothing() -> void:
	var arena := build_arena_with_boss()
	defeat_the_boss(arena)
	run_frames(arena, 1, AIM)
	var position_at_the_end := player_of(arena).position
	Input.action_press(&"move_left")

	arena.try_blink()

	assert_eq(player_of(arena).position, position_at_the_end)
	assert_true(arena.get_blink().is_ready(), "kein Blink, keine Abklingzeit")


func test_after_the_decision_the_aim_cursor_gives_the_mouse_back() -> void:
	var arena := build_arena_with_boss()
	assert_eq(fake_cursor.show_count, 0)

	kill_the_player(arena)
	run_frames(arena, 1, AIM)

	assert_eq(fake_cursor.show_count, 1)
	assert_false(cursor_of(arena).visible)
