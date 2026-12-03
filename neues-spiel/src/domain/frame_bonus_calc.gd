class_name FrameBonusCalc
extends RefCounted
## Reine Berechnung der Rahmenboni (PRD Juwelier 6, seit PRD_Rahmen_Umrandung 3.3 mit Typen). Nur
## das aktive Raster zählt: Der Aufrufer übergibt nur dessen Einträge, im Lager wirkt kein Rahmen.
## Rahmen liegen dort als Umrandung: Sie belegen keine Felder.
##
## - Ein Ausrüstungs-Item liegt im Rahmen, wenn ALLE seine Felder in der Fläche (den Bonusfeldern)
##   desselben Rahmens liegen. Es bekommt auf jeden Wert des Typs des Rahmens den Bonus des Typs
##   (`FrameTypeConfig.get_value_bonus`: ein Wert +25 %, zwei Werte je +15 %).
## - Typen mit festem Bonus je Feld (Weite, Nachwirkung) verstärken keine Items: Jedes belegte
##   Bonusfeld gibt ihren Wert direkt (`FrameBonusResult.flat_bonus`,
##   `FrameTypeConfig.get_flat_bonus`).
## - Eine Fläche ist voll, wenn jedes ihrer Felder von einem Item belegt ist, das ganz darin liegt
##   (ein Item halb darin füllt nichts, Daniel 23.11.2026). Dann kommt `complete_bonus` auf
##   dieselben Werte dazu.
## - Liegt jedes Feld des Rasters in der Fläche eines Rahmens, bekommt jedes Item `full_grid_bonus`
##   auf alle Werte, auch ohne eigenen Rahmen.
## - Alle Boni werden addiert. Rahmen bekommen nie einen Rahmenbonus. Flächen überlappen sich nicht
##   (`InventoryGrid`); läge ein Item doch in zweien, zählt die erste.


## `frame_by_item_id` sagt, welche Items Rahmen sind; `shape_by_item_id` gibt jeder Ausrüstung ihre
## Form, `frame_types` den gespeicherten Typ je Rahmen (fehlend: der feste aus der Instanz-ID).
## Einträge ohne Form wirken nicht.
static func compute(
	active_entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	frame_by_item_id: Dictionary[String, FrameDef],
	frame_types: Dictionary[String, String],
	type_config: FrameTypeConfig,
	grid_size: Vector2i
) -> FrameBonusResult:
	var result := FrameBonusResult.new()
	var frames := _collect_frames(
		active_entries, shape_by_item_id, frame_by_item_id, frame_types, type_config
	)
	if frames.is_empty():
		return result

	# Erst die Items den Rahmen zuordnen: Nur Items ganz in einer Fläche füllen sie.
	var frame_by_instance_id: Dictionary[String, _PlacedFrame] = {}
	for grid_entry in active_entries:
		if frame_by_item_id.has(grid_entry.item_id) or not shape_by_item_id.has(grid_entry.item_id):
			continue
		var item_cells := InventoryGrid.get_occupied_cells(
			shape_by_item_id[grid_entry.item_id].get_cells(), grid_entry.get_placement()
		)
		var item_frame := _find_frame(frames, item_cells)
		if item_frame != null:
			frame_by_instance_id[grid_entry.instance_id] = item_frame
			item_frame.status.filled_count += item_cells.size()
	for frame in frames:
		result.frame_statuses[frame.entry.instance_id] = frame.status
		_add_flat_bonus(result.flat_bonus, frame.status, type_config)
	result.framed_cell_count = _count_framed_cells(frames, grid_size)
	result.is_grid_full = result.framed_cell_count == grid_size.x * grid_size.y
	if result.is_grid_full:
		result.full_grid_bonus = type_config.full_grid_bonus

	for grid_entry in active_entries:
		if frame_by_item_id.has(grid_entry.item_id) or not shape_by_item_id.has(grid_entry.item_id):
			continue
		var bonus := StatBlock.new()
		var frame: _PlacedFrame = frame_by_instance_id.get(grid_entry.instance_id, null)
		if frame != null:
			_add_type_bonus(bonus, frame, type_config)
			frame.status.item_instance_ids.append(grid_entry.instance_id)
			result.frame_of_item[grid_entry.instance_id] = frame.entry.instance_id
		if result.is_grid_full:
			for definition in Stats.get_definitions():
				bonus.set_value(
					definition.key, bonus.get_value(definition.key) + result.full_grid_bonus
				)
		if frame != null or result.is_grid_full:
			result.item_bonuses[grid_entry.instance_id] = bonus
	return result


