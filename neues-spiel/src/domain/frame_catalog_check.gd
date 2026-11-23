class_name FrameCatalogCheck
extends RefCounted
## Reine Hilfen für den Rahmenkatalog des Juweliers (PRD Rahmenkatalog 3 und 6): Rahmen nach
## Katalog-Gruppe sortieren und prüfen, ob ein Rahmen ins aktive Raster passt. Für das Dev-Werkzeug
## "Alle Rahmen prüfen" und die Reihenfolge im Juwelier-Fenster; ohne Seiteneffekte.


## Die Rahmen nach Gruppe (Groß, Klein, Mehrfach), dann `sort_order`, dann Name. Die übergebene
## Liste bleibt unverändert.
static func sort_frames(frame_items: Array[GridEquipmentItemDef]) -> Array[GridEquipmentItemDef]:
	var sorted_items: Array[GridEquipmentItemDef] = frame_items.duplicate()
	sorted_items.sort_custom(_is_listed_before)
	return sorted_items


## Passt die Form in mindestens einer Ausrichtung (4 Drehungen, gespiegelt oder nicht) in ein leeres
## Raster dieser Größe? Bei einem Rahmen zählt nur die Bonusfläche, die Rahmenfelder dürfen
## hinausragen (Daniel 23.11.2026); die Fläche liegt dazu in der Ecke oben links.
static func fits_in_any_orientation(shape: ItemShape, grid_size: Vector2i) -> bool:
	var frame_cells := shape.get_cells()
	if frame_cells.is_empty():
		return false

	var bonus_cells := shape.get_bonus_cells()
	for quarter_turns in InventoryGrid.ROTATIONS:
		for is_mirrored: bool in [false, true]:
			var footprint := ShapeUtil.transform_bonus_cells(
				frame_cells, bonus_cells, quarter_turns, is_mirrored
			)
			if bonus_cells.is_empty():
				footprint = ShapeUtil.transform_cells(frame_cells, quarter_turns, is_mirrored)
			var corner := Vector2i(footprint[0])
			for cell in footprint:
				corner = Vector2i(mini(corner.x, cell.x), mini(corner.y, cell.y))
			var placement := GridPlacement.create(-corner.x, -corner.y, quarter_turns, is_mirrored)
			var shapes: Dictionary[String, ItemShape] = {}
			var outcome := InventoryGrid.check_placement(
				[], grid_size, shapes, frame_cells, placement, "", bonus_cells
			)
			if outcome.is_ok:
				return true
	return false


## Eine Zeile je Rahmen für die Konsole: Name, Zahl der Rahmen- und Bonusfelder und ob er ins
## aktive Raster passt. Die Reihenfolge ist die des Katalogs.
static func build_report(
	frame_items: Array[GridEquipmentItemDef], grid_size: Vector2i
) -> Array[String]:
	var lines: Array[String] = []
	for frame_item in sort_frames(frame_items):
		var fit_text := "passt in %d x %d" % [grid_size.x, grid_size.y]
		if not fits_in_any_orientation(frame_item.shape, grid_size):
			fit_text = "passt NICHT ins aktive Raster (%d x %d)" % [grid_size.x, grid_size.y]
		lines.append(
			(
				"%s: %d Rahmenfelder, %d Bonusfelder, %s"
				% [
					frame_item.display_name,
					frame_item.shape.get_cells().size(),
					frame_item.shape.get_bonus_cells().size(),
					fit_text
				]
			)
		)
	return lines


static func _is_listed_before(first: GridEquipmentItemDef, second: GridEquipmentItemDef) -> bool:
	if first.frame.catalog_group != second.frame.catalog_group:
		return first.frame.catalog_group < second.frame.catalog_group
	if first.frame.sort_order != second.frame.sort_order:
		return first.frame.sort_order < second.frame.sort_order
	return first.display_name < second.display_name
