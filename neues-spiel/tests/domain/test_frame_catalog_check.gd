extends GutTest

# Neu, ohne TS-Vorlage (PRD Rahmenkatalog 3 und 6): `FrameCatalogCheck` sortiert Rahmen nach
# Katalog-Gruppe und prüft, ob ein Rahmen in mindestens einer Ausrichtung (4 Drehungen, gespiegelt
# oder nicht) ins aktive Raster passt. Seit 23.11.2026 (Daniel) zählt nur die Bonusfläche, die
# Rahmenfelder dürfen hinausragen.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _frame_item(
	frame_id: String,
	rows: PackedStringArray,
	group: FrameDef.CatalogGroup,
	sort_order: int,
	display_name: String = "Rahmen"
) -> GridEquipmentItemDef:
	var item := GridEquipmentItemDef.new()
	item.id = frame_id
	item.display_name = display_name
	item.shape = ItemShape.from_rows(rows)
	item.frame = FrameDef.new()
	item.frame.catalog_group = group
	item.frame.sort_order = sort_order
	return item


func _square_rows() -> PackedStringArray:
	return PackedStringArray(["XXX", "XOX", "XXX"])


func test_a_frame_that_fits_the_grid_fits_in_some_orientation() -> void:
	var shape := ItemShape.from_rows(_square_rows())

	assert_true(FrameCatalogCheck.fits_in_any_orientation(shape, Vector2i(3, 3)))


func test_a_wide_frame_fits_a_tall_grid_only_when_turned() -> void:
	# Die Fläche ist 5 Spalten x 1 Zeile (Felder 1, 3, 5 und die X dazwischen gehören zum Rahmen,
	# also O bei 1, 3, 5: Spanne 5); in 1 x 5 passt sie nur gedreht, in 4 x 4 gar nicht.
	var shape := ItemShape.from_rows(PackedStringArray([".X.X.X.", "XOXOXOX", ".X.X.X."]))

	assert_false(FrameCatalogCheck.fits_in_any_orientation(shape, Vector2i(4, 4)))
	assert_true(FrameCatalogCheck.fits_in_any_orientation(shape, Vector2i(1, 5)))
	assert_true(FrameCatalogCheck.fits_in_any_orientation(shape, Vector2i(5, 1)))


func test_a_frame_wider_than_the_grid_in_every_orientation_does_not_fit() -> void:
	# Die Fläche ist 9 Felder breit.
	var shape := ItemShape.from_rows(
		PackedStringArray(["XXXXXXXXXXX", "XOOOOOOOOOX", "XXXXXXXXXXX"])
	)

	assert_false(FrameCatalogCheck.fits_in_any_orientation(shape, Vector2i(8, 6)))


func test_a_shape_without_cells_does_not_fit() -> void:
	assert_false(FrameCatalogCheck.fits_in_any_orientation(ItemShape.new(), Vector2i(8, 6)))


func test_frames_are_sorted_by_group_then_sort_order_then_name() -> void:
	var items: Array[GridEquipmentItemDef] = [
		_frame_item("multi_1", _square_rows(), FrameDef.CatalogGroup.MULTI, 1, "M"),
		_frame_item("small_2", _square_rows(), FrameDef.CatalogGroup.SMALL, 2, "S2"),
		_frame_item("large_5", _square_rows(), FrameDef.CatalogGroup.LARGE, 5, "L5"),
		_frame_item("small_1_b", _square_rows(), FrameDef.CatalogGroup.SMALL, 1, "B"),
		_frame_item("small_1_a", _square_rows(), FrameDef.CatalogGroup.SMALL, 1, "A"),
		_frame_item("large_0", _square_rows(), FrameDef.CatalogGroup.LARGE, 0, "L0"),
	]

	var sorted_ids: Array[String] = []
	for item in FrameCatalogCheck.sort_frames(items):
		sorted_ids.append(item.id)

	assert_eq(
		sorted_ids,
		["large_0", "large_5", "small_1_a", "small_1_b", "small_2", "multi_1"] as Array[String]
	)


func test_sorting_does_not_change_the_given_list() -> void:
	var items: Array[GridEquipmentItemDef] = [
		_frame_item("b", _square_rows(), FrameDef.CatalogGroup.SMALL, 1),
		_frame_item("a", _square_rows(), FrameDef.CatalogGroup.LARGE, 1),
	]

	FrameCatalogCheck.sort_frames(items)

	assert_eq(items[0].id, "b")


func test_the_report_names_cells_and_fit_of_every_frame() -> void:
	var items: Array[GridEquipmentItemDef] = [
		_frame_item("square", _square_rows(), FrameDef.CatalogGroup.SMALL, 1, "Quadrat"),
		_frame_item(
			"huge",
			PackedStringArray(["XXXXXXXXXXX", "XOOOOOOOOOX", "XXXXXXXXXXX"]),
			FrameDef.CatalogGroup.LARGE,
			1,
			"Riese"
		),
	]

	var lines := FrameCatalogCheck.build_report(items, Vector2i(8, 6))

	assert_eq(lines.size(), 2)
	assert_string_contains(lines[0], "Riese")
	assert_string_contains(lines[0], "24 Rahmenfelder")
	assert_string_contains(lines[0], "9 Bonusfelder")
	assert_string_contains(lines[0], "passt NICHT")
	assert_string_contains(lines[1], "Quadrat")
	assert_string_contains(lines[1], "8 Rahmenfelder")
	assert_string_contains(lines[1], "1 Bonusfelder")
	assert_string_contains(lines[1], "passt in 8 x 6")


func test_every_frame_of_the_real_catalog_fits_the_active_grid() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var frames: Array[GridEquipmentItemDef] = []
	for item in content.items:
		if item is GridEquipmentItemDef and item.frame != null:
			frames.append(item)

	assert_eq(frames.size(), 19)
	for frame_item in frames:
		assert_true(
			FrameCatalogCheck.fits_in_any_orientation(
				frame_item.shape, content.inventory_grid_config.active_grid_size
			),
			frame_item.id
		)
