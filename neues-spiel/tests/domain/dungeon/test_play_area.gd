extends GutTest

# PRD_Dungeon2_Friedhof 3.1: Der Spielbereich. In der festen Arena (Krypta) liegt er auf (0, 0) bis
# world_size, auf der unendlichen Karte läuft er mit der Figur mit. Alle Rand-Rechnungen sind
# relativ zu seinem Ursprung: Verschiebt man Figur und Bereich um denselben Versatz, verschiebt
# sich das Ergebnis genau um diesen Versatz.

const SIZE: Vector2 = Vector2(3000.0, 1688.0)
const SHIFT: Vector2 = Vector2(50000.0, -30000.0)


func test_a_fixed_area_lies_at_the_origin_and_never_moves() -> void:
	var area := PlayArea.fixed(SIZE)
	area.follow(Vector2(9000.0, 9000.0))

	assert_eq(area.rect, Rect2(Vector2.ZERO, SIZE))
	assert_false(area.follows_player)
	assert_false(area.is_straggler(Vector2(-99999.0, 0.0)), "in der Arena kehrt niemand zurück")


func test_a_following_area_keeps_the_player_in_its_center() -> void:
	var area := PlayArea.following(SIZE, Vector2(1500.0, 844.0), 600.0)
	area.follow(Vector2(10000.0, -2000.0))

	assert_eq(area.rect.get_center(), Vector2(10000.0, -2000.0))
	assert_eq(area.rect.size, SIZE)


func test_only_enemies_far_outside_the_following_area_are_stragglers() -> void:
	var area := PlayArea.following(SIZE, Vector2.ZERO, 600.0)

	assert_false(area.is_straggler(Vector2(-1500.0 - 599.0, 0.0)))
	assert_true(area.is_straggler(Vector2(-1500.0 - 601.0, 0.0)))


func test_edge_spawn_magnets_goblin_and_meteors_shift_with_the_area() -> void:
	var magnet_config := load("res://src/config/dungeon/dungeon_config.tres") as DungeonConfig
	var player := Vector2(700.0, 500.0)

	var magnet_at_origin := MagnetSpawnPoint.pick(player, SIZE, magnet_config.magnet, _rng(1))
	var magnet_shifted := MagnetSpawnPoint.pick(
		player + SHIFT, SIZE, magnet_config.magnet, _rng(1), SHIFT
	)
	assert_almost_eq(magnet_shifted - SHIFT, magnet_at_origin, Vector2.ONE * 0.01)

	var goblin_at_origin := TreasureGoblinFlee.pick_target(player, SIZE, 150.0, 80.0, _rng(2))
	var goblin_shifted := TreasureGoblinFlee.pick_target(
		player + SHIFT, SIZE, 150.0, 80.0, _rng(2), SHIFT
	)
	assert_almost_eq(goblin_shifted - SHIFT, goblin_at_origin, Vector2.ONE * 0.01)

	var none: Array[CircleHitbox] = []
	var meteor_at_origin := MeteorSpawnPosition.find_valid(
		Vector2(30.0, 30.0), 400.0, 60.0, SIZE, none, 0.2, _rng(3)
	)
	var meteor_shifted := MeteorSpawnPosition.find_valid(
		Vector2(30.0, 30.0) + SHIFT, 400.0, 60.0, SIZE, none, 0.2, _rng(3), SHIFT
	)
	assert_almost_eq(meteor_shifted - SHIFT, meteor_at_origin, Vector2.ONE * 0.01)

	var grid_at_origin := StarfallGrid.build_area(Vector2(10.0, 10.0), Vector2(800.0, 600.0), SIZE)
	var grid_shifted := StarfallGrid.build_area(
		Vector2(10.0, 10.0) + SHIFT, Vector2(800.0, 600.0), SIZE, SHIFT
	)
	assert_eq(grid_shifted.position - SHIFT, grid_at_origin.position, "am Rand gehalten wie vorher")


func test_an_arrow_leaves_the_shifted_area_at_the_same_relative_place() -> void:
	var arrow := EnemyArrow.new()
	arrow.position = SHIFT + Vector2(-41.0, 10.0)

	assert_true(arrow.has_left_world(SIZE, 40.0, SHIFT))
	arrow.position = SHIFT + Vector2(-39.0, 10.0)
	assert_false(arrow.has_left_world(SIZE, 40.0, SHIFT))


func test_enemies_spawn_around_a_far_away_following_area() -> void:
	var horde := EnemyHorde.new()
	var config := DungeonConfigFixture.build_config()
	var center := Vector2(80000.0, -45000.0)
	horde.play_area = PlayArea.following(config.world_size, center, 600.0)
	var enemy_def := EnemyFixture.build_melee()
	var straggler := horde.spawn(enemy_def, center + Vector2(-9000.0, 0.0), _rng(4))
	var near := horde.spawn(enemy_def, center + Vector2(-200.0, 0.0), _rng(4))

	horde.update(16.0, CircleHitbox.create(center, 10.0), config, _rng(5))

	var reach := horde.play_area.rect.grow(config.spawn_margin_px + 1.0)
	assert_true(reach.has_point(straggler.position), "kehrt an den Rand zurück")
	assert_lt(near.position.distance_to(center + Vector2(-200.0, 0.0)), 20.0, "läuft normal")


func test_a_fixed_horde_still_keeps_enemies_inside_the_world() -> void:
	var horde := EnemyHorde.new()
	var config := DungeonConfigFixture.build_config()
	var enemy_def := EnemyFixture.build_melee()
	var enemy := horde.spawn(enemy_def, Vector2(100.0, 100.0), _rng(6))
	enemy.has_entered_world = true
	enemy.push_by(Vector2(-500.0, 0.0), config.world_size)

	assert_gte(enemy.position.x, 0.0)
	assert_false(horde.get_play_area(config).follows_player)


func test_without_keep_inside_a_push_leaves_the_world() -> void:
	var horde := EnemyHorde.new()
	var config := DungeonConfigFixture.build_config()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(100.0, 100.0), _rng(7))
	enemy.has_entered_world = true
	enemy.push_by(Vector2(-500.0, 0.0), config.world_size, false)

	assert_eq(enemy.position.x, -400.0)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
