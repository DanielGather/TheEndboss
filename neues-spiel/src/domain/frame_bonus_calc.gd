class_name FrameBonusCalc
extends RefCounted
## Reine Berechnung der Rahmenboni (PRD Juwelier 6). Nur das aktive Raster zählt: Der Aufrufer
## übergibt nur dessen Einträge, im Lager wirkt kein Rahmen.
##
## - Ein Ausrüstungs-Item liegt im Rahmen, wenn ALLE seine Felder auf Bonusfeldern desselben
##   Rahmens liegen. Es bekommt dann `item_bonus`.
## - Ein Rahmen ist voll, wenn jedes Bonusfeld von irgendeinem Item belegt ist (auch von einem
##   Item, das nicht komplett drin liegt, oder von einem anderen Rahmen). Dann bekommen die Items
##   im Rahmen zusätzlich `complete_item_bonus`. Beide Boni werden addiert, nicht multipliziert.
## - Rahmen bekommen nie einen Rahmenbonus.
## - Läge ein Item in mehreren Rahmen (mit echten Formen nicht möglich), zählt der Rahmen mit dem
##   höchsten `item_bonus`.


## `frame_by_item_id` ordnet jedem Rahmen-Item seine Boni zu; `shape_by_item_id` jeder Ausrüstung
## ihre Form. Einträge ohne Form wirken nicht.
static func compute(
	active_entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	frame_by_item_id: Dictionary[String, FrameDef]
) -> FrameBonusResult:
	var result := FrameBonusResult.new()
	var frames := _collect_frames(active_entries, shape_by_item_id, frame_by_item_id)
	if frames.is_empty():
		return result

	var occupied_cells := _collect_occupied_cells(active_entries, shape_by_item_id)
	for frame in frames:
		frame.status.filled_count = _count_filled(frame.bonus_cells, occupied_cells)
		result.frame_statuses[frame.entry.instance_id] = frame.status

	for grid_entry in active_entries:
		if frame_by_item_id.has(grid_entry.item_id) or not shape_by_item_id.has(grid_entry.item_id):
			continue
		var frame := _find_best_frame(
			frames, shape_by_item_id[grid_entry.item_id].get_cells(), grid_entry.get_placement()
		)
		if frame == null:
			continue
		var bonus := frame.def.item_bonus
		if frame.status.is_complete:
			bonus += frame.def.complete_item_bonus
		frame.status.item_instance_ids.append(grid_entry.instance_id)
		result.item_multiplier[grid_entry.instance_id] = 1.0 + bonus
		result.frame_of_item[grid_entry.instance_id] = frame.entry.instance_id
	return result


static func _collect_frames(
	active_entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	frame_by_item_id: Dictionary[String, FrameDef]
) -> Array[_PlacedFrame]:
	var frames: Array[_PlacedFrame] = []
	for grid_entry in active_entries:
		if not frame_by_item_id.has(grid_entry.item_id):
			continue
		if not shape_by_item_id.has(grid_entry.item_id):
			continue
		var shape := shape_by_item_id[grid_entry.item_id]
		var bonus_cells := InventoryGrid.get_bonus_cells(
			shape.get_cells(), shape.get_bonus_cells(), grid_entry.get_placement()
		)
		frames.append(
			_PlacedFrame.create(grid_entry, frame_by_item_id[grid_entry.item_id], bonus_cells)
		)
	return frames


static func _collect_occupied_cells(
	active_entries: Array[GridItemEntry], shape_by_item_id: Dictionary[String, ItemShape]
) -> Dictionary[Vector2i, bool]:
	var occupied_cells: Dictionary[Vector2i, bool] = {}
	for grid_entry in active_entries:
		if not shape_by_item_id.has(grid_entry.item_id):
			continue
		var shape_cells := shape_by_item_id[grid_entry.item_id].get_cells()
		for cell in InventoryGrid.get_occupied_cells(shape_cells, grid_entry.get_placement()):
			occupied_cells[cell] = true
	return occupied_cells


static func _count_filled(
	bonus_cells: Dictionary[Vector2i, bool], occupied_cells: Dictionary[Vector2i, bool]
) -> int:
	var filled_count := 0
	for bonus_cell in bonus_cells:
		if occupied_cells.has(bonus_cell):
			filled_count += 1
	return filled_count


## Der Rahmen mit dem höchsten `item_bonus`, in dessen Bonusfeldern das Item komplett liegt; null,
## wenn es in keinem liegt. Bei Gleichstand gewinnt der erste.
static func _find_best_frame(
	frames: Array[_PlacedFrame], item_cells: Array[Vector2i], placement: GridPlacement
) -> _PlacedFrame:
	var occupied_cells := InventoryGrid.get_occupied_cells(item_cells, placement)
	var best_frame: _PlacedFrame = null
	for frame in frames:
		if not _lies_completely_in(occupied_cells, frame.bonus_cells):
			continue
		if best_frame == null or frame.def.item_bonus > best_frame.def.item_bonus:
			best_frame = frame
	return best_frame


static func _lies_completely_in(
	cells: Array[Vector2i], bonus_cells: Dictionary[Vector2i, bool]
) -> bool:
	for cell in cells:
		if not bonus_cells.has(cell):
			return false
	return true


## Ein Rahmen im Raster: Eintrag, Boni, seine Bonusfelder als Menge und der Füllstand.
class _PlacedFrame:
	extends RefCounted

	var entry: GridItemEntry
	var def: FrameDef
	var bonus_cells: Dictionary[Vector2i, bool] = {}
	var status: FrameStatus

	static func create(
		frame_entry: GridItemEntry, frame_def: FrameDef, cells: Array[Vector2i]
	) -> _PlacedFrame:
		var placed_frame := _PlacedFrame.new()
		placed_frame.entry = frame_entry
		placed_frame.def = frame_def
		for cell in cells:
			placed_frame.bonus_cells[cell] = true
		placed_frame.status = FrameStatus.create(frame_entry.instance_id, cells.size())
		return placed_frame
