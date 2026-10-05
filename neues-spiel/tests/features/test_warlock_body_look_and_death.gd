extends WarlockBodyTestCase

# Portiert aus `updateWarlockBossSprite` (warlock.visuals.ts, TheIdle), ohne TS-Test: Blickrichtung
# (gespiegelt um den Anker) und Tod des Körpers; Aufbau und Zustände in `test_warlock_body.gd`.

# --- Blickrichtung ---


func test_a_boss_looking_right_is_not_mirrored() -> void:
	var body := _body()

	body.show_state(WALK, true, false, false)

	assert_eq(_sprite_of(body).scale, Vector2(5.0, 5.0))
	assert_true(body.is_facing_right())


func test_a_boss_looking_left_is_mirrored_around_the_anchor() -> void:
	# Negative Breite spiegelt um den Ursprung der Szene (die Körpermitte), nicht um die Bildmitte.
	var body := _body()

	body.show_state(WALK, false, false, false)

	assert_eq(_sprite_of(body).scale, Vector2(-5.0, 5.0))
	assert_eq(_sprite_of(body).offset, Vector2(-50.0, -46.0))
	assert_false(body.is_facing_right())


func test_the_boss_can_turn_back() -> void:
	var body := _body()
	body.show_state(WALK, false, false, false)

	body.show_state(WALK, true, false, false)

	assert_true(body.is_facing_right())


# --- Tod ---


func test_death_plays_the_death_clip_once() -> void:
	var body := _body()

	body.play_death()

	assert_eq(body.get_animation_name(), &"death")
	assert_true(body.is_dead())
	assert_true(_sprite_of(body).is_playing())


func test_a_dead_boss_ignores_further_states() -> void:
	var body := _body()
	body.play_death()

	body.show_state(CAST, true, false, true)
	body.show_state(WALK, true, false, false)

	assert_eq(body.get_animation_name(), &"death")


func test_a_living_boss_is_not_dead() -> void:
	assert_false(_body().is_dead())


func test_a_dead_boss_keeps_its_last_look() -> void:
	var body := _body()
	body.show_state(WALK, false, false, false)

	body.play_death()
	body.show_state(WALK, true, false, false)

	assert_false(body.is_facing_right(), "tot schaut er, wohin er zuletzt schaute")
