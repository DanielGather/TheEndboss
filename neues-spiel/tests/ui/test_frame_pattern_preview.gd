extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 9.4): Die Formvorschau zeigt den Keilrahmen. Erwartet (PRD
# Abschnitt 7): 11 Rahmenfelder, 9 Bonusfelder. Seit 23.11.2026 (Daniel) zeichnet sie nur die Fläche
# wie im Raster: Spalten 1 bis 4, Zeilen 1 bis 3 der Form, also 4 x 3 Felder.

const WEDGE_PATH: String = "res://src/config/items/copper_wedge_frame.tres"
const FRAME_UI_CONFIG_PATH: String = "res://src/config/frame_ui_config.tres"


func _build_preview() -> FramePatternPreview:
	var preview := FramePatternPreview.new()
	preview.ui_config = load(FRAME_UI_CONFIG_PATH) as FrameUiConfig
	return add_child_autofree(preview) as FramePatternPreview


func test_it_shows_the_cells_of_the_wedge_frame() -> void:
	var preview := _build_preview()

	preview.show_shape((load(WEDGE_PATH) as GridEquipmentItemDef).shape)

	assert_eq(preview.get_frame_cells().size(), 11)
	assert_eq(preview.get_bonus_cells().size(), 9)


func test_its_size_is_the_area_of_4_by_3_cells() -> void:
	var preview := _build_preview()
	var cell_edge := float(preview.ui_config.preview_cell_size_px)

	preview.show_shape((load(WEDGE_PATH) as GridEquipmentItemDef).shape)

	assert_eq(preview.custom_minimum_size, Vector2(4.0 * cell_edge, 3.0 * cell_edge))


func test_a_shape_without_bonus_cells_shows_only_its_cells() -> void:
	var preview := _build_preview()

	preview.show_shape(ItemShape.from_rows(PackedStringArray(["XX", "XX"])))

	assert_eq(preview.get_frame_cells().size(), 4)
	assert_true(preview.get_bonus_cells().is_empty())


func test_showing_a_new_shape_replaces_the_old_one() -> void:
	var preview := _build_preview()
	preview.show_shape((load(WEDGE_PATH) as GridEquipmentItemDef).shape)

	preview.show_shape(ItemShape.from_rows(PackedStringArray(["X"])))

	assert_eq(preview.get_frame_cells().size(), 1)
	assert_true(preview.get_bonus_cells().is_empty())
