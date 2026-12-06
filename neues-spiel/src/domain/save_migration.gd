class_name SaveMigration
extends RefCounted
## Hebt ein älteres Spielstand-Dokument auf die aktuelle Schema-Version (`SaveData.SCHEMA_VERSION`),
## bevor `SaveDictReader` es liest. Zurzeit gibt es keine Stufe: Die Kette von Version 1 bis 34
## wurde am 06.12.2026 entfernt, weil alle Spielstände zurückgesetzt wurden (PRD Item-Affixe 6.4).
## Ein Dokument einer anderen Version bleibt unverändert und wird vom Leser abgelehnt
## (`SaveDictReader._check_schema_version`, UNKNOWN_SAVE_SCHEMA_VERSION).
##
## Künftige Stufen beginnen bei Version 35: Eine neue Version ist eine neue Stufe in `upgrade`, die
## `n` auf `n + 1` hebt, an einer Kopie des Dokuments (das übergebene bleibt unverändert).


## Das Dokument auf der aktuellen Version; ohne Stufen dasselbe Dokument, unverändert.
static func upgrade(raw_data: Dictionary) -> Dictionary:
	return raw_data
