extends GutTest

# Neu, ohne TS-Vorlage (Phase 7d): In TheIdle steckt der Ablauf eines Kampfes in `BossGame.ts`
# (`ended`, `finish`, `beginDefeat`, `updateDefeatSequence`, `defeatDelayRemainingMs`) und in
# `BossArenaScreen.tsx` (`ArenaPhase`: idle, running, result), vermischt mit Pixi-Objekten. Hier ist
# der Ablauf ein Zustand der Domain (Regel 5): bereit, läuft, Sieg oder Niederlage (der Kampf ist
# entschieden, die Ergebnis-Anzeige wartet noch auf die Animation), Ergebnis. Die Szene führt aus.
#
# Der Ergebnis-Bildschirm erscheint erst nach der Verzögerung der Entscheidung (Niederlage:
# `death.delayResultScreenMs` der Referenz, 1200 ms; Sieg: Zeit für den Tod des Boss). Das Ergebnis
# wird nur über `advance` erreicht, und `advance` meldet es genau einmal: Darauf bucht die Szene.
# Zahlen der Tests: Verzögerung Sieg 1000 ms, Niederlage 1200 ms.

const VICTORY_DELAY_MS: float = 1000.0
const DEFEAT_DELAY_MS: float = 1200.0


func _new_encounter() -> BossEncounter:
	return BossEncounter.create(VICTORY_DELAY_MS, DEFEAT_DELAY_MS)


func _running_encounter() -> BossEncounter:
	var encounter := _new_encounter()
	encounter.start()
	return encounter


# Bereit und läuft


func test_a_new_encounter_is_ready_and_has_no_ending() -> void:
	var encounter := _new_encounter()

	assert_eq(encounter.get_phase(), BossEncounter.Phase.READY)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.NONE)


func test_starting_makes_the_encounter_run() -> void:
	var encounter := _new_encounter()

	var started := encounter.start()

	assert_true(started)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RUNNING)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.NONE)


func test_starting_twice_changes_nothing() -> void:
	var encounter := _running_encounter()

	var started_again := encounter.start()

	assert_false(started_again)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RUNNING)


func test_an_encounter_that_has_not_started_cannot_be_decided() -> void:
	var for_victory := _new_encounter()
	var for_defeat := _new_encounter()

	var won := for_victory.report_victory()
	var lost := for_defeat.report_defeat()

	assert_false(won)
	assert_false(lost)
	assert_eq(for_victory.get_phase(), BossEncounter.Phase.READY)
	assert_eq(for_defeat.get_phase(), BossEncounter.Phase.READY)
	assert_eq(for_victory.get_ending(), BossEncounter.Ending.NONE)


func test_time_before_the_decision_does_not_end_the_encounter() -> void:
	var ready := _new_encounter()
	var running := _running_encounter()

	var ready_ended := ready.advance(100000.0)
	var running_ended := running.advance(100000.0)

	assert_false(ready_ended)
	assert_false(running_ended)
	assert_eq(ready.get_phase(), BossEncounter.Phase.READY)
	assert_eq(running.get_phase(), BossEncounter.Phase.RUNNING)


# Sieg und Niederlage


func test_the_defeat_of_the_boss_is_a_victory() -> void:
	var encounter := _running_encounter()

	var accepted := encounter.report_victory()

	assert_true(accepted)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.VICTORY)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.VICTORY)


func test_the_death_of_the_player_is_a_defeat() -> void:
	var encounter := _running_encounter()

	var accepted := encounter.report_defeat()

	assert_true(accepted)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.DEFEAT)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.DEFEAT)


func test_the_first_decision_stands_a_victory_is_not_turned_into_a_defeat() -> void:
	var encounter := _running_encounter()
	encounter.report_victory()

	var accepted := encounter.report_defeat()

	assert_false(accepted)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.VICTORY)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.VICTORY)


func test_the_first_decision_stands_a_defeat_is_not_turned_into_a_victory() -> void:
	var encounter := _running_encounter()
	encounter.report_defeat()

	var accepted := encounter.report_victory()

	assert_false(accepted)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.DEFEAT)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.DEFEAT)


