extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 6 Tests: "planGridMove". Wie in der Referenz laufen
# sie mit den echten Items (iron_hat 2 x 2, copper_boots ein L) und den echten Rastergrößen aus
# `game_content.tres`.
#
# Unterschiede zur Referenz: `plan_grid_move` bekommt `GameContent` (Formen und Rastergrößen) statt
# `shapeOf` mit Default und gibt ein `Outcome` zurück; Erfolg ist ein `GridMovePlan` mit dem neuen
# Besitz. Die Raster heißen `GridLayouts.GridName.ACTIVE` und `.STORAGE` statt "active"/"storage".
# Zusätze am Ende: Fälle, die die Referenz nicht prüft.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent
var _holdings: ItemHoldings


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(_content, "%s lässt sich nicht als GameContent laden" % GAME_CONTENT_PATH)


func before_each() -> void:
	var storage_entries: Array[GridItemEntry] = [
		GridFixture.entry("hat", "iron_hat", 0, 0), GridFixture.entry("boots", "copper_boots", 2, 0)
	]
	_holdings = ItemHoldings.create([], storage_entries)


func _move(
	instance_id: String, target_grid: GridLayouts.GridName, column: int, row: int, turns: int = 0
) -> GridMove:
	return GridMove.create(instance_id, target_grid, GridFixture.placement(column, row, turns))


func _plan(move: GridMove) -> Outcome:
	return InventoryGrid.plan_grid_move(_holdings, move, _content)


func test_an_item_moves_from_storage_into_the_active_grid() -> void:
	var result := _plan(_move("hat", GridLayouts.GridName.ACTIVE, 1, 1))

	assert_true(result.is_ok)
	var plan := result as GridMovePlan
	assert_not_null(plan)
	if plan == null:
		return
	assert_eq(GridFixture.describe(plan.resulting_holdings.active_grid), ["hat:iron_hat@1,1/0"])
	assert_eq(
		GridFixture.describe(plan.resulting_holdings.storage_grid), ["boots:copper_boots@2,0/0"]
	)


func test_an_item_moves_within_the_same_grid_and_ignores_its_own_old_cells() -> void:
	var result := _plan(_move("hat", GridLayouts.GridName.STORAGE, 0, 1))

	assert_true(result.is_ok)


func test_an_overlap_in_the_target_grid_is_rejected() -> void:
	var result := _plan(_move("hat", GridLayouts.GridName.STORAGE, 1, 0, 1))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OVERLAP)


func test_a_target_that_sticks_out_of_the_active_grid_is_rejected() -> void:
	var active_size := _content.inventory_grid_config.active_grid_size

	var result := _plan(
		_move("hat", GridLayouts.GridName.ACTIVE, active_size.x - 1, active_size.y - 1)
	)

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_an_unknown_instance_is_rejected() -> void:
	var result := _plan(_move("ghost", GridLayouts.GridName.ACTIVE, 0, 0))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_ITEM_NOT_FOUND)


func test_the_input_holdings_are_not_mutated() -> void:
	_plan(_move("hat", GridLayouts.GridName.ACTIVE, 0, 0))

	assert_eq(_holdings.active_grid.size(), 0)
	assert_eq(
		GridFixture.describe(_holdings.storage_grid),
		["hat:iron_hat@0,0/0", "boots:copper_boots@2,0/0"]
	)


# Zusätze: Fälle ohne TS-Vorlage


func test_an_item_moves_from_the_active_grid_back_into_storage() -> void:
	var active_entries: Array[GridItemEntry] = [GridFixture.entry("hat", "iron_hat", 0, 0)]
	_holdings = ItemHoldings.create(active_entries, [])

	var result := _plan(_move("hat", GridLayouts.GridName.STORAGE, 5, 5))

	assert_true(result.is_ok)
	var plan := result as GridMovePlan
	if plan == null:
		return
	assert_eq(GridFixture.describe(plan.resulting_holdings.active_grid), [] as Array[String])
	assert_eq(GridFixture.describe(plan.resulting_holdings.storage_grid), ["hat:iron_hat@5,5/0"])


func test_the_moved_item_keeps_its_ids_and_takes_the_new_rotation() -> void:
	var result := _plan(_move("boots", GridLayouts.GridName.ACTIVE, 0, 0, 2))

	var plan := result as GridMovePlan
	assert_not_null(plan)
	if plan == null:
		return
	assert_eq(
		GridFixture.describe(plan.resulting_holdings.active_grid), ["boots:copper_boots@0,0/2"]
	)


func test_an_item_without_a_shape_cannot_be_moved() -> void:
	var storage_entries: Array[GridItemEntry] = [GridFixture.entry("g", "ghost", 0, 0)]
	_holdings = ItemHoldings.create([], storage_entries)

	var result := _plan(_move("g", GridLayouts.GridName.ACTIVE, 0, 0))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_UNKNOWN_ITEM)
