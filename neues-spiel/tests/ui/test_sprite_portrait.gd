extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 5): `SpritePortrait` zeigt einen Clip einer
# Figur in einem Control. Es ruht auf dem ersten Bild und spielt nur, solange `playing` an ist;
# danach steht es wieder auf dem ersten Bild. Pixel bleiben scharf (Nearest).

var _portrait: SpritePortrait
var _clip: SpriteClipDef


func before_each() -> void:
	_clip = SpriteClipDef.new()
	_clip.sheet = load("res://assets/boss/Warlock_Walk.png")
	_clip.frames = [1, 2, 3, 4, 5, 6, 7, 8] as Array[int]
	_clip.fps = 10.0
	_portrait = SpritePortrait.new()
	_portrait.custom_minimum_size = Vector2(200, 200)
	add_child_autofree(_portrait)


func test_without_a_clip_it_shows_nothing_and_does_not_play() -> void:
	assert_null(_portrait.get_clip())
	assert_false(_portrait.playing)


func test_a_clip_rests_on_its_first_frame() -> void:
	_portrait.show_clip(_clip, 100)

	await wait_seconds(0.25)

	assert_eq(_portrait.get_frame_index(), 0)


func test_playing_runs_through_the_frames() -> void:
	_portrait.show_clip(_clip, 100)

	_portrait.playing = true
	await wait_seconds(0.35)

	assert_gt(_portrait.get_frame_index(), 0)


func test_stopping_returns_to_the_first_frame() -> void:
	_portrait.show_clip(_clip, 100)
	_portrait.playing = true
	await wait_seconds(0.35)

	_portrait.playing = false

	assert_eq(_portrait.get_frame_index(), 0)


func test_the_pixels_stay_sharp() -> void:
	assert_eq(_portrait.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_the_frame_is_scaled_by_whole_numbers_to_fit() -> void:
	assert_eq(SpritePortrait.compute_scale(Vector2(250, 180), 100), 1.0)
	assert_eq(SpritePortrait.compute_scale(Vector2(420, 230), 100), 2.0)
	assert_eq(SpritePortrait.compute_scale(Vector2(60, 60), 100), 0.6, "kleiner als ein Bild")


func test_a_fixed_pixel_scale_wins_over_the_fit() -> void:
	_portrait.show_clip(_clip, 100, 4.0)

	assert_eq(_portrait.get_draw_scale(), 4.0)


func test_without_a_fixed_scale_the_frame_fits() -> void:
	_portrait.size = Vector2(250, 220)

	_portrait.show_clip(_clip, 100)

	assert_eq(_portrait.get_draw_scale(), 2.0)


func test_a_resting_portrait_does_not_run_every_frame() -> void:
	# Godot schaltet `_process` beim Eintritt in den Baum von selbst ein; ohne Clip liefe es ins Leere.
	assert_false(_portrait.is_processing())
