class_name ItemGridBoardTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests von `ItemGridBoard` (ein Raster mit Items, Vorschau und Ablegen).
## Das Raster liest den echten Autoload `GameState` (wie die Panels, `UiStateTestCase`); die Tests
## ziehen ohne Maus: Sie rufen `_can_drop_data` und `_drop_data` direkt auf, mit `GridDragData`,
## die sie selbst bauen.
##
## Der Standard-Spielstand (`start_with_standard_save`), von Hand aus den Configs:
##   - aktives Raster (4 x 6): hat-1 (gear_head, 2 x 2) bei Spalte 0, Zeile 0
##   - Lager (12 x 12): die Starter-Items starter-0-gear_head (2 x 2) bei 0,0,
##     starter-1-gear_hands (2 x 2) bei 2,0 und starter-2-gear_feet (L-Form) bei 4,0,
##     dazu shoulders-1 (gear_shoulders, 3 x 1) bei Spalte 6, Zeile 0
## Gewürfelte Werte (gear_affix_config.tres, von Hand): hat-1 trägt `SaveFixture.hat_values`
## (9 Leben, 0,04 Lebensregeneration, 1 Sockel), shoulders-1 `shoulder_values` (18 Leben, 0,08
## Lebensregeneration); die Starter-Items tragen keine (ein Test, der sie braucht, ruft
## `give_starter_hat_values`: 27 Leben). `start_with_set_helm` legt dazu den Warlock-Helm helm-1
## (2 x 2, `SaveFixture.hat_values`) bei Spalte 2, Zeile 0 ins aktive Raster: Nur Boss-Beute hat
## noch Upgrade-Schritte (je +5 %).
## Die Zeiger- und Zellmaße stehen in der echten Config (Zelle 44 px, Rahmen 2 px).

const BoardScene = preload("res://src/features/inventory_grid/item_grid_board.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"
const HAT: String = "hat-1"
const SHOULDERS: String = "shoulders-1"
const STARTER_HAT: String = "starter-0-gear_head"
## Ein Set-Teil (Warlock-Helm), siehe `start_with_set_helm`.
const SET_HELM: String = "helm-1"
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
	start_game_with(standard_save(item_upgrades, inventory))


## Der Standard-Spielstand und dazu der Warlock-Helm helm-1 (9 Leben, 0,04 Lebensregeneration) im
## aktiven Raster bei Spalte 2, Zeile 0, auf dieser Upgrade-Stufe.
func start_with_set_helm(upgrade_level: int = 0) -> void:
	var item_upgrades: Dictionary[String, int] = {}
	if upgrade_level > 0:
		item_upgrades[SET_HELM] = upgrade_level
	var save_data := standard_save(item_upgrades)
	var active: Array[GridItemEntry] = []
	active.append_array(save_data.active_grid)
	active.append(GridItemEntry.create(SET_HELM, "warlock_helm", 2, 0, 0))
	start_game_with(
		SaveFixture.with_affixes(
			save_data.with_active_grid(active), SET_HELM, SaveFixture.hat_values()
		)
	)


## Gibt dem Starter-Helm im geladenen Spiel gewürfelte Werte: Grundwert Leben T4 mit Wurf 0
## (18 * 1,5 = 27 Leben), kein Affix.
func give_starter_hat_values() -> void:
	GameState.save_data = SaveFixture.with_affixes(
		GameState.save_data, STARTER_HAT, SaveFixture.rolled_piece(&"life", 4, 0.0)
	)


func standard_save(
	item_upgrades: Dictionary[String, int] = {}, inventory: Dictionary[String, int] = {}
) -> SaveData:
	var base := new_character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "gear_shoulders", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "gear_head", 0, 0, 0)]
	var save_data := base.with_active_grid(active).with_storage_grid(storage).with_item_upgrades(
		item_upgrades
	)
	save_data = SaveFixture.with_affixes(save_data, HAT, SaveFixture.hat_values())
	return SaveFixture.with_affixes(save_data, SHOULDERS, shoulder_values())


## Die gewürfelten Werte der Schulterplatten "shoulders-1": Grundwert Leben T5 mit Wurf 0
## (12 * 1,5 = 18 Leben) und Lebensregeneration T5 mit Wurf 0 (0,08 Leben/s).
func shoulder_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"life", 5, 0.0, [SaveFixture.rolled(&"life_regen", 5, 0.0)])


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


## Der Zeiger, bei dem ein 2 x 2 großes Item (der Helm) mit seiner oberen linken Zelle bei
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
