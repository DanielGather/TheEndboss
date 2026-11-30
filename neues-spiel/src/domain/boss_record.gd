class_name BossRecord
extends RefCounted
## Versuche und Siege gegen einen Boss (Beschluss 9). In TheIdle stehen sie nicht im Spielstand,
## sondern in der Server-Tabelle `boss_encounter_results`; hier hat `SaveData` je `boss_id` einen
## `BossRecord`. Dazu kommt die Bestzeit (neu gegenüber TheIdle, Vorbereitung der Rangliste). Nach
## `create` wird das Objekt nie verändert.

## `best_time_ms` eines Bosses ohne Sieg.
const NO_BEST_TIME_MS: int = -1

## Wie oft der Kampf begonnen wurde. Nie negativ.
var attempts: int
## Wie oft er gewonnen wurde. Nie negativ und nie mehr als `attempts`.
var wins: int
## Die schnellste Kampfdauer eines Sieges in Millisekunden (Beginn bis Entscheidung), größer als 0;
## `NO_BEST_TIME_MS`, solange keine gemessen wurde. Ohne Sieg gibt es nie eine Bestzeit; ein Sieg
## aus einem Spielstand der Version 1 hat noch keine (siehe `SaveMigration`).
var best_time_ms: int
## Zeitpunkt dieses Sieges (Unix-Sekunden); 0 ohne Bestzeit.
var best_time_at_unix: int
## Spielversion, in der die Bestzeit erzielt wurde; leer ohne Bestzeit.
var best_time_build: String
## Die höchste geschaffte Stufe (PRD Balancing-Leiter 7.1); 0 = noch keine. Nie negativ, über 0 nur
## mit einem Sieg.
var highest_cleared_tier: int


static func create(
	attempt_count: int,
	win_count: int,
	best_time: int,
	best_time_unix: int,
	best_time_game_version: String,
	cleared_tier: int = 0
) -> BossRecord:
	assert(win_count >= 0, "Die Siege sind nie negativ: %d" % win_count)
	assert(
		attempt_count >= win_count,
		"Es gibt nie mehr Siege (%d) als Versuche (%d)." % [win_count, attempt_count]
	)
	assert(
		best_time == NO_BEST_TIME_MS or (best_time > 0 and win_count > 0),
		(
			"Eine Bestzeit ist größer als 0 und braucht einen Sieg (Siege %d, Zeit %d)."
			% [win_count, best_time]
		)
	)
	assert(best_time_unix >= 0, "Der Zeitpunkt der Bestzeit ist nie negativ: %d" % best_time_unix)
	assert(
		cleared_tier == 0 or (cleared_tier > 0 and win_count > 0),
		"Eine geschaffte Stufe braucht einen Sieg (Stufe %d, Siege %d)." % [cleared_tier, win_count]
	)
	var record := BossRecord.new()
	record.attempts = attempt_count
	record.wins = win_count
	record.best_time_ms = best_time
	record.best_time_at_unix = best_time_unix
	record.best_time_build = best_time_game_version
	record.highest_cleared_tier = cleared_tier
	return record


## Ein Boss, gegen den noch nie gekämpft wurde.
static func create_empty() -> BossRecord:
	return create(0, 0, NO_BEST_TIME_MS, 0, "")


## Hat der Boss schon einen Sieg und damit eine Bestzeit?
func has_best_time() -> bool:
	return best_time_ms != NO_BEST_TIME_MS


## Schreibt das Ergebnis eines Kampfes gut (`reportBossEncounterResult` in TheIdle): Jeder Kampf ist
## ein Versuch, ein Sieg zählt zusätzlich als Sieg. Ein Sieg, der schneller war als die Bestzeit
## (oder der erste), ersetzt alle drei Bestzeit-Felder; eine Niederlage ändert sie nie. Kampfdauer,
## Zeitpunkt und Spielversion gibt der Aufrufer mit (die Domain kennt keine Uhr). Ein Sieg auf
## `tier` hebt die höchste geschaffte Stufe, nie senkt er sie. Gibt ein neues Objekt zurück.
static func add_result(
	record: BossRecord,
	is_victory: bool,
	fight_time_ms: int,
	finished_at_unix: int,
	game_version: String,
	tier: int = 1
) -> BossRecord:
	var attempt_count := record.attempts + 1
	if not is_victory:
		return create(
			attempt_count,
			record.wins,
			record.best_time_ms,
			record.best_time_at_unix,
			record.best_time_build,
			record.highest_cleared_tier
		)
	var cleared_tier := maxi(record.highest_cleared_tier, tier)
	# Ein Sieg dauert mindestens eine Millisekunde, sonst bräche die Invariante der Bestzeit.
	var victory_time_ms := maxi(fight_time_ms, 1)
	if record.has_best_time() and victory_time_ms >= record.best_time_ms:
		return create(
			attempt_count,
			record.wins + 1,
			record.best_time_ms,
			record.best_time_at_unix,
			record.best_time_build,
			cleared_tier
		)
	return create(
		attempt_count,
		record.wins + 1,
		victory_time_ms,
		finished_at_unix,
		game_version,
		cleared_tier
	)


## Dieselben Rekorde ohne geschaffte Stufen (Neustart im Profil): Versuche, Siege und Bestzeiten
## bleiben als Statistik, die Bosse beginnen wieder bei Stufe 1. Ein neues Dictionary.
static func without_cleared_tiers(
	records: Dictionary[String, BossRecord]
) -> Dictionary[String, BossRecord]:
	var reset_records: Dictionary[String, BossRecord] = {}
	for boss_id in records:
		var record := records[boss_id]
		reset_records[boss_id] = create(
			record.attempts,
			record.wins,
			record.best_time_ms,
			record.best_time_at_unix,
			record.best_time_build
		)
	return reset_records


## Schreibt das Ergebnis dieses Boss in die Zähler aller Bosse gut: Hat er noch keinen, beginnt er
## bei null. Gibt neue Zähler zurück (die Records der anderen Bosse sind dieselben Objekte), die
## übergebenen bleiben unverändert.
static func add_result_to_records(
	records: Dictionary[String, BossRecord],
	boss_id: String,
	is_victory: bool,
	fight_time_ms: int,
	finished_at_unix: int,
	game_version: String,
	tier: int = 1
) -> Dictionary[String, BossRecord]:
	var previous_record: BossRecord = records.get(boss_id, create_empty())
	var updated_records: Dictionary[String, BossRecord] = records.duplicate()
	updated_records[boss_id] = add_result(
		previous_record, is_victory, fight_time_ms, finished_at_unix, game_version, tier
	)
	return updated_records
