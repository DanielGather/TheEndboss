extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 9): In TheIdle stehen Boss-Versuche und -Siege nicht im
# Spielstand, sondern in der Server-Tabelle `boss_encounter_results` (Insert-only). Hier hat
# `SaveData` je `boss_id` einen `BossRecord`; Profil und Account-Stats summieren daraus. Das
# Hochzählen nach einem Kampf ist `add_result` (Phase 7d): jeder Kampf ist ein Versuch, ein Sieg
# zählt zusätzlich als Sieg. Ein `BossRecord` wird nie verändert, die Änderung ist ein neues Objekt.


func test_a_record_keeps_attempts_and_wins() -> void:
	var record := BossRecord.create(5, 2)

	assert_eq(record.attempts, 5)
	assert_eq(record.wins, 2)


func test_a_new_record_has_no_attempts_and_no_wins() -> void:
	var record := BossRecord.create_empty()

	assert_eq(record.attempts, 0)
	assert_eq(record.wins, 0)


func test_a_record_may_have_won_every_attempt() -> void:
	var record := BossRecord.create(3, 3)

	assert_eq(record.wins, record.attempts)


# Ergebnis eines Kampfes


func test_a_victory_counts_as_an_attempt_and_a_win() -> void:
	var record := BossRecord.create(5, 2)

	var updated := BossRecord.add_result(record, true)

	assert_eq(updated.attempts, 6)
	assert_eq(updated.wins, 3)


func test_a_defeat_counts_as_an_attempt_only() -> void:
	var record := BossRecord.create(5, 2)

	var updated := BossRecord.add_result(record, false)

	assert_eq(updated.attempts, 6)
	assert_eq(updated.wins, 2)


func test_adding_a_result_leaves_the_old_record_unchanged() -> void:
	var record := BossRecord.create(5, 2)

	var updated := BossRecord.add_result(record, true)

	assert_ne(updated, record, "ein neues Objekt")
	assert_eq(record.attempts, 5)
	assert_eq(record.wins, 2)


func test_the_first_result_of_a_new_record_is_one_attempt() -> void:
	var won := BossRecord.add_result(BossRecord.create_empty(), true)
	var lost := BossRecord.add_result(BossRecord.create_empty(), false)

	assert_eq([won.attempts, won.wins], [1, 1])
	assert_eq([lost.attempts, lost.wins], [1, 0])


func test_a_result_for_a_boss_without_a_record_creates_it() -> void:
	var records: Dictionary[String, BossRecord] = {}

	var updated := BossRecord.add_result_to_records(records, "warlock", true)

	assert_eq(updated.keys(), ["warlock"])
	assert_eq([updated["warlock"].attempts, updated["warlock"].wins], [1, 1])


func test_a_result_for_a_boss_with_a_record_adds_to_it() -> void:
	var records: Dictionary[String, BossRecord] = {"warlock": BossRecord.create(5, 2)}

	var updated := BossRecord.add_result_to_records(records, "warlock", false)

	assert_eq([updated["warlock"].attempts, updated["warlock"].wins], [6, 2])


func test_a_result_leaves_the_records_of_other_bosses_as_they_are() -> void:
	var other_record := BossRecord.create(3, 1)
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2), "other_boss": other_record
	}

	var updated := BossRecord.add_result_to_records(records, "warlock", true)

	assert_same(updated["other_boss"], other_record)


func test_adding_a_result_to_the_records_does_not_change_the_given_records() -> void:
	var warlock_record := BossRecord.create(5, 2)
	var records: Dictionary[String, BossRecord] = {"warlock": warlock_record}

	var updated := BossRecord.add_result_to_records(records, "warlock", true)

	assert_ne(updated, records, "ein neues Dictionary")
	assert_same(records["warlock"], warlock_record)
	assert_eq(warlock_record.attempts, 5)


func test_a_run_of_results_keeps_wins_at_most_the_attempts() -> void:
	var record := BossRecord.create_empty()
	var results: Array[bool] = [true, false, false, true, true]

	for is_victory in results:
		record = BossRecord.add_result(record, is_victory)

	assert_eq([record.attempts, record.wins], [5, 3])
