extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.1 und 3.4, Etappe 2): Im aktiven Raster
# liegen Rahmen als Umrandung. Ein Rahmen belegt dort keine Felder; nur seine Bonusfläche zählt:
# Sie muss ganz im Raster liegen (die Rahmenfelder dürfen hinausragen) und darf die Fläche keines
# anderen Rahmens berühren. Items und Rahmen stören sich nicht. Im Lager und in Taschen belegt ein
# Rahmen seit 23.11.2026 (Daniel) seine Bonusfläche, und Items stören sie dort. Formen: Achteck
# 4 × 4 mit der Fläche 2 × 2 bei (1, 1), Ring 1 Feld, Eisenhelm 2 × 2; aktives Raster 8 × 6.

const OCTAGON := "copper_octagon_frame"
const RING := "copper_ring"
const HAT := "iron_hat"
const GRID := Vector2i(8, 6)

var _content: GameContent
var _shapes: Dictionary[String, ItemShape]


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent
	_shapes = _content.get_item_shapes_by_item_id()


func _entry(instance_id: String, item_id: String, column: int, row: int) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, 0)


func _check(
	entries: Array[GridItemEntry], item_id: String, column: int, row: int, outline: bool = true
) -> Outcome:
	var shape := _shapes[item_id]
	return InventoryGrid.check_placement(
		entries,
		GRID,
		_shapes,
		shape.get_cells(),
		GridPlacement.create(column, row, 0),
		"",
		shape.get_bonus_cells(),
		outline
	)


func _all_rings() -> Array[GridItemEntry]:
	var rings: Array[GridItemEntry] = []
	for row in GRID.y:
		for column in GRID.x:
			rings.append(_entry("ring-%d-%d" % [column, row], RING, column, row))
	return rings


func test_an_item_may_lie_on_the_cells_of_a_frame_in_the_active_grid() -> void:
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]

	assert_true(_check(entries, RING, 1, 0).is_ok, "Rahmenfeld")
	assert_true(_check(entries, HAT, 1, 1).is_ok, "Bonusfläche")
	assert_true(_check(entries, RING, 1, 0, false).is_ok, "im Lager: Rahmenfeld ist frei")
	assert_eq(_check(entries, RING, 1, 1, false).code, ErrorCodes.GRID_OVERLAP, "im Lager: Fläche")


func test_a_frame_may_be_laid_over_items() -> void:
	var entries: Array[GridItemEntry] = [_entry("hat", HAT, 1, 1), _entry("ring", RING, 0, 1)]

	assert_true(_check(entries, OCTAGON, 0, 0).is_ok)


func test_two_frame_areas_must_not_overlap() -> void:
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]

	assert_eq(_check(entries, OCTAGON, 1, 1).code, ErrorCodes.GRID_FRAME_OVERLAP)
	assert_true(_check(entries, OCTAGON, 2, 0).is_ok, "nur die Rahmenfelder liegen übereinander")


func test_only_the_area_must_lie_inside_the_grid() -> void:
	var empty: Array[GridItemEntry] = []

	assert_true(_check(empty, OCTAGON, -1, -1).is_ok, "die Fläche liegt in der Ecke")
	assert_eq(_check(empty, OCTAGON, -2, 0).code, ErrorCodes.GRID_OUT_OF_BOUNDS)
	assert_true(_check(empty, OCTAGON, -1, -1, false).is_ok, "im Lager ebenso")


func test_a_frame_finds_a_place_in_a_grid_full_of_items() -> void:
	var placement := InventoryGrid.find_first_fit(_all_rings(), GRID, _shapes, OCTAGON, true)

	assert_not_null(placement)
	assert_eq([placement.column, placement.row], [-1, -1], "Fläche oben links, Rahmen ragt hinaus")
	assert_null(InventoryGrid.find_first_fit(_all_rings(), GRID, _shapes, OCTAGON, false))


func test_an_item_finds_a_place_on_the_cells_of_a_frame() -> void:
	# Seit 23.11.2026 (Daniel) nie halb in einer Fläche: Bei (0, 0) bis (2, 0) läge der Hut halb in
	# der Fläche (1, 1) bis (2, 2), bei (3, 0) ganz daneben, auf dem Rahmenfeld (3, 1).
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]

	var placement := InventoryGrid.find_first_fit(entries, GRID, _shapes, HAT, true)

	assert_eq([placement.column, placement.row], [3, 0])


func test_frames_occupy_no_cells_in_the_active_grid() -> void:
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0), _entry("hat", HAT, 1, 1)]

	assert_eq(InventoryGrid.count_occupied_cells(entries, _shapes, true), 4)
	assert_eq(InventoryGrid.count_occupied_cells(entries, _shapes, false), 8, "Fläche + Hut")


func test_only_the_active_grid_has_frames_as_outline() -> void:
	var config := _content.inventory_grid_config

	assert_true(config.get_container_def(GridLayouts.GridName.ACTIVE).frames_as_outline)
	assert_false(config.get_container_def(GridLayouts.GridName.STORAGE).frames_as_outline)


