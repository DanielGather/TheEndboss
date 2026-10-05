extends WarlockPillarTestCase

# Zu `updateBlizzard` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle Tests
# sind neu, die Erwartung von Hand gerechnet. Treffer der Säulen: Nur eine aktive Säule trifft, jede
# höchstens einmal, mit der Ellipse der Optik (Halbachsen 42 und 15, Radius der Figur dazu). Die
# Figur steht relativ zur Ringmitte der Säule, die der Test aus der Fähigkeit liest (der Ort ist
# zufällig): Die Abstände sind deshalb deutlich innerhalb oder außerhalb, nie genau auf dem Rand
# (das prüfen die Tests der Hitbox).


func _ability_with_one_pillar() -> WarlockPillarAbility:
	var ability := _ability(_single_pillar_config())
	_advance(ability, 0.0)
	return ability


func _pillar_place(ability: WarlockPillarAbility) -> Vector2:
	return ability.get_zones()[0].position


## Lässt die einzige Säule 1 s warnen, damit sie aktiv wird, und gibt den Schaden dieses Schritts.
func _damage_in_the_step_that_activates(
	ability: WarlockPillarAbility, player: CircleHitbox
) -> float:
	return _advance(ability, 1000.0, player).damage_to_player


func test_a_pillar_in_its_warning_does_no_damage() -> void:
	var ability := _ability_with_one_pillar()
	var player := _player_at(_pillar_place(ability))

	var tick := _advance(ability, 999.0, player)

	assert_eq(tick.damage_to_player, 0.0)


func test_an_active_pillar_hits_a_player_standing_in_it_for_the_damage_of_the_config() -> void:
	var ability := _ability_with_one_pillar()
	var player := _player_at(_pillar_place(ability))

	var damage := _damage_in_the_step_that_activates(ability, player)

	assert_eq(damage, 8.0)


func test_the_damage_comes_from_the_config() -> void:
	var config := _single_pillar_config()
	config.damage = 21.0
	var ability := _ability(config)
	_advance(ability, 0.0)
	var player := _player_at(_pillar_place(ability))

	assert_eq(_damage_in_the_step_that_activates(ability, player), 21.0)


func test_a_pillar_hits_each_player_only_once() -> void:
	var ability := _ability_with_one_pillar()
	var player := _player_at(_pillar_place(ability))
	_damage_in_the_step_that_activates(ability, player)

	var total := 0.0
	for step in 10:
		total += _advance(ability, 100.0, player).damage_to_player

	assert_eq(total, 0.0)
	assert_true(ability.get_zones()[0].has_hit_player)


func test_a_pillar_that_turns_active_in_the_step_can_hit_in_that_step() -> void:
	# Die Warnung läuft in diesem Schritt ab, die Zone ist danach aktiv und wird gleich geprüft.
	var ability := _ability_with_one_pillar()
	var player := _player_at(_pillar_place(ability))

	var tick := _advance(ability, 1000.0, player)

	assert_eq(tick.damage_to_player, 8.0)


func test_a_pillar_that_ends_in_the_step_does_no_damage_in_that_step() -> void:
	# Die Zone ist aktiv, die Figur kommt erst im Schritt hinein, in dem die Zone endet: Sie wird
	# nicht mehr geprüft.
	var ability := _ability_with_one_pillar()
	var place := _pillar_place(ability)
	_advance(ability, 1000.0, _far_player())

	var tick := _advance(ability, 2500.0, _player_at(place))

	assert_eq(tick.damage_to_player, 0.0)
	assert_eq(ability.get_zones().size(), 0)


func test_a_player_outside_the_ellipse_is_not_hit() -> void:
	var ability := _ability_with_one_pillar()
	var place := _pillar_place(ability)

	var damage := _damage_in_the_step_that_activates(
		ability, _player_at(place + Vector2(200.0, 200.0))
	)

	assert_eq(damage, 0.0)


