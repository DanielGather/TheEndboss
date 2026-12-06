class_name DamageReportLine
extends RefCounted
## Eine gezeigte Zeile der Tabelle im Auswertungsfenster (PRD Damage-Meter A6): eine Quelle oder
## einer ihrer Teile mit den Texten aller Spalten, den Zellen (zum Prüfen der Ausrichtung) und, wenn
## sie sich aufklappen lässt, dem Knopf unter der Zeile. Zustand der Oberfläche, gebaut von der
## `DamageReportTable`.

## Die Zeile (`DamageMeterSource.OWNER_*`).
var owner_id: StringName
## Der Teil; leer für die ganze Zeile.
var part_id: StringName = &""
## Stufe und Wandlung einer Karten-Fähigkeit unter ihrem Namen; leer sonst.
var stage_text: String = ""
var _cells: Dictionary[StringName, Control] = {}
var _texts: Dictionary[StringName, Label] = {}
var _frame: Button = null


static func create(row: DamageMeterRow, frame: Button) -> DamageReportLine:
	var line := DamageReportLine.new()
	line.owner_id = row.owner_id
	line.part_id = row.part_id
	line._frame = frame
	return line


## Merkt die Zelle einer Spalte und das Label mit ihrem Text (beim Namen steckt es in der Zelle).
func add_cell(column: StringName, cell: Control, text_label: Label) -> void:
	_cells[column] = cell
	_texts[column] = text_label


func is_part() -> bool:
	return not part_id.is_empty()


## Lässt sich die Zeile aufklappen (mehr als ein Teil)?
func can_expand() -> bool:
	return _frame != null


## Der Knopf unter der Zeile, der sie auf- und zuklappt; null, wenn sie sich nicht aufklappen lässt.
func get_frame() -> Button:
	return _frame


func get_cell(column: StringName) -> String:
	return _texts[column].text


func get_cell_control(column: StringName) -> Control:
	return _cells[column]


## Die Texte aller Spalten in der Reihenfolge der Anzeige.
func get_cells() -> Array[String]:
	var texts: Array[String] = []
	for column in DamageReportUiConfig.ALL_COLUMNS:
		texts.append(get_cell(column))
	return texts


func get_stage_text() -> String:
	return stage_text