## Der Bonus des Typs auf seine Werte; mit voller Fläche dazu `complete_bonus`.
static func _add_type_bonus(
	bonus: StatBlock, frame: _PlacedFrame, type_config: FrameTypeConfig
) -> void:
	var type_def := frame.status.type_def
	if type_def.is_flat():
		return
	var value_bonus := type_config.get_value_bonus(type_def)
	if frame.status.is_complete:
		value_bonus += type_config.complete_bonus
	for stat_key in type_def.stats:
		bonus.set_value(stat_key, bonus.get_value(stat_key) + value_bonus)


## Der feste Bonus eines Typs mit Bonus je Feld aus dem Füllstand seiner Fläche.
static func _add_flat_bonus(
	flat_bonus: StatBlock, status: FrameStatus, type_config: FrameTypeConfig
) -> void:
	var type_def := status.type_def
	if not type_def.is_flat():
		return
	var value := type_config.get_flat_bonus(type_def, status.filled_count, status.is_complete)
	for stat_key in type_def.stats:
		flat_bonus.set_value(stat_key, flat_bonus.get_value(stat_key) + value)


static func _collect_frames(
	active_entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	frame_by_item_id: Dictionary[String, FrameDef],
	frame_types: Dictionary[String, String],
	type_config: FrameTypeConfig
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
		var type_def := FrameTypeRoll.resolve(grid_entry.instance_id, frame_types, type_config)
		frames.append(_PlacedFrame.create(grid_entry, type_def, bonus_cells))
	return frames


## Wie viele Felder des Rasters in der Fläche eines Rahmens liegen.
static func _count_framed_cells(frames: Array[_PlacedFrame], grid_size: Vector2i) -> int:
	var framed_count := 0
	for row in grid_size.y:
		for column in grid_size.x:
			var cell := Vector2i(column, row)
			for frame in frames:
				if frame.bonus_cells.has(cell):
					framed_count += 1
					break
	return framed_count


## Der erste Rahmen, in dessen Fläche das Item (diese Felder im Raster) komplett liegt; null, wenn
## es in keiner liegt.
static func _find_frame(
	frames: Array[_PlacedFrame], occupied_cells: Array[Vector2i]
) -> _PlacedFrame:
	for frame in frames:
		if _lies_completely_in(occupied_cells, frame.bonus_cells):
			return frame
	return null


static func _lies_completely_in(
	cells: Array[Vector2i], bonus_cells: Dictionary[Vector2i, bool]
) -> bool:
	for cell in cells:
		if not bonus_cells.has(cell):
			return false
	return true


## Ein Rahmen im Raster: Eintrag, seine Bonusfelder als Menge und Füllstand samt Typ.
class _PlacedFrame:
	extends RefCounted

	var entry: GridItemEntry
	var bonus_cells: Dictionary[Vector2i, bool] = {}
	var status: FrameStatus

	static func create(
		frame_entry: GridItemEntry, frame_type: FrameTypeDef, cells: Array[Vector2i]
	) -> _PlacedFrame:
		var placed_frame := _PlacedFrame.new()
		placed_frame.entry = frame_entry
		for cell in cells:
			placed_frame.bonus_cells[cell] = true
		placed_frame.status = FrameStatus.create(frame_entry.instance_id, cells.size(), frame_type)
		return placed_frame
