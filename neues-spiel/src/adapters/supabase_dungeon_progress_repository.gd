class_name SupabaseDungeonProgressRepository
extends DungeonProgressRepository
## Der Platzhalter für den Supabase-Adapter des Dungeon-Fortschritts (PRD_Dungeon_Skalierung 13.3,
## Schritt 14): Er erfüllt die Schnittstelle, spricht aber noch nicht mit einem Server;
## `load_progress` und `save_entry` melden `SUPABASE_NOT_CONNECTED`. Die Umwandlung zwischen einer
## Tabellenzeile und dem Eintrag des Spiels (`entry_from_row`, `entry_to_row`) steht schon hier an
## einer Stelle und ist getestet, damit der spätere Adapter nur noch Anfragen stellen muss. Es wird
## kein Geheimnis (Schlüssel, Token) im Spiel gespeichert.

## Die Spalten der Tabelle `dungeon_progress` (siehe die Migration).
const COLUMN_DUNGEON_ID: String = "dungeon_id"
const COLUMN_HIGHEST_CLEARED_TIER: String = "highest_cleared_tier"
const COLUMN_LAST_SELECTED_TIER: String = "last_selected_tier"


## Eine Tabellenzeile als Eintrag; `null`, wenn die Zeile keinen gültigen Fortschritt beschreibt
## (Spalte fehlt, kein ganzer Zahlenwert, höchste Stufe unter 0 oder gewählte unter 1).
static func entry_from_row(row: Dictionary) -> DungeonProgressEntry:
	var cleared: Variant = row.get(COLUMN_HIGHEST_CLEARED_TIER)
	var selected: Variant = row.get(COLUMN_LAST_SELECTED_TIER)
	if not _is_whole_number(cleared) or not _is_whole_number(selected):
		return null
	if int(cleared) < 0 or int(selected) < 1:
		return null
	return DungeonProgressEntry.create(int(cleared), int(selected))


## Der Eintrag als Tabellenzeile für diesen Dungeon (`updated_at` setzt die Datenbank).
static func entry_to_row(dungeon_id: String, entry: DungeonProgressEntry) -> Dictionary:
	return {
		COLUMN_DUNGEON_ID: dungeon_id,
		COLUMN_HIGHEST_CLEARED_TIER: entry.highest_cleared_tier,
		COLUMN_LAST_SELECTED_TIER: entry.last_selected_tier,
	}


func load_progress() -> Outcome:
	return _not_connected("load_progress")


func save_entry(dungeon_id: String, _entry: DungeonProgressEntry) -> Outcome:
	return _not_connected("save_entry %s" % dungeon_id)


static func _is_whole_number(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	return typeof(value) == TYPE_FLOAT and is_finite(value) and value == floorf(value)


func _not_connected(action: String) -> Outcome:
	push_error("%s: %s" % [ErrorCodes.SUPABASE_NOT_CONNECTED, action])
	return Outcome.failure(
		ErrorCodes.SUPABASE_NOT_CONNECTED,
		"Der Server für den Fortschritt ist noch nicht angebunden."
	)
