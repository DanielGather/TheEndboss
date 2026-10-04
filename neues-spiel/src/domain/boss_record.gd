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
