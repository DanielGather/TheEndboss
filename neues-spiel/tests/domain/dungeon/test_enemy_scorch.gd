extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 2): Ein versengter Gegner nimmt eine Zeit lang mehr Schaden;
# ein neuer Treffer frischt die Zeit auf, der Zuschlag stapelt nicht. Rückstoß stößt ihn weg und
# hält ihn in der Welt. Der Gegner aus `EnemyFixture`.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func _enemy() -> MeleeDungeonEnemy:
	var enemy := MeleeDungeonEnemy.create(1, EnemyFixture.build_melee(), Vector2(500.0, 500.0), 0.0)
	enemy.has_entered_world = true
	return enemy


func _talents(duration_ms: float, percent: float) -> FireballTalents:
	var talents := FireballTalents.new()
	talents.set_scorch(duration_ms, percent, Color.ORANGE)
	return talents


func test_a_scorched_enemy_takes_more_damage_until_the_time_runs_out() -> void:
	var enemy := _enemy()

	enemy.scorch(_talents(3000.0, 10.0))

	assert_true(enemy.is_scorched())
	assert_almost_eq(enemy.get_damage_taken_factor(), 1.1, 0.0001)
	assert_eq(enemy.scorch_tint, Color.ORANGE)
	enemy.advance_conditions(2999.0)
	assert_true(enemy.is_scorched())
	enemy.advance_conditions(1.0)
	assert_false(enemy.is_scorched())
	assert_eq(enemy.get_damage_taken_factor(), 1.0)


func test_a_new_hit_refreshes_the_time_without_stacking() -> void:
	var enemy := _enemy()
	enemy.scorch(_talents(3000.0, 10.0))
	enemy.advance_conditions(2000.0)

	enemy.scorch(_talents(3000.0, 10.0))

	assert_eq(enemy.scorch_remaining_ms, 3000.0)
	assert_almost_eq(enemy.get_damage_taken_factor(), 1.1, 0.0001)


func test_talents_without_scorch_leave_the_enemy_alone() -> void:
	var enemy := _enemy()

	enemy.scorch(FireballTalents.new())

	assert_false(enemy.is_scorched())


func test_the_horde_lets_the_scorch_run_out() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 500.0), rng)
	enemy.scorch(_talents(100.0, 10.0))

	horde.update(
		150.0,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		rng
	)

	assert_false(enemy.is_scorched())


func test_a_push_moves_the_enemy_and_keeps_it_in_the_world() -> void:
	var enemy := _enemy()

	enemy.push_by(Vector2(50.0, 0.0), WORLD)
	assert_eq(enemy.position, Vector2(550.0, 500.0))

	enemy.position = Vector2(WORLD.x - 5.0, 500.0)
	enemy.push_by(Vector2(50.0, 0.0), WORLD)
	assert_lt(enemy.position.x, WORLD.x, "in der Welt gehalten")
