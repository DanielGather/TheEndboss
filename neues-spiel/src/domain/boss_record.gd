class_name BossRecord
extends RefCounted
## Versuche und Siege gegen einen Boss (Beschluss 9). In TheIdle stehen sie nicht im Spielstand,
## sondern in der Server-Tabelle `boss_encounter_results`; hier hat `SaveData` je `boss_id` einen
## `BossRecord`. Nach `create` wird das Objekt nie verändert.

## Wie oft der Kampf begonnen wurde. Nie negativ.
var attempts: int
## Wie oft er gewonnen wurde. Nie negativ und nie mehr als `attempts`.
var wins: int


static func create(attempt_count: int, win_count: int) -> BossRecord:
	assert(win_count >= 0, "Die Siege sind nie negativ: %d" % win_count)
	assert(
		attempt_count >= win_count,
		"Es gibt nie mehr Siege (%d) als Versuche (%d)." % [win_count, attempt_count]
	)
	var record := BossRecord.new()
	record.attempts = attempt_count
	record.wins = win_count
	return record


## Ein Boss, gegen den noch nie gekämpft wurde.
static func create_empty() -> BossRecord:
	return create(0, 0)


## Schreibt das Ergebnis eines Kampfes gut (`reportBossEncounterResult` in TheIdle): Jeder Kampf ist
## ein Versuch, ein Sieg zählt zusätzlich als Sieg. Gibt ein neues Objekt zurück.
static func add_result(record: BossRecord, is_victory: bool) -> BossRecord:
	return create(record.attempts + 1, record.wins + (1 if is_victory else 0))


## Schreibt das Ergebnis dieses Boss in die Zähler aller Bosse gut: Hat er noch keinen, beginnt er
## bei null. Gibt neue Zähler zurück (die Records der anderen Bosse sind dieselben Objekte), die
## übergebenen bleiben unverändert.
static func add_result_to_records(
	records: Dictionary[String, BossRecord], boss_id: String, is_victory: bool
) -> Dictionary[String, BossRecord]:
	var previous_record: BossRecord = records.get(boss_id, create_empty())
	var updated_records: Dictionary[String, BossRecord] = records.duplicate()
	updated_records[boss_id] = add_result(previous_record, is_victory)
	return updated_records
