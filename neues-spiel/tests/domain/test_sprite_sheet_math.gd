extends GutTest

# Portiert aus spriteSheet.utils.ts (TheIdle, shared/sprites/): `sliceSheetFrames` (die Rechtecke),
# `frameIndexAtTime` und `animationDurationMs`. Die Referenz hat dazu keinen Test, alle Tests sind
# neu; erwartete Werte von Hand gerechnet. `loadPixelArtSheet` (Nearest-Neighbor beim Laden)
# entfällt: Der Standardfilter in project.godot ist Nearest. Das Zusammenbauen der `SpriteFrames`
# steht in `SpriteFramesBuilder` (tests/ui/test_sprite_frames_builder.gd).

# get_frame_rect: Bild n (1-basiert) liegt bei x = (n - 1) * frame_size, y = 0


func test_the_first_frame_starts_at_the_left_edge() -> void:
	assert_eq(SpriteSheetMath.get_frame_rect(1, 100), Rect2i(0, 0, 100, 100))


func test_frame_numbers_are_one_based() -> void:
	assert_eq(SpriteSheetMath.get_frame_rect(3, 100), Rect2i(200, 0, 100, 100))
	assert_eq(SpriteSheetMath.get_frame_rect(9, 100), Rect2i(800, 0, 100, 100))


func test_the_frame_size_decides_width_height_and_the_step() -> void:
	assert_eq(SpriteSheetMath.get_frame_rect(4, 24), Rect2i(72, 0, 24, 24))


# get_frame_rects: Reihenfolge der Liste bleibt, auch bei Lücken und Wiederholungen


func test_the_rects_follow_the_order_of_the_frame_numbers() -> void:
	var frame_numbers: Array[int] = [5, 6, 7, 8, 9]

	var rects := SpriteSheetMath.get_frame_rects(frame_numbers, 100)

	assert_eq(rects.size(), 5)
	for rect_index in rects.size():
		assert_eq(rects[rect_index], Rect2i(400 + rect_index * 100, 0, 100, 100))


func test_frames_may_skip_and_repeat() -> void:
	var frame_numbers: Array[int] = [4, 4, 2]

	var rects := SpriteSheetMath.get_frame_rects(frame_numbers, 100)

	assert_eq(rects[0].position.x, 300)
	assert_eq(rects[1].position.x, 300)
	assert_eq(rects[2].position.x, 100)


func test_an_empty_list_gives_no_rects() -> void:
	assert_eq(SpriteSheetMath.get_frame_rects([] as Array[int], 100).size(), 0)


# get_frame_count_in_sheet


func test_the_frame_count_is_the_sheet_width_divided_by_the_frame_size() -> void:
	assert_eq(SpriteSheetMath.get_frame_count_in_sheet(900, 100), 9)
	assert_eq(SpriteSheetMath.get_frame_count_in_sheet(1100, 100), 11)


func test_a_partial_frame_at_the_right_edge_does_not_count() -> void:
	assert_eq(SpriteSheetMath.get_frame_count_in_sheet(950, 100), 9)


# get_frame_index_at_time: Bildindex (0-basiert); nicht loopende Animationen bleiben auf dem
# letzten Bild


func test_the_index_advances_every_frame_duration_and_starts_at_zero() -> void:
	# Idle: 6 fps, ein Bild dauert 166,67 ms.
	assert_eq(SpriteSheetMath.get_frame_index_at_time(6, 6.0, true, 0.0), 0)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(6, 6.0, true, 166.0), 0)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(6, 6.0, true, 167.0), 1)


func test_a_looping_animation_wraps_around() -> void:
	# Walk: 8 Bilder, 10 fps, ein Bild dauert 100 ms: 150 ms = Index 1, 799 = 7, 800 = wieder 0.
	assert_eq(SpriteSheetMath.get_frame_index_at_time(8, 10.0, true, 150.0), 1)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(8, 10.0, true, 799.0), 7)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(8, 10.0, true, 800.0), 0)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(8, 10.0, true, 1250.0), 4)


func test_a_one_shot_animation_stays_on_the_last_frame() -> void:
	# Cast: 5 Bilder, 16 fps. Nach 312,5 ms ist sie vorbei und bleibt auf Index 4.
	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, false, 0.0), 0)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, false, 250.0), 4)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, false, 312.5), 4)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, false, 100000.0), 4)


func test_the_last_frame_is_reached_just_before_the_end_of_a_looping_animation() -> void:
	# 4 Bilder bei 8 fps (125 ms je Bild): 374 ms noch Index 2, 375 ms Index 3.
	assert_eq(SpriteSheetMath.get_frame_index_at_time(4, 8.0, true, 374.0), 2)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(4, 8.0, true, 375.0), 3)


# get_animation_duration_ms: frame_count / fps * 1000


func test_the_duration_of_the_wizard_clips() -> void:
	assert_almost_eq(SpriteSheetMath.get_animation_duration_ms(6, 6.0), 1000.0, 0.0001)
	assert_almost_eq(SpriteSheetMath.get_animation_duration_ms(8, 10.0), 800.0, 0.0001)
	assert_almost_eq(SpriteSheetMath.get_animation_duration_ms(5, 16.0), 312.5, 0.0001)
	assert_almost_eq(SpriteSheetMath.get_animation_duration_ms(4, 8.0), 500.0, 0.0001)


func test_a_clip_is_over_exactly_at_its_duration() -> void:
	# Der Cast der Spielfigur ist nach `get_animation_duration_ms` vorbei (WizardSprite.resolveState):
	# Dann steht der Index auf dem letzten Bild und bleibt dort.
	var duration_ms := SpriteSheetMath.get_animation_duration_ms(5, 16.0)

	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, false, duration_ms - 1.0), 4)
	assert_eq(SpriteSheetMath.get_frame_index_at_time(5, 16.0, true, duration_ms), 0)
