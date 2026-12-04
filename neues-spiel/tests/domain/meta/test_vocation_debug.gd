extends GutTest

# Neu (PRD Berufungen und Passivbaum 6, Etappe 9): `VocationDebug.with_cleared_tier` schreibt einen
# Dev-Sieg in den Rekord eines Bosses: ein Versuch und ein Sieg mehr, die Bestzeit bleibt, die
# geschaffte Stufe steigt, sinkt aber nie. Die übergebenen Rekorde bleiben unverändert.


func test_a_boss_without_record_gets_one_victory_on_that_tier() -> void:
	var records: Dictionary[String, BossRecord] = {}

	var updated := VocationDebug.with_cleared_tier(records, "warlock", 2)

	var record := updated["warlock"]
	assert_eq([record.attempts, record.wins, record.highest_cleared_tier], [1, 1, 2])
	assert_false(record.has_best_time())
	assert_true(records.is_empty(), "das Original bleibt")


func test_the_best_time_stays_and_the_tier_never_drops() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(4, 2, 30000, 100, "0.1.7", 3)
	}

	var updated := VocationDebug.with_cleared_tier(records, "warlock", 1)

	var record := updated["warlock"]
	assert_eq([record.attempts, record.wins, record.highest_cleared_tier], [5, 3, 3])
	assert_eq([record.best_time_ms, record.best_time_build], [30000, "0.1.7"])
