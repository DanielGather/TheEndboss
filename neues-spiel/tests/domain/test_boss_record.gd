extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 9): In TheIdle stehen Boss-Versuche und -Siege nicht im
# Spielstand, sondern in der Server-Tabelle `boss_encounter_results` (Insert-only). Hier hat
# `SaveData` je `boss_id` einen `BossRecord`; Profil und Account-Stats summieren daraus. Das
# Hochzählen nach einem Kampf kommt mit dem Boss-Kampf (Phase 7).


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
