extends GutTest

# Neu, ohne TS-Vorlage: Die Referenz schneidet die Bilder mit `sliceSheetFrames` in Pixi-Texturen,
# hier baut `SpriteFramesBuilder` daraus `SpriteFrames` für einen `AnimatedSprite2D`. Er ist dünn:
# Die Rechnung (Rechtecke) steht in `SpriteSheetMath` (tests/domain/test_sprite_sheet_math.gd), er
# setzt sie nur in Godot-Objekte um. Getestet wird, was er verdrahtet: Namen, Reihenfolge der
# Bilder, Region je Bild, fps, loop.


func _build_sheet(frame_count: int) -> Texture2D:
	var image := Image.create(frame_count * 100, 100, false, Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(image)


func _build_clip(
	sheet: Texture2D, frame_numbers: Array[int], fps: float, loop: bool
) -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = sheet
	clip.frames = frame_numbers
	clip.fps = fps
	clip.loop = loop
	return clip


func _build_two_clips() -> Dictionary[StringName, SpriteClipDef]:
	var idle_sheet := _build_sheet(6)
	var cast_sheet := _build_sheet(9)
	var clips: Dictionary[StringName, SpriteClipDef] = {
		&"idle": _build_clip(idle_sheet, [1, 2, 3, 4, 5, 6], 6.0, true),
		&"cast": _build_clip(cast_sheet, [5, 6, 7, 8, 9], 16.0, false),
	}
	return clips


func test_every_clip_becomes_an_animation_of_that_name() -> void:
	var sprite_frames := SpriteFramesBuilder.build(_build_two_clips(), 100)

	assert_true(sprite_frames.has_animation(&"idle"))
	assert_true(sprite_frames.has_animation(&"cast"))
	assert_eq(sprite_frames.get_animation_names().size(), 2)


func test_the_default_animation_of_a_new_sprite_frames_is_gone() -> void:
	var sprite_frames := SpriteFramesBuilder.build(_build_two_clips(), 100)

	assert_false(sprite_frames.has_animation(&"default"))


func test_the_frame_count_is_the_length_of_the_frame_list() -> void:
	var sprite_frames := SpriteFramesBuilder.build(_build_two_clips(), 100)

	assert_eq(sprite_frames.get_frame_count(&"idle"), 6)
	assert_eq(sprite_frames.get_frame_count(&"cast"), 5)


func test_fps_and_loop_are_taken_from_the_clip() -> void:
	var sprite_frames := SpriteFramesBuilder.build(_build_two_clips(), 100)

	assert_eq(sprite_frames.get_animation_speed(&"idle"), 6.0)
	assert_true(sprite_frames.get_animation_loop(&"idle"))
	assert_eq(sprite_frames.get_animation_speed(&"cast"), 16.0)
	assert_false(sprite_frames.get_animation_loop(&"cast"))


func test_each_frame_is_a_region_of_the_sheet_in_the_order_of_the_list() -> void:
	var clips := _build_two_clips()
	var sprite_frames := SpriteFramesBuilder.build(clips, 100)

	for frame_index in 5:
		var atlas_texture := sprite_frames.get_frame_texture(&"cast", frame_index) as AtlasTexture
		assert_not_null(atlas_texture, "Bild %d ist keine AtlasTexture" % frame_index)
		if atlas_texture == null:
			continue
		assert_same(atlas_texture.atlas, clips[&"cast"].sheet)
		# Bild 5 + frame_index (1-basiert) liegt bei x = (Nummer - 1) * 100.
		assert_eq(atlas_texture.region, Rect2(400 + frame_index * 100, 0, 100, 100))


func test_every_frame_lasts_one_unit_so_the_speed_alone_sets_the_pace() -> void:
	var sprite_frames := SpriteFramesBuilder.build(_build_two_clips(), 100)

	for frame_index in sprite_frames.get_frame_count(&"idle"):
		assert_eq(sprite_frames.get_frame_duration(&"idle", frame_index), 1.0)


func test_no_clips_give_no_animations() -> void:
	var no_clips: Dictionary[StringName, SpriteClipDef] = {}

	var sprite_frames := SpriteFramesBuilder.build(no_clips, 100)

	assert_eq(sprite_frames.get_animation_names().size(), 0)
