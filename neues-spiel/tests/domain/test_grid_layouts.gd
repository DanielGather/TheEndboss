extends GutTest

# Neu, ohne TS-Vorlage: GridLayouts (aktives Raster und Lager) und GridMove (Verschiebewunsch) sind
# in TheIdle Interfaces in inventoryGrid.ts, die Namen "active" und "storage" dort String-Literale.
# Hier ist `GridLayouts.GridName` ein Enum (Regel 4).


func test_create_keeps_both_grids() -> void:
	var active_entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]
	var storage_entries: Array[GridItemEntry] = [GridFixture.entry("b", "bar", 0, 0)]

	var layouts := GridLayouts.create(active_entries, storage_entries)

	assert_eq(GridFixture.describe(layouts.active_grid), ["a:square@0,0/0"])
	assert_eq(GridFixture.describe(layouts.storage_grid), ["b:bar@0,0/0"])


func test_each_grid_is_found_by_its_name() -> void:
	var active_entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]
	var storage_entries: Array[GridItemEntry] = [GridFixture.entry("b", "bar", 0, 0)]
	var layouts := GridLayouts.create(active_entries, storage_entries)

	assert_same(layouts.get_grid(GridLayouts.GridName.ACTIVE), layouts.active_grid)
	assert_same(layouts.get_grid(GridLayouts.GridName.STORAGE), layouts.storage_grid)


func test_replacing_a_grid_gives_new_layouts_and_leaves_the_old_ones_alone() -> void:
	var active_entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]
	var layouts := GridLayouts.create(active_entries, [])
	var new_storage: Array[GridItemEntry] = [GridFixture.entry("b", "bar", 0, 0)]

	var replaced := layouts.with_grid(GridLayouts.GridName.STORAGE, new_storage)

	assert_eq(GridFixture.describe(replaced.active_grid), ["a:square@0,0/0"])
	assert_eq(GridFixture.describe(replaced.storage_grid), ["b:bar@0,0/0"])
	assert_eq(layouts.storage_grid.size(), 0)
	assert_ne(replaced, layouts)


func test_a_move_names_the_instance_the_target_grid_and_the_placement() -> void:
	var move := GridMove.create("hat", GridLayouts.GridName.ACTIVE, GridFixture.placement(1, 2, 3))

	assert_eq(move.instance_id, "hat")
	assert_eq(move.target_grid, GridLayouts.GridName.ACTIVE)
	assert_eq(move.placement.get_position(), Vector2i(1, 2))
	assert_eq(move.placement.rotation_quarter_turns, 3)
