extends GutTest

# Neu, ohne TS-Vorlage: Die Kampfdauer (nur die Zeit in `RUNNING`) ist die Bestzeit der Rangliste.

const VICTORY_DELAY_MS: float = 1000.0
const DEFEAT_DELAY_MS: float = 1200.0


func _new_encounter() -> BossEncounter:
	return BossEncounter.create(VICTORY_DELAY_MS, DEFEAT_DELAY_MS)


func _running_encounter() -> BossEncounter:
	var encounter := _new_encounter()
	encounter.start()
	return encounter


func test_a_new_encounter_has_no_fight_time() -> void:
	assert_eq(_new_encounter().get_fight_time_ms(), 0)


func test_a_ready_encounter_does_not_count_fight_time() -> void:
	var encounter := _new_encounter()

	encounter.advance_fight_time(16.0)

	assert_eq(encounter.get_fight_time_ms(), 0)


func test_a_running_encounter_adds_up_the_frames() -> void:
	var encounter := _running_encounter()

	encounter.advance_fight_time(16.0)
	encounter.advance_fight_time(17.0)

	assert_eq(encounter.get_fight_time_ms(), 33)


func test_the_fight_time_stops_with_the_decision() -> void:
	var encounter := _running_encounter()
	encounter.advance_fight_time(500.0)
	encounter.report_victory()

	encounter.advance_fight_time(16.0)
	encounter.advance(2000.0)
	encounter.advance_fight_time(16.0)

	assert_eq(encounter.get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(encounter.get_fight_time_ms(), 500)


func test_the_fight_time_stops_after_a_defeat_too() -> void:
	var encounter := _running_encounter()
	encounter.advance_fight_time(250.0)
	encounter.report_defeat()

	encounter.advance_fight_time(16.0)

	assert_eq(encounter.get_fight_time_ms(), 250)
