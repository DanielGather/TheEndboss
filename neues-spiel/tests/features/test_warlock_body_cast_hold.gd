extends WarlockBodyTestCase

# Zum gehaltenen Zauber des Strahlenkreuzes (PRD Warlock-Mechaniken, Abschnitt 4) gibt es keine
# Referenz in TheIdle: alle Tests sind neu. Der Warlock steht mit leuchtender Kugel (Bild 4 des
# Zaubers, 0-basiert 3), solange die Strahlen laufen. Ohne Fenster laufen die Bilder nicht von
# selbst; der Test setzt das Bild des Zaubers von Hand.


func _casting_body() -> WarlockBody:
	var body := _body()
	body.show_state(CAST, true, false, true)
	return body


func test_a_held_cast_stops_at_the_release_frame_when_it_has_reached_it() -> void:
	var body := _casting_body()
	_sprite_of(body).frame = 5

	body.show_state(CAST, true, false, false, true)

	assert_eq(body.get_frame(), 3)
	assert_false(_sprite_of(body).is_playing())


func test_a_held_cast_keeps_playing_until_it_reaches_the_release_frame() -> void:
	var body := _casting_body()
	_sprite_of(body).frame = 1

	body.show_state(CAST, true, false, false, true)

	assert_eq(body.get_frame(), 1)
	assert_true(_sprite_of(body).is_playing())


func test_a_cast_that_is_not_held_runs_past_the_release_frame() -> void:
	var body := _casting_body()
	_sprite_of(body).frame = 5

	body.show_state(CAST, true, false, false, false)

	assert_eq(body.get_frame(), 5)
	assert_true(_sprite_of(body).is_playing())


func test_the_cast_plays_on_when_it_is_no_longer_held() -> void:
	var body := _casting_body()
	_sprite_of(body).frame = 5
	body.show_state(CAST, true, false, false, true)
	assert_false(_sprite_of(body).is_playing())

	body.show_state(CAST, true, false, false, false)

	assert_true(_sprite_of(body).is_playing())
	assert_eq(body.get_frame(), 3, "es läuft von dort weiter")


func test_a_new_cast_starts_from_the_first_frame_even_after_a_hold() -> void:
	var body := _casting_body()
	_sprite_of(body).frame = 5
	body.show_state(CAST, true, false, false, true)

	body.show_state(CAST, true, false, true, true)

	assert_eq(body.get_frame(), 0)
	assert_true(_sprite_of(body).is_playing())


func test_hold_does_nothing_outside_the_cast() -> void:
	var body := _body()
	body.show_state(WALK, true, false, true, true)

	assert_eq(body.get_animation_name(), &"walk")
	assert_true(_sprite_of(body).is_playing())
