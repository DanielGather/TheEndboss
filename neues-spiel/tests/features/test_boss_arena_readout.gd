extends ArenaCombatTestCase

# Neu, ohne TS-Vorlage: die Anzeige des Übungsziels in der Arena (Debug-Hilfe der Phase 7b, damit
# sich 7b ohne Boss prüfen lässt): oben links Leben des Ziels, Treffer und Krit, letzter und
# gesamter Schaden, die Abklingzeiten von Feuerball und Blink (mit der Verringerung aus den
# Endwerten) und das Leben der Spielfigur. Sie gibt es nur im Debug-Build, jeden Frame frisch.
# Die Zeilen selbst: test_practice_report.gd. Erwartet wird von Hand gerechnet: Basis-Charakterwerte
# (Schaden 1, Leben 100, keine Verringerung), Feuerball 0,5 s, Blink 5 s, mit 40 % Verringerung
# 0,3 s und 3 s. Ausrüstung trägt je einen gewürfelten Grundwert (`single_value`, Wurf 0, mal 1,5).

const TARGET_POINT: Vector2 = Vector2(900.0, 300.0)


func _lines_of(arena: BossArena) -> PackedStringArray:
	var label := arena.get_practice_readout().get_node("%Report") as Label
	return label.text.split("\n")


# Es gibt sie nur im Debug-Build


func test_the_readout_exists_in_a_debug_build() -> void:
	var arena := build_arena(true)

	assert_not_null(arena.get_practice_readout())


func test_there_is_no_readout_in_a_release_build() -> void:
	var arena := build_arena(false)

	assert_null(arena.get_practice_readout())


# Der Inhalt


func test_it_shows_seven_lines_from_the_first_frame_on() -> void:
	var arena := build_arena()

	var lines := _lines_of(arena)

	assert_eq(lines.size(), 7)
	assert_eq(lines[0], "Übungsziel: Leben 100 / 100, besiegt 0x")
	assert_eq(lines[1], "Treffer: 0 (Krit: 0), verfehlt: 0")
	assert_eq(lines[2], "Letzter Schaden: –")
	assert_eq(lines[3], "Gesamtschaden: 0")
	assert_eq(lines[4], "Feuerball: bereit (Abklingzeit 0,5 s)")
	assert_eq(lines[5], "Blink: bereit (Abklingzeit 5 s)")
	assert_eq(lines[6], "Spieler: Leben 100 / 100")


func test_a_hit_shows_in_the_counters_and_the_last_damage() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")

	run_until_resolved(arena, TARGET_POINT)
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)

	var lines := _lines_of(arena)
	assert_eq(lines[0], "Übungsziel: Leben 99 / 100, besiegt 0x")
	assert_eq(lines[1], "Treffer: 1 (Krit: 0), verfehlt: 0")
	assert_eq(lines[2], "Letzter Schaden: 1")
	assert_eq(lines[3], "Gesamtschaden: 1")


func test_a_crit_is_marked_in_the_last_damage() -> void:
	var arena := build_arena()
	weapon_of(arena).rng = seeded(28)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")

	run_until_resolved(arena, TARGET_POINT)
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)

	var lines := _lines_of(arena)
	assert_eq(lines[1], "Treffer: 1 (Krit: 1), verfehlt: 0")
	assert_eq(lines[2], "Letzter Schaden: 2 (Krit)")


func test_a_miss_is_counted() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_until_resolved(arena, Vector2(100.0, 902.0))
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(_lines_of(arena)[1], "Treffer: 0 (Krit: 0), verfehlt: 1")


func test_the_fireball_cooldown_shows_the_remaining_time_after_a_shot() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(_lines_of(arena)[4], "Feuerball: 0,5 s (Abklingzeit 0,5 s)")


func test_the_blink_cooldown_shows_the_remaining_time_after_a_blink() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")
	arena.try_blink()

	arena.run_frame_with_aim(0.0, Vector2(100.0, 902.0))

	assert_eq(_lines_of(arena)[5], "Blink: 5 s (Abklingzeit 5 s)")


func test_the_cooldowns_show_the_reduction_of_the_final_stats() -> void:
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var arena := build_arena()

	var lines := _lines_of(arena)

	assert_eq(lines[4], "Feuerball: bereit (Abklingzeit 0,3 s)")
	assert_eq(lines[5], "Blink: bereit (Abklingzeit 3 s)")


func test_equipment_that_adds_cooldown_reduction_shows_in_the_blink_line() -> void:
	# Warlock-Stiefel: Abklingzeitverringerung T2 = 0,04 * 1,5 = +6 %: 5 s * 0,94 = 4,7 s.
	start_game_with_active_item("warlock_boots", single_value(&"cooldown_reduction", 2))
	var arena := build_arena()

	assert_eq(_lines_of(arena)[5], "Blink: bereit (Abklingzeit 4,7 s)")


func test_the_damage_line_follows_the_attack_damage_of_the_equipment() -> void:
	# Beinschienen: Angriffsschaden T2 = 0,10 * 1,5 = +0,15: Der letzte Schaden ist 1,15.
	start_game_with_active_item("gear_legs", single_value(&"attack_damage", 2))
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")

	run_until_resolved(arena, TARGET_POINT)
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)

	assert_eq(_lines_of(arena)[2], "Letzter Schaden: 1,15")


func test_the_player_line_follows_the_life_of_the_figure() -> void:
	var arena := build_arena()
	arena.get_player_vitals().take_damage(30.0)

	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(_lines_of(arena)[6], "Spieler: Leben 70 / 100")


func test_the_player_line_follows_the_maximum_life_of_the_equipment() -> void:
	# Handschuhe: Leben T1 = 36 * 1,5 = +54 Leben.
	start_game_with_active_item("gear_hands", single_value(&"life", 1))
	var arena := build_arena()

	assert_eq(_lines_of(arena)[6], "Spieler: Leben 154 / 154")