func test_the_ellipse_is_wide_and_flat_not_round() -> void:
	# Halbachsen 42 (x) und 15 (y), Radius der Figur 10: x reicht bis 52, y bis 25. Die Figur 45
	# neben der Mitte wird getroffen, 30 darüber nicht (ein Kreis mit Radius 52 träfe beide).
	var beside := _ability_with_one_pillar()
	var above := _ability_with_one_pillar()
	var place_beside := _pillar_place(beside)
	var place_above := _pillar_place(above)

	var damage_beside := _damage_in_the_step_that_activates(
		beside, _player_at(place_beside + Vector2(45.0, 0.0))
	)
	var damage_above := _damage_in_the_step_that_activates(
		above, _player_at(place_above + Vector2(0.0, -30.0))
	)

	assert_eq(damage_beside, 8.0)
	assert_eq(damage_above, 0.0)


func test_a_player_just_inside_the_height_of_the_ellipse_is_hit() -> void:
	# 20 über der Mitte (Grenze 25) trifft, 20 darunter ebenso.
	var above := _ability_with_one_pillar()
	var below := _ability_with_one_pillar()

	var damage_above := _damage_in_the_step_that_activates(
		above, _player_at(_pillar_place(above) + Vector2(0.0, -20.0))
	)
	var damage_below := _damage_in_the_step_that_activates(
		below, _player_at(_pillar_place(below) + Vector2(0.0, 20.0))
	)

	assert_eq(damage_above, 8.0)
	assert_eq(damage_below, 8.0)


func test_the_player_radius_widens_the_ellipse() -> void:
	# Radius 30: Die Ellipse reicht in y bis 15 + 30 = 45: Die Figur 40 darüber wird getroffen
	# (mit Radius 10 wäre sie es nicht).
	var ability := _ability_with_one_pillar()
	var place := _pillar_place(ability)

	var damage := _damage_in_the_step_that_activates(
		ability, _player_at(place + Vector2(0.0, -40.0), 30.0)
	)

	assert_eq(damage, 8.0)


func test_the_ellipse_follows_the_multiplier_of_the_visual_config() -> void:
	# Multiplikator 2: Halbachse y 30, mit Radius 10 bis 40: Die Figur 35 darüber wird getroffen
	# (mit Multiplikator 1 nicht, siehe oben).
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_hitbox_multiplier = 2.0
	var ability := _ability(_single_pillar_config(), visual)
	_advance(ability, 0.0)
	var place := _pillar_place(ability)

	var damage := _damage_in_the_step_that_activates(
		ability, _player_at(place + Vector2(0.0, -35.0))
	)

	assert_eq(damage, 8.0)


func test_the_box_of_a_pillar_is_the_ellipse_of_the_visual_config_at_its_place() -> void:
	var ability := _ability_with_one_pillar()
	var zone := ability.get_zones()[0]

	var ellipse := ability.get_ellipse_of(zone)

	assert_eq(ellipse.center, zone.position)
	assert_eq(ellipse.radius_x, 42.0)
	assert_eq(ellipse.radius_y, 15.0)


func test_two_pillars_hitting_in_one_step_add_up() -> void:
	# Zwei Säulen (die zweite 250 ms jünger), die große Figur (Radius 2000) umfasst beide. Beide
	# werden im selben Schritt aktiv: 8 + 8.
	var config := _pillars_config()
	config.zone_count = 2
	var ability := _ability(config)
	_advance(ability, 0.0)
	_advance(ability, 250.0)

	var tick := _advance(ability, 750.0, _player_at(Vector2(500.0, 400.0), 2000.0))

	assert_eq(tick.damage_to_player, 16.0)


func test_each_pillar_hits_separately_when_they_turn_active_in_different_steps() -> void:
	# Die große Figur steht in beiden Säulen. Schritt 500 ms: Säule 1 (Warnung noch 500). Schritt
	# 250 ms: Säule 2 (Säule 1: 250, Säule 2: 750). Schritt 300 ms: Säule 1 wird aktiv und trifft,
	# Säule 2 hat noch 450. Schritt 500 ms: Säule 2 wird aktiv und trifft; Säule 1, aktiv und schon
	# getroffen, nicht noch einmal.
	var config := _pillars_config()
	config.zone_count = 2
	var ability := _ability(config)
	var big_player := _player_at(Vector2(500.0, 400.0), 2000.0)
	_advance(ability, 500.0)
	_advance(ability, 250.0)

	var first := _advance(ability, 300.0, big_player)
	var second := _advance(ability, 500.0, big_player)

	assert_eq(first.damage_to_player, 8.0)
	assert_eq(second.damage_to_player, 8.0)
