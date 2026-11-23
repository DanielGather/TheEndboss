extends GutTest

# Neu (Daniel 23.11.2026): Liegt jedes Feld des aktiven Rasters in einer Rahmen-Fläche, zeigt die
# Rahmen-Schicht eine goldene Umrandung um das Raster, die pulsiert (glänzt).


func _build_layer() -> FrameBonusLayer:
	var layer := FrameBonusLayer.new()
	add_child_autofree(layer)
	layer.configure(
		32, Vector2.ZERO, load("res://src/config/frame_ui_config.tres") as FrameUiConfig
	)
	return layer


func test_a_fully_framed_grid_gets_a_pulsing_golden_border() -> void:
	var layer := _build_layer()

	layer.show_full_grid(true, Vector2i(8, 6))

	assert_true(layer.is_grid_full)
	assert_true(layer.is_glowing())


func test_the_border_goes_away_when_the_grid_is_no_longer_full() -> void:
	var layer := _build_layer()
	layer.show_full_grid(true, Vector2i(8, 6))

	layer.show_full_grid(false, Vector2i(8, 6))

	assert_false(layer.is_grid_full)
	assert_false(layer.is_glowing())


func test_the_glow_runs_again_after_the_layer_was_moved_in_the_tree() -> void:
	var layer := _build_layer()
	layer.show_full_grid(true, Vector2i(8, 6))
	var parent := layer.get_parent()

	parent.remove_child(layer)
	parent.add_child(layer)

	assert_true(layer.is_glowing())
