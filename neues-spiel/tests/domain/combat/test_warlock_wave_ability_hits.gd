extends WarlockWaveTestCase

# Zu `updateWaterWaves` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle
# Tests sind neu, die Erwartung von Hand gerechnet. Treffer der Welle: Das Rechteck liegt mit seiner
# Dicke (10, halbe Dicke 5) in Flugrichtung und mit seiner wachsenden Länge quer dazu; die Figur
# wird getroffen, wenn ihr Kreis das Rechteck berührt, höchstens einmal je Welle. Die Welle fliegt
# von (0, 0) nach rechts (Figur auf der x-Achse): nach n s liegt sie bei x = 100 n. Intervall 1000
# s, damit es nur die erste Welle gibt.


func _single_wave_config() -> WarlockWaveConfig:
	var config := _wave_config()
	config.interval_s = 1000.0
	return config


func _first_damage_over(
	ability: WarlockWaveAbility, steps: int, delta_ms: float, player: CircleHitbox
) -> float:
	var total := 0.0
	for step in steps:
		total += _advance(ability, delta_ms, player).damage_to_player
	return total


func test_a_wave_that_reaches_the_player_hits_for_the_damage_of_the_config() -> void:
	# Figur (400, 0), Radius 10: Treffer, wenn |400 - x| <= 5 + 10. In Schritten zu 1 s liegt die
	# Welle bei 100, 200, 300 (kein Treffer) und 400 (Treffer).
	var ability := _ability(_single_wave_config())
	var player := _player_at(Vector2(400.0, 0.0))

	for step in 3:
		assert_eq(_advance(ability, 1000.0, player).damage_to_player, 0.0, "Schritt %d" % step)

	assert_eq(_advance(ability, 1000.0, player).damage_to_player, 20.0)


func test_the_damage_comes_from_the_config() -> void:
	var config := _single_wave_config()
	config.damage = 37.0
	var ability := _ability(config)

	var total := _first_damage_over(ability, 4, 1000.0, _player_at(Vector2(400.0, 0.0)))

	assert_eq(total, 37.0)


func test_a_wave_hits_each_player_only_once() -> void:
	# Schritte zu 100 ms (10 Einheiten): Die Welle überlappt die Figur in mehreren Schritten, der
	# Schaden kommt trotzdem nur einmal.
	var ability := _ability(_single_wave_config())
	var player := _player_at(Vector2(400.0, 0.0))
	_advance(ability, 3500.0, player)

	var total := _first_damage_over(ability, 20, 100.0, player)

	assert_eq(total, 20.0)


func test_the_touching_distance_along_the_travel_direction_is_half_the_thickness_plus_the_radius(
) -> void:
	# Figur bei (415, 0): Die Welle bei x = 400 berührt gerade (Abstand 15 = 5 + 10); bei (416, 0)
	# nicht.
	var touching := _ability(_single_wave_config())
	var missing := _ability(_single_wave_config())

	var touching_damage := _first_damage_over(touching, 4, 1000.0, _player_at(Vector2(415.0, 0.0)))
	var missing_damage := _first_damage_over(missing, 4, 1000.0, _player_at(Vector2(416.0, 0.0)))

	assert_eq(touching_damage, 20.0)
	assert_eq(missing_damage, 0.0)


func test_the_player_radius_counts_for_the_hit() -> void:
	# Radius 40: Treffer schon bei |x - 400| <= 5 + 40.
	var ability := _ability(_single_wave_config())

	var total := _first_damage_over(ability, 4, 1000.0, _player_at(Vector2(445.0, 0.0), 40.0))

	assert_eq(total, 20.0)


func test_the_thickness_of_the_config_decides() -> void:
	# Dicke 50 (halbe Dicke 25): Treffer bis Abstand 25 + 10 = 35.
	var config := _single_wave_config()
	config.thickness_px = 50.0
	var ability := _ability(config)

	var total := _first_damage_over(ability, 4, 1000.0, _player_at(Vector2(435.0, 0.0)))

	assert_eq(total, 20.0)


func test_the_wave_reaches_sideways_as_far_as_half_its_grown_length() -> void:
	# Die Welle ist nach rechts ausgelöst (Ziel auf der x-Achse); die Figur steht dann bei (400,
	# 140). Bei x = 400 ist die Welle 4 s alt, die Länge ist 260 (halbe Länge 130): Eine Figur 140
	# darunter (130 + 10) wird berührt, 141 darunter nicht.
	var touching := _ability(_single_wave_config())
	var missing := _ability(_single_wave_config())
	_launch_toward(touching, Vector2(1000.0, 0.0))
	_launch_toward(missing, Vector2(1000.0, 0.0))

	var touching_damage := _first_damage_over(
		touching, 4, 1000.0, _player_at(Vector2(400.0, 140.0))
	)
	var missing_damage := _first_damage_over(missing, 4, 1000.0, _player_at(Vector2(400.0, 141.0)))

	assert_eq(touching_damage, 20.0)
	assert_eq(missing_damage, 0.0)


