extends GutTest

# Portiert aus gridGeometry.test.ts (TheIdle): 4 der 10 Tests. `getShapeBounds` (1) und
# `pointerToGridPosition` (3) sind hier `GridGeometry.get_shape_bounds` und
# `pointer_to_grid_position`. Nicht portiert, weil Godot es übernimmt: `isPointerInside` (1 Test;
# welches Raster unter dem Zeiger liegt, entscheidet Godot: `_can_drop_data` wird nur am Raster
# unter der Maus aufgerufen) und `placeTooltip` (5 Tests; Godot setzt und begrenzt den Tooltip
# selbst). Der Zeiger und der Ursprung des Rasters sind `Vector2` (Pixel), Größen und Zellen
# `Vector2i` (x = Spalte, y = Zeile).
#
# Erwartete Zahlen sind von Hand aus der Formel der Referenz gerechnet:
#   Spalte = round((zeiger.x - ursprung.x) / zelle - breite / 2)
#   Zeile  = round((zeiger.y - ursprung.y) / zelle - höhe / 2)

const ORIGIN: Vector2 = Vector2(100, 50)
const CELL_SIZE_PX: float = 40.0


func _shape(rows: PackedStringArray) -> Array[Vector2i]:
	return ItemShape.parse_rows(rows)


# get_shape_bounds


func test_measures_width_and_height_of_a_shape() -> void:
	assert_eq(GridGeometry.get_shape_bounds(_shape(["XX", "XX", "XX"])), Vector2i(2, 3))
	assert_eq(GridGeometry.get_shape_bounds(_shape(["XXX", "X.X"])), Vector2i(3, 2))


# pointer_to_grid_position


func test_centers_a_2x2_item_on_the_pointer() -> void:
	# Zeiger genau in der Mitte der Zellen (1,1)-(2,2): Item beginnt bei (1,1).
	var pointer := Vector2(100 + 2 * 40, 50 + 2 * 40)

	var grid_position := GridGeometry.pointer_to_grid_position(
		pointer, ORIGIN, CELL_SIZE_PX, Vector2i(2, 2)
	)

	assert_eq(grid_position, Vector2i(1, 1))


func test_centers_a_single_cell_item_on_the_cell_under_the_pointer() -> void:
	var pointer := Vector2(100 + 3.5 * 40, 50 + 0.5 * 40)

	var grid_position := GridGeometry.pointer_to_grid_position(
		pointer, ORIGIN, CELL_SIZE_PX, Vector2i(1, 1)
	)

	assert_eq(grid_position, Vector2i(3, 0))


func test_can_return_positions_outside_the_grid() -> void:
	# Die Platzierungsprüfung (`check_placement`) lehnt sie ab, die Geometrie rechnet nur.
	var grid_position := GridGeometry.pointer_to_grid_position(
		Vector2(90, 40), ORIGIN, CELL_SIZE_PX, Vector2i(2, 2)
	)

	assert_eq(grid_position, Vector2i(-1, -1))


# Zusätze: Grenzfälle, die die Referenz nicht prüft


func test_a_rotated_shape_has_swapped_bounds() -> void:
	var tall_shape := _shape(["XX", "XX", "XX"])

	var turned_once := InventoryGrid.rotate_shape(tall_shape, 1)

	assert_eq(GridGeometry.get_shape_bounds(turned_once), Vector2i(3, 2))


func test_a_shape_without_cells_has_no_extent() -> void:
	var no_cells: Array[Vector2i] = []

	assert_eq(GridGeometry.get_shape_bounds(no_cells), Vector2i.ZERO)


func test_bounds_come_from_the_farthest_cell_not_the_cell_count() -> void:
	# ["XXX", "X.."] hat 4 Zellen, ist aber 3 breit und 2 hoch.
	assert_eq(GridGeometry.get_shape_bounds(_shape(["XXX", "X.."])), Vector2i(3, 2))


func test_centers_a_wide_item_on_the_pointer() -> void:
	# 3 Spalten, 2 Zeilen: Der Zeiger liegt 2,5 Zellen rechts und 2 Zellen unter dem Ursprung; die
	# halbe Breite ist 1,5, die halbe Höhe 1. Spalte 2,5 - 1,5 = 1, Zeile 2 - 1 = 1.
	var pointer := Vector2(100 + 2.5 * 40, 50 + 2.0 * 40)

	var grid_position := GridGeometry.pointer_to_grid_position(
		pointer, ORIGIN, CELL_SIZE_PX, Vector2i(3, 2)
	)

	assert_eq(grid_position, Vector2i(1, 1))


func test_centers_a_tall_item_on_the_pointer() -> void:
	# 1 Spalte, 3 Zeilen: Spalte 4,5 - 0,5 = 4, Zeile 4,5 - 1,5 = 3.
	var pointer := Vector2(100 + 4.5 * 40, 50 + 4.5 * 40)

	var grid_position := GridGeometry.pointer_to_grid_position(
		pointer, ORIGIN, CELL_SIZE_PX, Vector2i(1, 3)
	)

	assert_eq(grid_position, Vector2i(4, 3))


func test_a_half_cell_rounds_up_like_math_round() -> void:
	# 1x1-Item, Zeiger genau eine Zelle vom Ursprung: 40 / 40 - 0,5 = 0,5, und Math.round(0.5) ist 1.
	var pointer := Vector2(100 + 1.0 * 40, 50 + 1.0 * 40)

	var grid_position := GridGeometry.pointer_to_grid_position(
		pointer, ORIGIN, CELL_SIZE_PX, Vector2i(1, 1)
	)

	assert_eq(grid_position, Vector2i(1, 1))


func test_a_negative_half_cell_rounds_toward_zero_like_math_round() -> void:
	# Zeiger genau auf dem Ursprung: 0 / 40 - 0,5 = -0,5. Math.round(-0.5) ist 0 (JS rundet .5 immer
	# auf), roundi(-0.5) wäre -1.
	var grid_position := GridGeometry.pointer_to_grid_position(
		ORIGIN, ORIGIN, CELL_SIZE_PX, Vector2i(1, 1)
	)

	assert_eq(grid_position, Vector2i(0, 0))


func test_a_different_cell_size_scales_the_position() -> void:
	# Mit 44 px Zellen und dem Ursprung (0, 0): Zeiger bei (242, 154) = Mitte der Zelle (5, 3).
	var grid_position := GridGeometry.pointer_to_grid_position(
		Vector2(5.5 * 44, 3.5 * 44), Vector2.ZERO, 44.0, Vector2i(1, 1)
	)

	assert_eq(grid_position, Vector2i(5, 3))
