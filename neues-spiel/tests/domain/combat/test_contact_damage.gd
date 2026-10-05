extends GutTest

# Portiert aus `BossGame.updateContactDamage` (TheIdle): Berührt der Kreis des Boss den Kreis der
# Figur (Abstand der Mitten <= Radius des Boss plus Radius der Figur) und ist die Figur nicht
# unverwundbar, bekommt sie Kontaktschaden. Die Referenz hat dazu keinen Test, alle Tests sind neu,
# die Erwartung von Hand gerechnet. Zahlen: Boss (500, 500) mit Radius 55, Figur mit Radius 18:
# Berührung bis Abstand 73.

const BOSS: Vector2 = Vector2(500.0, 500.0)


func _boss(radius: float = 55.0) -> CircleHitbox:
	return CircleHitbox.create(BOSS, radius)


func _player_at(offset: Vector2, radius: float = 18.0) -> CircleHitbox:
	return CircleHitbox.create(BOSS + offset, radius)


# --- Berührung ---


func test_circles_that_overlap_touch() -> void:
	assert_true(ContactDamage.is_touching(_boss(), _player_at(Vector2(60.0, 0.0))))


func test_circles_exactly_at_the_sum_of_the_radii_touch() -> void:
	assert_true(ContactDamage.is_touching(_boss(), _player_at(Vector2(73.0, 0.0))))


func test_circles_just_beyond_the_sum_of_the_radii_do_not_touch() -> void:
	assert_false(ContactDamage.is_touching(_boss(), _player_at(Vector2(73.5, 0.0))))


func test_the_distance_counts_on_both_axes() -> void:
	# (51, 52): Abstand 72,8 (touch); (52, 52): 73,5 (kein touch).
	assert_true(ContactDamage.is_touching(_boss(), _player_at(Vector2(51.0, 52.0))))
	assert_false(ContactDamage.is_touching(_boss(), _player_at(Vector2(52.0, 52.0))))


func test_circles_on_the_same_spot_touch() -> void:
	assert_true(ContactDamage.is_touching(_boss(), _player_at(Vector2.ZERO)))


func test_the_radius_of_the_boss_counts() -> void:
	# Radius 100: Berührung bis 118.
	assert_true(ContactDamage.is_touching(_boss(100.0), _player_at(Vector2(118.0, 0.0))))
	assert_false(ContactDamage.is_touching(_boss(100.0), _player_at(Vector2(119.0, 0.0))))


func test_the_radius_of_the_player_counts() -> void:
	# Radius 40: Berührung bis 95.
	assert_true(ContactDamage.is_touching(_boss(), _player_at(Vector2(95.0, 0.0), 40.0)))
	assert_false(ContactDamage.is_touching(_boss(), _player_at(Vector2(96.0, 0.0), 40.0)))


func test_a_player_far_away_does_not_touch() -> void:
	assert_false(ContactDamage.is_touching(_boss(), _player_at(Vector2(400.0, 300.0))))


# --- Schaden ---


func test_a_touching_player_who_is_vulnerable_is_hit() -> void:
	assert_true(ContactDamage.is_hit(_boss(), _player_at(Vector2(60.0, 0.0)), false))


func test_an_invulnerable_player_is_not_hit_even_when_touching() -> void:
	assert_false(ContactDamage.is_hit(_boss(), _player_at(Vector2(60.0, 0.0)), true))


func test_a_vulnerable_player_who_does_not_touch_is_not_hit() -> void:
	assert_false(ContactDamage.is_hit(_boss(), _player_at(Vector2(200.0, 0.0)), false))


func test_a_player_who_neither_touches_nor_is_vulnerable_is_not_hit() -> void:
	assert_false(ContactDamage.is_hit(_boss(), _player_at(Vector2(200.0, 0.0)), true))
