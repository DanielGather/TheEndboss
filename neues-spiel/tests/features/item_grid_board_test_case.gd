class_name ItemGridBoardTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests von `ItemGridBoard` (ein Raster mit Items, Vorschau und Ablegen).
## Das Raster liest den echten Autoload `GameState` (wie die Panels, `UiStateTestCase`); die Tests
## ziehen ohne Maus: Sie rufen `_can_drop_data` und `_drop_data` direkt auf, mit `GridDragData`,
## die sie selbst bauen.
##
## Der Standard-Spielstand (`start_with_standard_save`), von Hand aus den Configs:
##   - aktives Raster (4 x 6): hat-1 (iron_hat, 2 x 2) bei Spalte 0, Zeile 0
##   - Lager (12 x 12): die Starter-Items starter-0-iron_hat (2 x 2) bei 0,0,
##     starter-1-copper_gloves (2 x 2) bei 2,0 und starter-2-copper_boots (L-Form) bei 4,0,
##     dazu shoulders-1 (iron_shoulders, 3 x 1) bei Spalte 6, Zeile 0
## Die Zeiger- und Zellmaße stehen in der echten Config (Zelle 44 px, Rahmen 2 px).

const BoardScene = preload("res://src/features/inventory_grid/item_grid_board.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"
const HAT: String = "hat-1"
const SHOULDERS: String = "shoulders-1"
const STARTER_HAT: String = "starter-0-iron_hat"
## Kantenlänge einer Zelle und Dicke des Rahmens (`cell_size_px`, `grid_border_width_px`).
const CELL: float = 44.0
const BORDER: float = 2.0

var ui_config: InventoryGridUiConfig


func before_all() -> void:
	super.before_all()
	ui_config = load(CONFIG_PATH) as InventoryGridUiConfig


func after_each() -> void:
	# Ein Test, der ein Ziehen nachstellt, soll nichts im Fenster hinterlassen.
	get_viewport().gui_cancel_drag()
	super.after_each()


## Lädt den Standard-Spielstand (siehe oben) mit diesen Upgrade-Stufen und diesem Inventar.
func start_with_standard_save(
	item_upgrades: Dictionary[String, int] = {}, inventory: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "iron_shoulders", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	start_game_with(
		base.with_active_grid(active).with_storage_grid(storage).with_item_upgrades(item_upgrades)
	)


func build_board(grid_name: GridLayouts.GridName) -> ItemGridBoard:
	var board := BoardScene.instantiate() as ItemGridBoard
	board.grid_name = grid_name
	return add_child_autofree(board) as ItemGridBoard


## Der Zeiger an dieser Stelle des Rasters, in Zellen (2,5 = die Mitte der dritten Zelle).
func pointer_at(column_position: float, row_position: float) -> Vector2:
	return Vector2(BORDER, BORDER) + Vector2(column_position, row_position) * CELL


## Der Zeiger, bei dem ein Item mit dieser Ausdehnung (x = Spalten, y = Zeilen) mit seiner oberen
## linken Zelle genau bei (column, row) liegt: Das Item hängt mit seiner Mitte am Zeiger.
func pointer_for(column: int, row: int, bounds: Vector2i) -> Vector2:
	return pointer_at(column + bounds.x / 2.0, row + bounds.y / 2.0)


## Die Daten des Ziehens für diese Instanz, so wie `GridItemView._get_drag_data` sie baut.
func drag_data_of(instance_id: String) -> GridDragData:
	for grid_entry in GameState.save_data.active_grid:
		if grid_entry.instance_id == instance_id:
			return GridDragData.create(
				instance_id,
				grid_entry.item_id,
				GridLayouts.GridName.ACTIVE,
				grid_entry.rotation_quarter_turns
			)
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.instance_id == instance_id:
			return GridDragData.create(
				instance_id,
				grid_entry.item_id,
				GridLayouts.GridName.STORAGE,
				grid_entry.rotation_quarter_turns
			)
	assert(false, "Instanz nicht im Spielstand: %s" % instance_id)
	return null


## Die Zellen als Text, sortiert ("2,2 2,3 3,2 3,3"): Die Reihenfolge der Zellen ist egal.
func describe_cells(cells: Array[Vector2i]) -> String:
	var parts: Array[String] = []
	for cell in cells:
		parts.append("%d,%d" % [cell.x, cell.y])
	parts.sort()
	return " ".join(parts)


func find_entry(grid: Array[GridItemEntry], instance_id: String) -> GridItemEntry:
	for grid_entry in grid:
		if grid_entry.instance_id == instance_id:
			return grid_entry
	return null


## Alle Items (`GridItemView`), die das Raster zeigt.
func views_of(board: ItemGridBoard) -> Array[GridItemView]:
	var views: Array[GridItemView] = []
	for view in board.find_children("*", "GridItemView", true, false):
		views.append(view as GridItemView)
	return views


## Das Item des Rasters mit dieser Instanz-ID, oder null.
func view_of(board: ItemGridBoard, instance_id: String) -> GridItemView:
	for view in views_of(board):
		if view.instance_id == instance_id:
			return view
	return null


## Die Instanz-IDs der Items des Rasters, sortiert.
func instance_ids_of(board: ItemGridBoard) -> Array[String]:
	var instance_ids: Array[String] = []
	for view in views_of(board):
		instance_ids.append(view.instance_id)
	instance_ids.sort()
	return instance_ids


## Der Zeiger, bei dem ein 2 x 2 großes Item (der Kupferhut) mit seiner oberen linken Zelle bei
## (column, row) liegt.
func starter_hat_pointer_at(column: int, row: int) -> Vector2:
	return pointer_for(column, row, Vector2i(2, 2))


## Ein aktives Raster, dessen Rechteck die Mausposition der Testumgebung enthält (`inside`) oder
## weit davon entfernt liegt: Ob der Zeiger beim Verlassen noch im Raster ist, hängt von ihr ab.
func build_board_relative_to_the_mouse(inside: bool) -> ItemGridBoard:
	var holder := add_child_autofree(Control.new()) as Control
	var mouse_position := get_viewport().get_mouse_position()
	holder.position = (
		mouse_position - Vector2(20, 20) if inside else mouse_position + Vector2(600, 600)
	)
	var board := BoardScene.instantiate() as ItemGridBoard
	board.grid_name = GridLayouts.GridName.ACTIVE
	holder.add_child(board)
	# Ohne Container wächst ein Control erst im nächsten Bild auf seine Mindestgröße.
	board.size = board.get_combined_minimum_size()
	return board
