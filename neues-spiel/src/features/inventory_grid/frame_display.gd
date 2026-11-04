class_name FrameDisplay
extends RefCounted
## Was die `FrameBonusLayer` von einem Rahmen im Raster zeichnet: seine Rahmenfelder, seine
## Bonusfelder (beide schon im Raster, also gedreht, gespiegelt und verschoben), der Füllstand und
## ob er gedämpft (Lager) oder voll (leuchtet) ist. Das Raster baut es aus dem Spielstand, die
## Schicht rechnet nichts.

## Instanz-ID des Rahmens.
var instance_id: String
## Die Felder des Rahmens selbst (Spalte, Zeile im Raster).
var frame_cells: Array[Vector2i] = []
## Die Bonusfelder (Spalte, Zeile im Raster).
var bonus_cells: Array[Vector2i] = []
## Text des Füllstands ("6 / 9"); leer = keine Anzeige (Lager).
var fill_text: String = ""
## Sind alle Bonusfelder belegt?
var is_complete: bool = false
## Gedämpft dargestellt (Lager: Der Rahmen wirkt dort nicht).
var is_dimmed: bool = false


static func create(
	frame_instance_id: String,
	cells_of_frame: Array[Vector2i],
	cells_of_bonus: Array[Vector2i],
	text_of_fill: String,
	complete: bool,
	dimmed: bool
) -> FrameDisplay:
	var display := FrameDisplay.new()
	display.instance_id = frame_instance_id
	display.frame_cells = cells_of_frame
	display.bonus_cells = cells_of_bonus
	display.fill_text = text_of_fill
	display.is_complete = complete
	display.is_dimmed = dimmed
	return display


## Die Zelle, an der der Füllstand steht: die oberste Zeile des Rahmens, darin die linkeste Zelle.
func get_label_cell() -> Vector2i:
	if frame_cells.is_empty():
		return Vector2i.ZERO
	var label_cell := frame_cells[0]
	for cell in frame_cells:
		if cell.y < label_cell.y or (cell.y == label_cell.y and cell.x < label_cell.x):
			label_cell = cell
	return label_cell


## Liegen alle diese Zellen auf Bonusfeldern dieses Rahmens?
func contains_all_in_bonus_cells(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	for cell in cells:
		if not bonus_cells.has(cell):
			return false
	return true
