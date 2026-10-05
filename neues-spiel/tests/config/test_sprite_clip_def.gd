extends GutTest

# Portiert aus `WizardClipDef` (wizard.config.ts, TheIdle): ein Clip ist Datei, Bildnummern
# (1-basiert, in Abspielreihenfolge), fps und loop. Neu gegenüber der Referenz: Die Datei ist eine
# `Texture2D` statt eines Pfads, und `validate()` prüft, dass jede Bildnummer im Sheet liegt (die
# Referenz schneidet blind und liefert dann ein leeres Bild). Eine `SpriteClipDef` steht als
# Sub-Resource in den Configs der Figuren; die echten Clips prüfen deren Tests
# (`test_wizard_sprite_config.gd`).


func _build_sheet(frame_count: int, frame_size: int = 100) -> Texture2D:
	var image := Image.create(frame_count * frame_size, frame_size, false, Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(image)


func _build_clip(frame_numbers: Array[int], frame_count: int = 9) -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = _build_sheet(frame_count)
	clip.frames = frame_numbers
	clip.fps = 10.0
	clip.loop = true
	return clip


func test_a_valid_clip_has_no_problems() -> void:
	var clip := _build_clip([1, 2, 3, 4, 5, 6, 7, 8, 9])

	assert_eq(clip.validate(100), [] as Array[String])


func test_a_clip_may_use_only_a_part_of_the_sheet() -> void:
	# Cast: nur die Schussphase, Bilder 5 bis 9.
	var clip := _build_clip([5, 6, 7, 8, 9])

	assert_eq(clip.validate(100), [] as Array[String])


func test_a_missing_sheet_is_reported() -> void:
	var clip := _build_clip([1])
	clip.sheet = null

	assert_string_contains(" ".join(clip.validate(100)), "sheet")


func test_an_empty_frame_list_is_reported() -> void:
	var clip := _build_clip([])

	assert_string_contains(" ".join(clip.validate(100)), "frames")


func test_frame_number_zero_is_reported_because_numbers_start_at_one() -> void:
	var clip := _build_clip([0, 1])

	var problems := " ".join(clip.validate(100))

	assert_string_contains(problems, "frames[0]")
	assert_string_contains(problems, "0")


func test_a_frame_number_beyond_the_sheet_is_reported() -> void:
	# Das Sheet hat 4 Bilder; Bild 5 gibt es nicht.
	var clip := _build_clip([1, 2, 5], 4)

	var problems := clip.validate(100)

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "frames[2]")
	assert_string_contains(problems[0], "5")


func test_the_last_frame_of_the_sheet_is_valid() -> void:
	var clip := _build_clip([4], 4)

	assert_eq(clip.validate(100), [] as Array[String])


func test_a_fps_that_is_not_positive_and_finite_is_reported() -> void:
	for invalid_fps: float in [0.0, -1.0, NAN, INF]:
		var clip := _build_clip([1])
		clip.fps = invalid_fps

		assert_string_contains(" ".join(clip.validate(100)), "fps", "fps %s" % invalid_fps)


func test_a_sheet_that_is_no_multiple_of_the_frame_size_is_reported() -> void:
	# 950 px breit: Entweder ist die Bildgröße falsch oder das Sheet.
	var clip := SpriteClipDef.new()
	clip.sheet = ImageTexture.create_from_image(Image.create(950, 100, false, Image.FORMAT_RGBA8))
	clip.frames = [1]
	clip.fps = 10.0

	assert_string_contains(" ".join(clip.validate(100)), "Vielfaches")


func test_a_sheet_that_is_too_flat_for_the_frame_size_is_reported() -> void:
	var clip := SpriteClipDef.new()
	clip.sheet = ImageTexture.create_from_image(Image.create(900, 50, false, Image.FORMAT_RGBA8))
	clip.frames = [1]
	clip.fps = 10.0

	assert_string_contains(" ".join(clip.validate(100)), "Höhe")


func test_a_frame_size_that_is_not_positive_is_reported() -> void:
	var clip := _build_clip([1])

	assert_string_contains(" ".join(clip.validate(0)), "frame_size")