func test_a_young_wave_is_still_short() -> void:
	# Nach 1 s liegt die Welle bei x = 100 mit Länge 160 (halbe Länge 80): Eine Figur bei (100, 89)
	# wird berührt (80 + 10 = 90), bei (100, 91) nicht, obwohl die Welle später länger wird.
	var touching := _ability(_single_wave_config())
	var missing := _ability(_single_wave_config())
	_launch_toward(touching, Vector2(1000.0, 0.0))
	_launch_toward(missing, Vector2(1000.0, 0.0))

	var touching_hit := _advance(touching, 1000.0, _player_at(Vector2(100.0, 89.0)))
	var missing_hit := _advance(missing, 1000.0, _player_at(Vector2(100.0, 91.0)))

	assert_eq(touching_hit.damage_to_player, 20.0)
	assert_eq(missing_hit.damage_to_player, 0.0)


func test_the_hitbox_padding_makes_the_box_larger() -> void:
	# Padding 10: halbe Länge nach 1 s = 80 + 10 = 90, mit Radius 10 trifft eine Figur bei (100,
	# 99).
	var config := _single_wave_config()
	config.hitbox_padding_px = 10.0
	var ability := _ability(config)
	_launch_toward(ability, Vector2(1000.0, 0.0))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(100.0, 99.0)))

	assert_eq(tick.damage_to_player, 20.0)


func test_a_wave_travelling_down_hits_a_player_below() -> void:
	# Winkel PI / 2 (Figur unter dem Boss bei (0, 400)): Die Dicke liegt nun entlang der y-Achse.
	var ability := _ability(_single_wave_config())
	var player := _player_at(Vector2(0.0, 400.0))

	var total := _first_damage_over(ability, 4, 1000.0, player)

	assert_eq(total, 20.0)


func test_a_wave_hits_a_player_off_its_path() -> void:
	# Figur (300, 400) in Richtung (0,6; 0,8): Die Welle erreicht sie bei Radius 500 und trifft. Die
	# Länge ist dann 260 und steht quer zur Bahn.
	var ability := _ability(_single_wave_config())
	var player := _player_at(Vector2(300.0, 400.0))

	var total := _first_damage_over(ability, 5, 1000.0, player)

	assert_eq(total, 20.0)


func test_a_wave_that_is_spent_in_the_step_still_hits_in_that_step() -> void:
	# Reichweite 1000 zur Ecke (600, 800); eine sehr große Figur (Radius 200) bei der Ecke wird auch
	# im Schritt getroffen, in dem die Welle über die Reichweite hinausfährt und verschwindet.
	var config := _single_wave_config()
	config.speed = 1000.0
	var ability := _ability(config)
	var player := _player_at(Vector2(600.0, 800.0), 200.0)

	var tick := _advance(ability, 1100.0, player)

	assert_eq(tick.damage_to_player, 20.0)
	assert_eq(ability.get_waves().size(), 0)


func test_the_box_of_a_wave_turns_with_its_flight_direction() -> void:
	# Die Welle ist auf (300, 400) ausgelöst (Richtung 0,6; 0,8) und liegt nach 5 s bei Radius 500,
	# auf (300, 400). Die Figur steht bei (204, 472): entlang der Flugrichtung 500, quer dazu 120
	# (Richtung -0,8; 0,6) und damit innerhalb der halben Länge 130. Ein nicht gedrehtes Rechteck
	# (halbe Dicke 5) würde sie weit verfehlen: Sie liegt 96 daneben.
	var ability := _ability(_single_wave_config())
	_launch_toward(ability, Vector2(300.0, 400.0))
	var player := _player_at(Vector2(204.0, 472.0))

	var total := _first_damage_over(ability, 5, 1000.0, player)

	assert_eq(total, 20.0)
	var box := ability.get_box_of(ability.get_waves()[0])
	assert_almost_eq(box.rotation_rad, atan2(400.0, 300.0), 0.000001)


func test_two_waves_hitting_in_one_step_add_up() -> void:
	# Intervall 1 s. Die erste Welle ist nach rechts ausgelöst; im nächsten Schritt von 1 s steht
	# die Figur bei (100, 0), wo die erste Welle ankommt und die zweite (ausgelöst in diesem
	# Schritt, auf die Figur gerichtet) ebenfalls liegt: Beide treffen im selben Schritt, 20 + 20.
	var config := _wave_config()
	config.interval_s = 1.0
	var ability := _ability(config)
	_launch_toward(ability, Vector2(1000.0, 0.0))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(100.0, 0.0)))

	assert_eq(tick.damage_to_player, 40.0)


func test_each_wave_hits_separately() -> void:
	# Intervall 1 s: Zwei Wellen laufen kurz nacheinander durch eine große Figur: Jede trifft
	# einmal.
	var config := _wave_config()
	config.interval_s = 1.0
	var ability := _ability(config)
	var big_player := _player_at(Vector2(150.0, 0.0), 200.0)

	var total := _first_damage_over(ability, 2, 1000.0, big_player)

	assert_eq(total, 40.0)
