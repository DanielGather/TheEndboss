class_name VocationDebug
extends RefCounted
## Dev-Werkzeuge der Berufungen (Debug-Build, PRD Berufungen und Passivbaum 6). Die Punkte stehen
## nicht im Spielstand, sie sind die Summe der geschafften Boss-Stufen (`VocationAllocation`).
## Deshalb schreiben die Werkzeuge einen echten Sieg in den Rekord des Bosses: ein Versuch und ein
## Sieg mehr, die geschaffte Stufe steigt, die Bestzeit bleibt (ein Dev-Sieg hat keine Kampfdauer).
## Damit werden auch die Boss-Stufen frei, wie nach einem echten Sieg. Reine Funktion (Regel 5).


## Neue Rekorde, in denen dieser Boss diese Stufe geschafft hat (nie niedriger als vorher). Die
## übergebenen bleiben unverändert.
static func with_cleared_tier(
	boss_records: Dictionary[String, BossRecord], boss_id: String, tier: int
) -> Dictionary[String, BossRecord]:
	var previous: BossRecord = boss_records.get(boss_id, BossRecord.create_empty())
	var updated: Dictionary[String, BossRecord] = boss_records.duplicate()
	updated[boss_id] = BossRecord.create(
		previous.attempts + 1,
		previous.wins + 1,
		previous.best_time_ms,
		previous.best_time_at_unix,
		previous.best_time_build,
		maxi(previous.highest_cleared_tier, tier)
	)
	return updated
