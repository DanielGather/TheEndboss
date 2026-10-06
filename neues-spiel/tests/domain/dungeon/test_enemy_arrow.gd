extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M9 des Inventars in PLAN.md,
# `spawnArrow` und `updateArrows`. Welt 3000 x 1688, Rand 60.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func _arrow(origin: Vector2, direction: Vector2) -> EnemyArrow:
	return EnemyArrow.launch(origin, direction, 280.0, 6.0, 12.0)


func test_an_arrow_flies_straight_by_speed_times_time() -> void:
	var arrow := _arrow(Vector2(100.0, 100.0), Vector2(0.6, 0.8))
	arrow.advance(0.5)

	assert_almost_eq(arrow.position.x, 184.0, 0.001)
	assert_almost_eq(arrow.position.y, 212.0, 0.001)


func test_the_arrow_keeps_damage_and_hit_radius() -> void:
	var arrow := _arrow(Vector2.ZERO, Vector2.RIGHT)

	assert_eq(arrow.damage, 6.0)
	assert_eq(arrow.hit_radius, 12.0)


func test_it_hits_when_the_circles_touch() -> void:
	# Figur Radius 18 bei (130, 0): Abstand 30 = 18 + 12 trifft, 30,1 nicht.
	var arrow := _arrow(Vector2.ZERO, Vector2.RIGHT)

	assert_true(arrow.is_hitting(CircleHitbox.create(Vector2(30.0, 0.0), 18.0)))
	assert_false(arrow.is_hitting(CircleHitbox.create(Vector2(30.1, 0.0), 18.0)))


func test_it_has_left_the_world_only_beyond_the_margin_on_every_side() -> void:
	for inside: Vector2 in [
		Vector2(-60.0, 500.0), Vector2(3060.0, 500.0), Vector2(500.0, -60.0), Vector2(500.0, 1748.0)
	]:
		assert_false(_arrow(inside, Vector2.RIGHT).has_left_world(WORLD, 60.0), "%s" % inside)
	for outside: Vector2 in [
		Vector2(-60.1, 500.0), Vector2(3060.1, 500.0), Vector2(500.0, -60.1), Vector2(500.0, 1748.1)
	]:
		assert_true(_arrow(outside, Vector2.RIGHT).has_left_world(WORLD, 60.0), "%s" % outside)


func test_the_margin_comes_from_the_parameter() -> void:
	var arrow := _arrow(Vector2(-30.0, 500.0), Vector2.RIGHT)

	assert_false(arrow.has_left_world(WORLD, 60.0))
	assert_true(arrow.has_left_world(WORLD, 20.0))


func test_the_angle_is_the_flight_direction() -> void:
	assert_almost_eq(_arrow(Vector2.ZERO, Vector2.DOWN).get_angle(), PI / 2.0, 0.0001)
