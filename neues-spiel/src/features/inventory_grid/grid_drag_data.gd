class_name GridDragData
extends RefCounted
## Was beim Ziehen eines Items am Zeiger hängt (`DragState` in InventoryGrids.tsx in TheIdle): das
## Item (Instanz und Art), das Raster, aus dem es kommt, und die Drehung, mit der es abgelegt würde.
## Es ist die Rückgabe von `_get_drag_data` am Item und der `data`-Parameter von `_can_drop_data`
## und `_drop_data` am Raster (Godots Drag & Drop, Regel 10).
##
## Die Drehung startet mit der Drehung des Items im Raster und ändert sich während des Ziehens mit
## der Action `rotate_item` (Beschluss 38). Das Objekt ist der Zustand des Ziehens, kein
## Spielzustand: Der Spielstand ändert sich erst beim Ablegen (`GameState.move_grid_item`).

## Die Drehung hat sich geändert; ein Raster, über dem der Zeiger steht, rechnet seine Vorschau neu.
signal rotation_changed

## Instanz-ID des gezogenen Items (siehe `GridItemEntry.instance_id`).
var instance_id: String
## ID der Item-Art (siehe `ItemDef.id`), für die Form beim Berechnen der Vorschau.
var item_id: String
## Das Raster, in dem das Item beim Start des Ziehens lag (bei einer Tasche: das Lager).
var source_grid: GridLayouts.GridName
## Der Container, in dem das Item lag (`ContainerIds`: "active", "storage" oder die Tasche).
var source_container_id: String
## Drehung in Vierteldrehungen im Uhrzeigersinn, 0 bis 3.
var rotation_quarter_turns: int
## Ist das Item gespiegelt (links und rechts vertauscht, vor dem Drehen)?
var is_mirrored: bool


static func create(
	instance: String,
	item: String,
	from_grid: GridLayouts.GridName,
	quarter_turns: int,
	mirrored: bool = false,
	container_id: String = ""
) -> GridDragData:
	assert(
		quarter_turns >= 0 and quarter_turns <= 3, "Drehung muss 0 bis 3 sein: %d" % quarter_turns
	)
	var drag_data := GridDragData.new()
	drag_data.instance_id = instance
	drag_data.item_id = item
	drag_data.source_grid = from_grid
	drag_data.source_container_id = (
		ContainerIds.of_grid(from_grid) if container_id.is_empty() else container_id
	)
	drag_data.rotation_quarter_turns = quarter_turns
	drag_data.is_mirrored = mirrored
	return drag_data


## Dreht das gezogene Item um eine Vierteldrehung im Uhrzeigersinn (nach 3 folgt wieder 0).
func rotate_clockwise() -> void:
	rotation_quarter_turns = (rotation_quarter_turns + 1) % 4
	rotation_changed.emit()


## Spiegelt das gezogene Item (links und rechts); ein zweites Mal hebt es wieder auf. Meldet
## `rotation_changed`, weil die Vorschau sich wie bei einer Drehung neu rechnen muss.
func mirror() -> void:
	is_mirrored = not is_mirrored
	rotation_changed.emit()
