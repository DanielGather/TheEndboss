extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 6): der Kreis, in dem die Spielfigur
# bleiben muss (Knochengefängnis). Die Hitbox der Figur bleibt ganz im Kreis: Bei Radius 70 und
# einer Figur mit Radius 18 darf ihre Mitte höchstens 52 von der Mitte des Kreises weg sein.

const CENTER: Vector2 = Vector2(500.0, 400.0)


func _constraint() -> PlayerConstraint:
	return PlayerConstraint.create(CENTER, 70.0)


func _body_at(offset: Vector2, radius: float = 18.0) -> CircleHitbox:
	return CircleHitbox.create(CENTER + offset, radius)


func test_a_constraint_keeps_its_center_and_radius() -> void:
	var constraint := _constraint()

	assert_eq(constraint.center, CENTER)
	assert_eq(constraint.radius, 70.0)


func test_a_point_inside_or_on_the_edge_is_contained() -> void:
	var constraint := _constraint()

	assert_true(constraint.contains(CENTER))
	assert_true(constraint.contains(CENTER + Vector2(69.0, 0.0)))
	assert_true(constraint.contains(CENTER + Vector2(0.0, 70.0)))


func test_a_point_outside_is_not_contained() -> void:
	assert_false(_constraint().contains(CENTER + Vector2(70.5, 0.0)))


func test_a_body_inside_stays_where_it_is() -> void:
	var body := _body_at(Vector2(30.0, -20.0))

	assert_eq(_constraint().clamp_center(body), body.center)


func test_a_body_over_the_edge_is_pushed_back_until_it_fits() -> void:
	# Mitte 60 rechts, Radius 18: 8 zu weit, also 52 rechts.
	var clamped := _constraint().clamp_center(_body_at(Vector2(60.0, 0.0)))

	assert_almost_eq(clamped.x, CENTER.x + 52.0, 0.0001)
	assert_almost_eq(clamped.y, CENTER.y, 0.0001)


func test_a_body_far_outside_is_pulled_back_along_its_direction() -> void:
	# Richtung (0,6; 0,8), Abstand 500: zurück auf 52 in derselben Richtung = (31,2; 41,6).
	var clamped := _constraint().clamp_center(_body_at(Vector2(300.0, 400.0)))

	assert_almost_eq(clamped.x, CENTER.x + 31.2, 0.0001)
	assert_almost_eq(clamped.y, CENTER.y + 41.6, 0.0001)


func test_a_body_bigger_than_the_circle_is_held_in_the_middle() -> void:
	var clamped := _constraint().clamp_center(_body_at(Vector2(10.0, 0.0), 80.0))

	assert_eq(clamped, CENTER)


func test_a_point_inside_stays_and_one_outside_moves_to_the_edge() -> void:
	# Die Stabspitze ragt aus dem Käfig: Der Feuerball startet auf dem Rand in ihrer Richtung.
	var constraint := _constraint()

	assert_eq(constraint.clamp_point(CENTER + Vector2(30.0, 10.0)), CENTER + Vector2(30.0, 10.0))
	assert_eq(constraint.clamp_point(CENTER + Vector2(120.0, 0.0)), CENTER + Vector2(70.0, 0.0))
	assert_eq(constraint.clamp_point(CENTER + Vector2(0.0, -70.0)), CENTER + Vector2(0.0, -70.0))