func test_moving_a_frame_into_the_active_grid_over_items_works() -> void:
	var active: Array[GridItemEntry] = [_entry("hat", HAT, 1, 1), _entry("ring", RING, 0, 1)]
	var storage: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]
	var holdings := ItemHoldings.create(active, storage)
	var move := GridMove.create("frame", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))

	var plan := InventoryGrid.plan_grid_move(holdings, move, _content)

	assert_true(plan.is_ok, plan.message)


func test_moving_an_item_onto_the_area_of_a_frame_in_the_storage_is_refused() -> void:
	var storage: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0), _entry("ring", RING, 6, 6)]
	var holdings := ItemHoldings.create([], storage)
	var onto_area := GridMove.create(
		"ring", GridLayouts.GridName.STORAGE, GridPlacement.create(1, 1, 0)
	)
	var onto_frame_cell := GridMove.create(
		"ring", GridLayouts.GridName.STORAGE, GridPlacement.create(1, 0, 0)
	)

	assert_eq(
		InventoryGrid.plan_grid_move(holdings, onto_area, _content).code, ErrorCodes.GRID_OVERLAP
	)
	assert_true(InventoryGrid.plan_grid_move(holdings, onto_frame_cell, _content).is_ok)


func test_the_active_container_puts_a_frame_over_items() -> void:
	var container := ItemContainer.create(
		_content.inventory_grid_config.get_container_def(GridLayouts.GridName.ACTIVE), _all_rings()
	)

	var insertion := container.insert_entry(
		_entry("frame", OCTAGON, 0, 0), _content, InstanceIdSource.create("t", 0)
	)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(container.count_occupied_cells(_content), 48, "der Rahmen zählt nicht")


func test_loading_keeps_items_on_frame_cells_and_frames_in_place() -> void:
	var layouts := GridLayouts.create(
		[_entry("frame", OCTAGON, 0, 0), _entry("ring", RING, 1, 0)] as Array[GridItemEntry],
		[] as Array[GridItemEntry]
	)

	assert_same(InventoryGrid.repair_grid_layouts(layouts, _content), layouts, "nichts zu tun")


func test_loading_moves_a_frame_whose_area_overlaps_another() -> void:
	var layouts := GridLayouts.create(
		[_entry("a", OCTAGON, 0, 0), _entry("b", OCTAGON, 1, 1)] as Array[GridItemEntry],
		[] as Array[GridItemEntry]
	)

	var repaired := InventoryGrid.repair_grid_layouts(layouts, _content)

	assert_eq(repaired.active_grid[0].instance_id, "a")
	var moved := repaired.active_grid[1]
	assert_eq(moved.instance_id, "b")
	assert_ne([moved.column, moved.row], [1, 1], "an der ersten freien Stelle")
	assert_true(
		(
			_check(
				[repaired.active_grid[0]] as Array[GridItemEntry], OCTAGON, moved.column, moved.row
			)
			. is_ok
		)
	)


# Neu (Daniel 23.11.2026): Im aktiven Raster liegt ein Item ganz in einer Fläche oder ganz daneben.
# Achteck bei 0, 0: Fläche (1, 1) bis (2, 2). Hut 2 x 2.
func test_an_item_half_in_an_area_is_refused() -> void:
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]

	assert_eq(_check(entries, HAT, 2, 1).code, ErrorCodes.GRID_FRAME_PARTIAL)
	assert_true(_check(entries, HAT, 1, 1).is_ok, "ganz in der Fläche")
	assert_true(_check(entries, HAT, 3, 1).is_ok, "ganz daneben")


func test_a_frame_that_would_enclose_an_item_only_halfway_is_refused() -> void:
	var entries: Array[GridItemEntry] = [_entry("hat", HAT, 2, 1)]

	assert_eq(_check(entries, OCTAGON, 0, 0).code, ErrorCodes.GRID_FRAME_PARTIAL)
	assert_true(_check(entries, OCTAGON, 1, 0).is_ok, "Hut ganz in der Fläche")


func test_the_first_fit_never_puts_an_item_half_into_an_area() -> void:
	# Fläche bei (1, 1) bis (2, 2); der Hut passt oben links nur ganz hinein oder ganz daneben.
	var entries: Array[GridItemEntry] = [_entry("frame", OCTAGON, 0, 0)]

	var placement := InventoryGrid.find_first_fit(entries, GRID, _shapes, HAT, true)

	var cells := InventoryGrid.get_occupied_cells(_shapes[HAT].get_cells(), placement)
	var area := InventoryGrid.get_bonus_cells(
		_shapes[OCTAGON].get_cells(),
		_shapes[OCTAGON].get_bonus_cells(),
		GridPlacement.create(0, 0, 0)
	)
	var inside := 0
	for cell in cells:
		if area.has(cell):
			inside += 1
	assert_true(inside == 0 or inside == cells.size(), "ganz oder gar nicht: %d" % inside)
