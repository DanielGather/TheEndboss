class_name BossRunBooking
extends RefCounted
## Das Buchen des Ergebnisses eines Boss-Kampfs in den Spielstand (aus `BossArena` ausgelöst, damit
## die Arena Platz behält): Schaden, Spielzeit und besiegte Ziele (`GameState.record_combat_totals`)
## und das Ergebnis gegen den Boss (`record_boss_result`). Gebucht wird erst am Ende, nie während
## des Kampfes; der Schaden zählt auch bei einer Niederlage. Ein Fehlschlag (unbekannter Boss, kein
## Spiel geladen) kann nur ein Fehler der Daten oder des Codes sein: Er wird mit Code geloggt, nie
## mit Spielstandinhalten.


## Bucht den Kampf. `defeated_targets`: die besiegten Ziele (der Boss, beim Seelenhirten auch
## Opferseelen und Schildträger); sie zählen als Feuerball-Kills (nur der Feuerball richtet im
## Boss-Kampf Schaden an) und für das Charakter-Level. Gibt die Berichte für den Ergebnis-Bildschirm
## zurück. `tier` ist die Stufe des Kampfs (PRD Balancing-Leiter 7.1).
static func book(
	boss_id: String,
	is_victory: bool,
	damage_dealt: float,
	fight_time_ms: int,
	defeated_targets: int,
	tier: int = 1
) -> CombatRunReports:
	var fireball_kills_before := (
		GameState.get_mastery_progress(AbilityHit.SOURCE_FIREBALL).total_kills
	)
	var total_kills_before := GameState.get_meta_progression().total_kill_count
	var fireball_kills: Dictionary[StringName, int] = {}
	if defeated_targets > 0:
		fireball_kills[AbilityHit.SOURCE_FIREBALL] = defeated_targets
	_log_failure(
		GameState.record_combat_totals(
			CombatRunTotals.create(
				damage_dealt, 0, fight_time_ms, 0, fireball_kills, defeated_targets
			)
		),
		"Schaden",
		boss_id
	)
	_log_failure(
		GameState.record_boss_result(
			boss_id,
			is_victory,
			fight_time_ms,
			int(Time.get_unix_time_from_system()),
			BuildInfoAdapter.get_version(),
			tier
		),
		"Ergebnis",
		boss_id
	)
	return CombatRunReports.create(
		GameState.build_mastery_report(AbilityHit.SOURCE_FIREBALL, fireball_kills_before),
		GameState.build_level_up_report(total_kills_before)
	)


static func _log_failure(booking_outcome: Outcome, booked_part: String, boss_id: String) -> void:
	if booking_outcome.is_ok:
		return
	push_error(
		(
			"%s: %s des Boss-Kampfes nicht gebucht (Boss %s). %s"
			% [booking_outcome.code, booked_part, boss_id, booking_outcome.message]
		)
	)
