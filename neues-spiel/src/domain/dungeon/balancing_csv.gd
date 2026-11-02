class_name BalancingCsv
extends RefCounted
## Die Tabelle der Balancing-Vorschau als CSV-Text (PRD_Dungeon_Skalierung 14.5, "Als CSV
## exportieren"): eine Kopfzeile und je Stufe eine Zeile, mit denselben Zellen wie die Tabelle. Das
## Schreiben der Datei ist Sache des Adapters (`BalancingCsvExporter`). Reine Funktion (Regel 5).


## Der CSV-Text. Eine Zelle mit Trennzeichen, Anführungszeichen oder Zeilenumbruch steht in
## Anführungszeichen.
static func build(
	rows: Array[BalancingRow], ui: BalancingUiConfig, dungeon_ui: DungeonUiConfig
) -> String:
	var lines: Array[String] = [_join(BalancingRow.get_headers(ui), ui.csv_separator)]
	for row in rows:
		lines.append(_join(row.to_cells(ui, dungeon_ui), ui.csv_separator))
	return "\n".join(lines) + "\n"


static func _join(cells: Array[String], separator: String) -> String:
	var escaped: Array[String] = []
	for cell in cells:
		escaped.append(_escape(cell, separator))
	return separator.join(escaped)


static func _escape(cell: String, separator: String) -> String:
	if not (cell.contains(separator) or cell.contains('"') or cell.contains("\n")):
		return cell
	return '"%s"' % cell.replace('"', '""')
