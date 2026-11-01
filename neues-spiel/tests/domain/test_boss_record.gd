extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 9): In TheIdle stehen Boss-Versuche und -Siege nicht im
# Spielstand, sondern in der Server-Tabelle `boss_encounter_results` (Insert-only). Hier hat
# `SaveData` je `boss_id` einen `BossRecord`; Profil und Account-Stats summieren daraus. Das
# Hochzählen nach einem Kampf ist `add_result` (Phase 7d): jeder Kampf ist ein Versuch, ein Sieg
# zählt zusätzlich als Sieg. Ein `BossRecord` wird nie verändert, die Änderung ist ein neues Objekt.
# Die Bestzeit (Vorbereitung der Rangliste) hat ebenfalls keine TS-Vorlage.

const BUILD: String = "0.1.0"


func _won(attempts: int, wins: int, best_time_ms: int) -> BossRecord:
	return BossRecord.create(attempts, wins, best_time_ms, 1000, BUILD)


func test_a_record_keeps_attempts_and_wins() -> void:
	var record := _won(5, 2, 90000)

	assert_eq(record.attempts, 5)
	assert_eq(record.wins, 2)


func test_a_new_record_has_no_attempts_no_wins_and_no_best_time() -> void:
	var record := BossRecord.create_empty()

	assert_eq(record.attempts, 0)
	assert_eq(record.wins, 0)
	assert_eq(record.best_time_ms, -1)
	assert_eq(record.best_time_at_unix, 0)
	assert_eq(record.best_time_build, "")
	assert_false(record.has_best_time())


func test_a_record_may_have_won_every_attempt() -> void:
	var record := _won(3, 3, 90000)

	assert_eq(record.wins, record.attempts)
	assert_true(record.has_best_time())


# Ergebnis eines Kampfes


func test_a_victory_counts_as_an_attempt_and_a_win() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), true, 80000, 2000, BUILD)

	assert_eq(updated.attempts, 6)
	assert_eq(updated.wins, 3)


func test_a_defeat_counts_as_an_attempt_only() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), false, 30000, 2000, BUILD)

	assert_eq(updated.attempts, 6)
	assert_eq(updated.wins, 2)


func test_adding_a_result_leaves_the_old_record_unchanged() -> void:
	var record := _won(5, 2, 90000)

	var updated := BossRecord.add_result(record, true, 80000, 2000, BUILD)

	assert_ne(updated, record, "ein neues Objekt")
	assert_eq(record.attempts, 5)
	assert_eq(record.wins, 2)
	assert_eq(record.best_time_ms, 90000)


func test_the_first_result_of_a_new_record_is_one_attempt() -> void:
	var won := BossRecord.add_result(BossRecord.create_empty(), true, 70000, 2000, BUILD)
	var lost := BossRecord.add_result(BossRecord.create_empty(), false, 70000, 2000, BUILD)

	assert_eq([won.attempts, won.wins], [1, 1])
	assert_eq([lost.attempts, lost.wins], [1, 0])


# Bestzeit


func test_the_first_victory_sets_the_best_time_with_moment_and_build() -> void:
	var updated := BossRecord.add_result(BossRecord.create_empty(), true, 70000, 2000, "0.2.0")

	assert_eq(updated.best_time_ms, 70000)
	assert_eq(updated.best_time_at_unix, 2000)
	assert_eq(updated.best_time_build, "0.2.0")


func test_a_faster_victory_replaces_all_three_best_time_fields() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), true, 80000, 2000, "0.2.0")

	assert_eq(updated.best_time_ms, 80000)
	assert_eq(updated.best_time_at_unix, 2000)
	assert_eq(updated.best_time_build, "0.2.0")


func test_a_slower_victory_keeps_the_best_time() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), true, 95000, 2000, "0.2.0")

	assert_eq(updated.wins, 3)
	assert_eq(updated.best_time_ms, 90000)
	assert_eq(updated.best_time_at_unix, 1000)
	assert_eq(updated.best_time_build, BUILD)


func test_an_equally_fast_victory_keeps_the_older_best_time() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), true, 90000, 2000, "0.2.0")

	assert_eq(updated.best_time_at_unix, 1000)


func test_a_defeat_never_changes_the_best_time() -> void:
	var updated := BossRecord.add_result(_won(5, 2, 90000), false, 10000, 2000, "0.2.0")

	assert_eq(updated.best_time_ms, 90000)
	assert_eq(updated.best_time_at_unix, 1000)
	assert_eq(updated.best_time_build, BUILD)


func test_a_defeat_before_any_win_leaves_no_best_time() -> void:
	var updated := BossRecord.add_result(BossRecord.create_empty(), false, 10000, 2000, BUILD)

	assert_eq(updated.best_time_ms, -1)
	assert_eq(updated.best_time_build, "")


func test_a_victory_without_measured_time_still_has_a_positive_best_time() -> void:
	var updated := BossRecord.add_result(BossRecord.create_empty(), true, 0, 2000, BUILD)

	assert_eq(updated.best_time_ms, 1)


# Alle Bosse


func test_a_result_for_a_boss_without_a_record_creates_it() -> void:
	var records: Dictionary[String, BossRecord] = {}

	var updated := BossRecord.add_result_to_records(records, "warlock", true, 70000, 2000, BUILD)

	assert_eq(updated.keys(), ["warlock"])
	assert_eq([updated["warlock"].attempts, updated["warlock"].wins], [1, 1])
	assert_eq(updated["warlock"].best_time_ms, 70000)


func test_a_result_for_a_boss_with_a_record_adds_to_it() -> void:
	var records: Dictionary[String, BossRecord] = {"warlock": _won(5, 2, 90000)}

	var updated := BossRecord.add_result_to_records(records, "warlock", false, 1, 2000, BUILD)

	assert_eq([updated["warlock"].attempts, updated["warlock"].wins], [6, 2])


func test_a_result_leaves_the_records_of_other_bosses_as_they_are() -> void:
	var other_record := _won(3, 1, 90000)
	var records: Dictionary[String, BossRecord] = {
		"warlock": _won(5, 2, 90000), "other_boss": other_record
	}

	var updated := BossRecord.add_result_to_records(records, "warlock", true, 1000, 2000, BUILD)

	assert_same(updated["other_boss"], other_record)


func test_adding_a_result_to_the_records_does_not_change_the_given_records() -> void:
	var warlock_record := _won(5, 2, 90000)
	var records: Dictionary[String, BossRecord] = {"warlock": warlock_record}

	var updated := BossRecord.add_result_to_records(records, "warlock", true, 1000, 2000, BUILD)

	assert_ne(updated, records, "ein neues Dictionary")
	assert_same(records["warlock"], warlock_record)
	assert_eq(warlock_record.attempts, 5)


func test_a_run_of_results_keeps_wins_at_most_the_attempts() -> void:
	var record := BossRecord.create_empty()
	var results: Array[bool] = [true, false, false, true, true]

	for is_victory in results:
		record = BossRecord.add_result(record, is_victory, 50000, 2000, BUILD)

	assert_eq([record.attempts, record.wins], [5, 3])
