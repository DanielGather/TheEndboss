extends WarlockBodyTestCase

# Portiert aus `createWarlockBossSprite` und `updateWarlockBossSprite` (warlock.visuals.ts,
# TheIdle), ohne TS-Test (die Referenz hat keinen). Der Körper des Boss: ein `AnimatedSprite2D` mit
# den Clips `walk` (Schleife), `cast`, `hurt` (je einmal) und `death` (einmal, bleibt liegen),
# gespiegelt nach Blickrichtung um den Anker (Körpermitte), im Stand Laufbild 1, ein neu ausgelöster
# Zustand beginnt von vorn. Welcher Zustand gilt, entscheidet die Domain (`WarlockAnimation`); die
# Szene zeigt ihn. Die Werte der Referenz: Skalierung 5, Anker (50, 46), Clips Laufen 8 Bilder bei
# 10 fps, Zauber 6 bei 12, Treffer 4 bei 14, Tod 7 bei 8.

# --- Aufbau ---


func test_the_body_starts_on_the_first_walk_frame_standing_still() -> void:
	var body := _body()

	assert_eq(body.get_animation_name(), &"walk")
	assert_eq(body.get_frame(), 0)
	assert_false(_sprite_of(body).is_playing())


func test_the_clips_are_built_from_the_visual_config() -> void:
	var frames := _sprite_of(_body()).sprite_frames

	assert_eq(frames.get_frame_count(&"walk"), 8)
	assert_eq(frames.get_frame_count(&"cast"), 6)
	assert_eq(frames.get_frame_count(&"hurt"), 4)
	assert_eq(frames.get_frame_count(&"death"), 7)
	assert_eq(frames.get_animation_speed(&"walk"), 10.0)
	assert_eq(frames.get_animation_speed(&"cast"), 12.0)
	assert_eq(frames.get_animation_speed(&"hurt"), 14.0)
	assert_eq(frames.get_animation_speed(&"death"), 8.0)


func test_only_walking_loops() -> void:
	var frames := _sprite_of(_body()).sprite_frames

	assert_true(frames.get_animation_loop(&"walk"))
	assert_false(frames.get_animation_loop(&"cast"))
	assert_false(frames.get_animation_loop(&"hurt"))
	assert_false(frames.get_animation_loop(&"death"))


func test_the_picture_hangs_on_its_anchor_with_the_scale_of_the_config() -> void:
	# Anker (50, 46): Das Bild liegt um diesen Punkt versetzt, die Körpermitte auf `position`.
	var sprite := _sprite_of(_body())

	assert_eq(sprite.offset, Vector2(-50.0, -46.0))
	assert_false(sprite.centered)
	assert_eq(sprite.scale, Vector2(5.0, 5.0))


# --- Zustände ---


func test_a_state_plays_its_clip_from_the_first_frame() -> void:
	var body := _body()

	body.show_state(CAST, true, false, true)

	assert_eq(body.get_animation_name(), &"cast")
	assert_eq(body.get_frame(), 0)
	assert_true(_sprite_of(body).is_playing())


func test_each_state_has_its_own_clip() -> void:
	var body := _body()

	body.show_state(HURT, true, false, true)
	assert_eq(body.get_animation_name(), &"hurt")

	body.show_state(WALK, true, false, false)
	assert_eq(body.get_animation_name(), &"walk")


func test_the_same_state_without_a_restart_keeps_the_picture_running() -> void:
	var body := _body()
	body.show_state(CAST, true, false, true)
	_sprite_of(body).set_frame_and_progress(3, 0.0)

	body.show_state(CAST, true, false, false)

	assert_eq(body.get_frame(), 3)


func test_a_restart_begins_the_same_clip_again() -> void:
	# Eine Welle zaubert, während noch das Geschoss gezaubert wird: Das Bild beginnt von vorn.
	var body := _body()
	body.show_state(CAST, true, false, true)
	_sprite_of(body).set_frame_and_progress(3, 0.0)

	body.show_state(CAST, true, false, true)

	assert_eq(body.get_frame(), 0)


func test_a_standing_walker_holds_the_first_frame() -> void:
	var body := _body()
	body.show_state(WALK, true, false, false)
	_sprite_of(body).set_frame_and_progress(4, 0.0)

	body.show_state(WALK, true, true, false)

	assert_eq(body.get_frame(), 0)
	assert_false(_sprite_of(body).is_playing())


func test_a_walker_that_starts_moving_again_plays_from_the_first_frame() -> void:
	var body := _body()
	body.show_state(WALK, true, true, false)

	body.show_state(WALK, true, false, false)

	assert_eq(body.get_animation_name(), &"walk")
	assert_eq(body.get_frame(), 0)
	assert_true(_sprite_of(body).is_playing())


func test_a_new_body_that_moves_at_once_starts_walking() -> void:
	# Der neue Körper hält Bild 1; bewegt sich der Boss gleich im ersten Frame, läuft das Bild los.
	var body := _body()

	body.show_state(WALK, true, false, false)

	assert_true(_sprite_of(body).is_playing())


func test_a_finished_one_shot_clip_is_not_played_again_while_the_state_lasts() -> void:
	# Der Zauber ist vorbei (das Bild steht auf dem letzten), die Domain hält den Zustand noch einen
	# Augenblick: Er wird nicht von vorn gespielt.
	var body := _body()
	body.show_state(CAST, true, false, true)
	_sprite_of(body).stop()
	_sprite_of(body).set_frame_and_progress(5, 0.0)

	body.show_state(CAST, true, false, false)

	assert_false(_sprite_of(body).is_playing())
	assert_eq(body.get_frame(), 5)


func test_a_finished_clip_after_holding_the_first_frame_is_not_played_again_either() -> void:
	var body := _body()
	body.show_state(WALK, true, true, false)
	body.show_state(CAST, true, false, true)
	_sprite_of(body).stop()
	_sprite_of(body).set_frame_and_progress(5, 0.0)

	body.show_state(CAST, true, false, false)

	assert_false(_sprite_of(body).is_playing())


func test_a_moving_walker_keeps_playing_without_a_restart() -> void:
	var body := _body()
	body.show_state(WALK, true, false, false)
	_sprite_of(body).set_frame_and_progress(5, 0.0)

	body.show_state(WALK, true, false, false)

	assert_eq(body.get_frame(), 5)


func test_a_cast_after_holding_plays() -> void:
	var body := _body()
	body.show_state(WALK, true, true, false)

	body.show_state(CAST, true, false, true)

	assert_true(_sprite_of(body).is_playing())
	assert_eq(body.get_animation_name(), &"cast")


func test_holding_comes_back_after_a_cast_when_the_boss_stands() -> void:
	var body := _body()
	body.show_state(CAST, true, false, true)

	body.show_state(WALK, true, true, false)

	assert_eq(body.get_animation_name(), &"walk")
	assert_eq(body.get_frame(), 0)
	assert_false(_sprite_of(body).is_playing())
