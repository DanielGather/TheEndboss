extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 8, Daniel 19.11.2026: „Die Figur soll sich bewegen“): Im
# Dungeon läuft die simulierte Figur von nahen Gegnern weg und zur Mitte zurück, an der Wand an ihr
# entlang; im Boss-Kampf geht sie um ein Ziel herum, das ihre Schusslinie verdeckt und Treffer
# abwehrt. Welt 3000 x 1688, Mitte (1500, 844).

const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const CENTER: Vector2 = Vector2(1500.0, 844.0)


func _kite(position: Vector2, threats: Array[Vector2], center_pull: float = 1.0) -> Vector2:
	return SimulatedMovement.kite_direction(position, threats, WORLD, 300.0, center_pull)


func _target(target_id: int, center: Vector2, radius: float = 40.0) -> CombatTarget:
	return CombatTarget.create(
		target_id, CircleHitbox.create(center, radius), CombatTarget.Kind.ADD
	)


func test_without_a_near_enemy_the_figure_stands() -> void:
	assert_eq(_kite(CENTER, [] as Array[Vector2]), Vector2.ZERO)
	assert_eq(_kite(CENTER, [CENTER + Vector2(300.0, 0.0)] as Array[Vector2]), Vector2.ZERO)


func test_in_the_middle_the_figure_runs_straight_away_from_an_enemy() -> void:
	var direction := _kite(CENTER, [CENTER + Vector2(100.0, 0.0)] as Array[Vector2])

	assert_almost_eq(direction, Vector2.LEFT, Vector2(0.0001, 0.0001))


func test_the_nearer_enemy_counts_more() -> void:
	var threats: Array[Vector2] = [CENTER + Vector2(50.0, 0.0), CENTER + Vector2(0.0, 250.0)]

	var direction := _kite(CENTER, threats, 0.0)

	assert_lt(direction.x, -0.9, "vor allem weg vom nahen Gegner rechts")
	assert_lt(direction.y, 0.0, "etwas weg vom fernen unten")


func test_near_a_wall_the_figure_is_pulled_back_toward_the_middle() -> void:
	var near_left_wall := Vector2(200.0, 844.0)

	var direction := _kite(near_left_wall, [near_left_wall + Vector2(0.0, 100.0)] as Array[Vector2])

	assert_lt(direction.y, 0.0, "weg vom Gegner unten")
	assert_gt(direction.x, 0.0, "und zur Mitte hin")


func test_pinned_against_a_wall_the_figure_runs_along_it() -> void:
	# Der Gegner steht zwischen Figur und Mitte: Flucht und Zug zur Mitte heben sich auf.
	var at_left_wall := Vector2(20.0, 600.0)

	var direction := _kite(at_left_wall, [at_left_wall + Vector2(60.0, 0.0)] as Array[Vector2])

	assert_almost_eq(direction.x, 0.0, 0.0001)
	assert_almost_eq(direction.y, 1.0, 0.0001, "an der Wand entlang, zur Mitte hin")


func test_an_immune_target_in_the_line_of_fire_is_the_blocker() -> void:
	var boss := _target(0, Vector2(500.0, 300.0), 60.0)
	var anchor := _target(7, Vector2(500.0, 100.0), 20.0)
	var beside := _target(8, Vector2(800.0, 100.0), 20.0)
	var targets: Array[CombatTarget] = [boss, anchor, beside]
	var immune_boss := func(target_id: int) -> bool: return target_id == 0
	var player := Vector2(500.0, 700.0)

	assert_same(SimulatedMovement.find_blocker(player, anchor, targets, immune_boss, 22.5), boss)
	assert_null(SimulatedMovement.find_blocker(player, beside, targets, immune_boss, 22.5))
	var nobody_immune := func(_target_id: int) -> bool: return false
	assert_null(SimulatedMovement.find_blocker(player, anchor, targets, nobody_immune, 22.5))


func test_the_figure_strafes_around_the_blocker_toward_the_side_of_the_target() -> void:
	var boss := Vector2(500.0, 300.0)
	var player := Vector2(500.0, 700.0)

	var to_left := SimulatedMovement.strafe_direction(player, boss, Vector2(300.0, 200.0))
	var to_right := SimulatedMovement.strafe_direction(player, boss, Vector2(700.0, 200.0))

	assert_almost_eq(to_left, Vector2.LEFT, Vector2(0.0001, 0.0001))
	assert_almost_eq(to_right, Vector2.RIGHT, Vector2(0.0001, 0.0001))


func test_the_figure_backs_off_from_a_target_nearer_than_its_staff() -> void:
	var player := Vector2(900.0, 893.0)
	var muzzle := player + Vector2(72.0, 9.0)
	var anchor := _target(5, Vector2(927.0, 926.0), 20.0)

	var direction := SimulatedMovement.back_off_direction(player, muzzle, anchor, 22.5)

	assert_almost_eq(direction, (player - anchor.hitbox.center).normalized(), Vector2.ONE * 0.0001)
	var far_anchor := _target(6, Vector2(900.0, 500.0), 20.0)
	assert_eq(SimulatedMovement.back_off_direction(player, muzzle, far_anchor, 22.5), Vector2.ZERO)