func test_the_same_decision_twice_is_accepted_once_and_does_not_restart_the_delay() -> void:
	var encounter := _running_encounter()
	encounter.report_defeat()
	encounter.advance(500.0)

	var accepted_again := encounter.report_defeat()

	assert_false(accepted_again)
	assert_eq(encounter.get_result_delay_remaining_ms(), 700.0)


func test_a_decided_encounter_cannot_be_started_again() -> void:
	var encounter := _running_encounter()
	encounter.report_victory()

	assert_false(encounter.start())
	assert_eq(encounter.get_phase(), BossEncounter.Phase.VICTORY)


# Ergebnis nach der Verzögerung


func test_a_victory_shows_the_result_after_its_delay() -> void:
	var encounter := _running_encounter()
	encounter.report_victory()

	var early := encounter.advance(400.0)
	assert_false(early)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.VICTORY)

	var due := encounter.advance(600.0)
	assert_true(due)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.VICTORY)


func test_a_defeat_shows_the_result_after_its_own_delay() -> void:
	var encounter := _running_encounter()
	encounter.report_defeat()

	var after_victory_delay := encounter.advance(VICTORY_DELAY_MS)
	assert_false(after_victory_delay, "1000 ms reichen für die Niederlage nicht (1200 ms)")
	assert_eq(encounter.get_phase(), BossEncounter.Phase.DEFEAT)

	var due := encounter.advance(200.0)
	assert_true(due)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.DEFEAT)


func test_the_remaining_delay_counts_down_with_the_time() -> void:
	var encounter := _running_encounter()
	encounter.report_defeat()
	assert_eq(encounter.get_result_delay_remaining_ms(), 1200.0)

	encounter.advance(300.0)
	assert_eq(encounter.get_result_delay_remaining_ms(), 900.0)

	encounter.advance(300.0)
	assert_eq(encounter.get_result_delay_remaining_ms(), 600.0)


func test_a_remainder_below_one_millisecond_still_waits() -> void:
	# Ein Frame hat gebrochene Millisekunden (16,6 ms): Auch ein Rest von 0,5 ms ist noch Zeit.
	var encounter := _running_encounter()
	encounter.report_victory()

	var early := encounter.advance(999.5)
	assert_false(early)
	assert_eq(encounter.get_result_delay_remaining_ms(), 0.5)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.VICTORY)

	var due := encounter.advance(0.5)
	assert_true(due)


func test_a_long_frame_reaches_the_result_and_the_remaining_delay_stops_at_zero() -> void:
	var encounter := _running_encounter()
	encounter.report_victory()

	var due := encounter.advance(5000.0)

	assert_true(due)
	assert_eq(encounter.get_result_delay_remaining_ms(), 0.0)


func test_the_result_is_reported_exactly_once() -> void:
	var encounter := _running_encounter()
	encounter.report_defeat()
	var first := encounter.advance(DEFEAT_DELAY_MS)

	var second := encounter.advance(DEFEAT_DELAY_MS)

	assert_true(first)
	assert_false(second, "darauf bucht die Szene, es darf nur einmal kommen")
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)


func test_without_a_delay_the_result_comes_with_the_next_advance() -> void:
	var encounter := BossEncounter.create(0.0, 0.0)
	encounter.start()
	encounter.report_defeat()
	assert_eq(encounter.get_phase(), BossEncounter.Phase.DEFEAT, "erst entschieden")

	var due := encounter.advance(0.0)

	assert_true(due)
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)


func test_nothing_is_decided_again_after_the_result() -> void:
	var encounter := _running_encounter()
	encounter.report_victory()
	encounter.advance(VICTORY_DELAY_MS)

	assert_false(encounter.report_defeat())
	assert_false(encounter.report_victory())
	assert_false(encounter.start())
	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(encounter.get_ending(), BossEncounter.Ending.VICTORY)
