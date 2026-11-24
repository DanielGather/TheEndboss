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
## Als Umrandung mit Griff (aktives Raster, PRD_Rahmen_Umrandung 4) statt als Felder.
var is_outline: bool = false
## Farbe des Rahmen-Typs (`FrameTypeDef.accent_color`) für Linie, Griff und getönte Fläche.
var accent_color: Color = Color.WHITE


static func create(
	frame_instance_id: String,
	cells_of_frame: Array[Vector2i],
	cells_of_bonus: Array[Vector2i],
	text_of_fill: String,
	complete: bool,
	dimmed: bool,
	outline: bool = false,
	type_color: Color = Color.WHITE
) -> FrameDisplay:
	var display := FrameDisplay.new()
	display.instance_id = frame_instance_id
	display.frame_cells = cells_of_frame
	display.bonus_cells = cells_of_bonus
	display.fill_text = text_of_fill
	display.is_complete = complete
	display.is_dimmed = dimmed
	display.is_outline = outline
	display.accent_color = type_color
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


## Die Ecke, an der der Griff sitzt: die obere linke Ecke der obersten, darin linkesten Zelle der
## Fläche (in Zellen; die Ecke einer Zelle ist ihre Position).
func get_handle_corner() -> Vector2i:
	if bonus_cells.is_empty():
		return Vector2i.ZERO
	var corner := bonus_cells[0]
	for cell in bonus_cells:
		if cell.y < corner.y or (cell.y == corner.y and cell.x < corner.x):
			corner = cell
	return corner


## Der Griff in Pixeln, bezogen auf die linke obere Ecke der Zelle (0, 0): seine Mitte liegt auf
## `get_handle_corner`.
func get_handle_rect(cell_size_px: float, handle_size_px: int) -> Rect2:
	var extent := Vector2.ONE * float(handle_size_px)
	return Rect2(Vector2(get_handle_corner()) * cell_size_px - extent / 2.0, extent)


## Liegen alle diese Zellen auf Bonusfeldern dieses Rahmens?
func contains_all_in_bonus_cells(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	for cell in cells:
		if not bonus_cells.has(cell):
			return false
	return true
