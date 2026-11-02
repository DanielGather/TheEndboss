class_name BalancingCsvExporter
extends RefCounted
## Schreibt die CSV der Balancing-Vorschau in den Benutzerordner (`user://`): Das Dateisystem kommt
## nur in `adapters/` vor (Regel 3). Die Domain liefert den Text (`BalancingCsv`), dieser Adapter
## speichert ihn und meldet das Ergebnis als `Outcome`.

## Der Ordner, in den geschrieben wird (ein Test nimmt einen eigenen).
var directory_path: String = "user://"


## Schreibt `csv_text` in die Datei `file_name` im Ordner. Erfolg, oder ein Fehlschlag mit dem Code
## `BALANCING_EXPORT_FAILED`.
func write(file_name: String, csv_text: String) -> Outcome:
	var file_path := directory_path.path_join(file_name)
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("%s: %s" % [ErrorCodes.BALANCING_EXPORT_FAILED, file_path])
		return Outcome.failure(
			ErrorCodes.BALANCING_EXPORT_FAILED, "Die CSV konnte nicht geschrieben werden."
		)
	file.store_string(csv_text)
	return Outcome.success()


## Der Pfad der Datei im Dateisystem des Rechners (für die Meldung an den Spieler).
func get_global_path(file_name: String) -> String:
	return ProjectSettings.globalize_path(directory_path.path_join(file_name))
