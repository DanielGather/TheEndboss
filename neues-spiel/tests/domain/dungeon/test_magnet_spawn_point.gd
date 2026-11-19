extends GutTest

# Neu (PRD_Magnet_Pickup 2.2 und 6, ohne Vorbild in TheIdle): der Spawnpunkt des Magneten. Der Kern
# (`pick_from_rolls`) mit festen Würfen, Erwartung von Hand: Welt 3000 × 1688, Rand 150, also
# x = 150 + Wurf × 2700 und y = 150 + Wurf × 1388; Figur in der Mitte (1500, 844), Abstand 400 bis
# 1100. Für exakte Grenzen eine Welt 2048 × 1024 ohne Rand (Zweierpotenzen, Abschnitt 28 in
# PATTERNS.md). Dazu `pick` mit Seeds: gleiche Würfe, 40 je Aufruf, Eigenschaften über 200 Seeds
# (ein Treffer je Versuch hat rund 62 % Chance, der Rückfall nach 20 Versuchen rund 3e-9).

const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const CENTER: Vector2 = Vector2(1500.0, 844.0)


func _build_config() -> MagnetPickupConfig:
	var config := MagnetPickupConfig.new()
	config.edge_margin_px = 150.0
	config.min_distance_from_player_px = 400.0
	config.max_distance_from_player_px = 1100.0
	return config


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_the_first_candidate_in_the_distance_band_wins() -> void:
	# (1500, 844) Abstand 0, (150, 844) Abstand 1350, (825, 844) Abstand 675, (2175, 844) auch 675.
	var rolls: Array[Vector2] = [
		Vector2(0.5, 0.5), Vector2(0.0, 0.5), Vector2(0.25, 0.5), Vector2(0.75, 0.5)
	]

	var point := MagnetSpawnPoint.pick_from_rolls(rolls, CENTER, WORLD, _build_config())

	assert_eq(point, Vector2(825.0, 844.0))


func test_the_point_lies_inside_the_world_without_the_margin() -> void:
	var config := _build_config()
	config.min_distance_from_player_px = 0.0
	config.max_distance_from_player_px = 0.0
	var lowest: Array[Vector2] = [Vector2(0.0, 0.0)]
	var highest: Array[Vector2] = [Vector2(1.0, 1.0)]

	assert_eq(MagnetSpawnPoint.pick_from_rolls(lowest, CENTER, WORLD, config), Vector2(150, 150))
	assert_eq(MagnetSpawnPoint.pick_from_rolls(highest, CENTER, WORLD, config), Vector2(2850, 1538))


func test_the_margin_comes_from_the_config() -> void:
	var config := _build_config()
	config.edge_margin_px = 300.0
	config.min_distance_from_player_px = 0.0
	config.max_distance_from_player_px = 0.0
	var lowest: Array[Vector2] = [Vector2(0.0, 0.0)]
	var highest: Array[Vector2] = [Vector2(1.0, 1.0)]

	assert_eq(MagnetSpawnPoint.pick_from_rolls(lowest, CENTER, WORLD, config), Vector2(300, 300))
	assert_eq(MagnetSpawnPoint.pick_from_rolls(highest, CENTER, WORLD, config), Vector2(2700, 1388))


func test_the_distance_band_includes_both_edges() -> void:
	# Welt 2048 × 1024 ohne Rand: Wurf 0,5 ist (1024, 512), Wurf 0,75 ist (1536, 512).
	var config := _build_config()
	config.edge_margin_px = 0.0
	var world := Vector2(2048.0, 1024.0)
	var min_first: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(0.75, 0.5)]
	var max_first: Array[Vector2] = [Vector2(0.75, 0.5), Vector2(0.5, 0.5)]

	var at_min := MagnetSpawnPoint.pick_from_rolls(min_first, Vector2(624, 512), world, config)
	var at_max := MagnetSpawnPoint.pick_from_rolls(max_first, Vector2(436, 512), world, config)

	assert_eq(at_min, Vector2(1024.0, 512.0), "genau 400 entfernt")
	assert_eq(at_max, Vector2(1536.0, 512.0), "genau 1100 entfernt")


func test_without_a_fitting_candidate_the_farthest_within_the_maximum_is_taken() -> void:
	# Abstände 0, 1350 (über dem Höchstabstand), 135, 135, 270, 54: alle unter 400.
	var rolls: Array[Vector2] = [
		Vector2(0.5, 0.5),
		Vector2(0.0, 0.5),
		Vector2(0.55, 0.5),
		Vector2(0.45, 0.5),
		Vector2(0.6, 0.5),
		Vector2(0.52, 0.5),
	]

	var point := MagnetSpawnPoint.pick_from_rolls(rolls, CENTER, WORLD, _build_config())

	assert_almost_eq(point.x, 1770.0, 0.001)
	assert_almost_eq(point.y, 844.0, 0.001)


func test_when_every_candidate_is_beyond_the_maximum_the_center_of_the_world_is_taken() -> void:
	# Figur in der Ecke (150, 150), Höchstabstand 300: (2850, 1538), (2850, 150), (150, 1538).
	var config := _build_config()
	config.min_distance_from_player_px = 100.0
	config.max_distance_from_player_px = 300.0
	var rolls: Array[Vector2] = [Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]

	var point := MagnetSpawnPoint.pick_from_rolls(rolls, Vector2(150.0, 150.0), WORLD, config)

	assert_eq(point, CENTER)


func test_without_a_maximum_distance_a_far_candidate_is_taken() -> void:
	var config := _build_config()
	config.max_distance_from_player_px = 0.0
	var rolls: Array[Vector2] = [Vector2(0.0, 0.5)]

	assert_eq(MagnetSpawnPoint.pick_from_rolls(rolls, CENTER, WORLD, config), Vector2(150, 844))


func test_only_the_first_twenty_attempts_count() -> void:
	var rolls: Array[Vector2] = []
	for attempt in MagnetSpawnPoint.MAX_ATTEMPTS:
		rolls.append(Vector2(0.5, 0.5))
	rolls.append(Vector2(0.25, 0.5))

	var point := MagnetSpawnPoint.pick_from_rolls(rolls, CENTER, WORLD, _build_config())

	assert_eq(MagnetSpawnPoint.MAX_ATTEMPTS, 20)
	assert_eq(point, CENTER, "Rückfall, nicht der 21. Versuch (825, 844)")


func test_a_seed_gives_its_point_from_two_rolls_per_attempt_x_first() -> void:
	var rng := _seeded(7)
	var twin := _seeded(7)
	var twin_rolls: Array[Vector2] = []
	for attempt in MagnetSpawnPoint.MAX_ATTEMPTS:
		var x_roll := twin.randf()
		var y_roll := twin.randf()
		twin_rolls.append(Vector2(x_roll, y_roll))

	var point := MagnetSpawnPoint.pick(CENTER, WORLD, _build_config(), rng)

	assert_eq(point, MagnetSpawnPoint.pick_from_rolls(twin_rolls, CENTER, WORLD, _build_config()))
	assert_eq(rng.state, twin.state, "immer 40 Würfe")
	assert_eq(MagnetSpawnPoint.pick(CENTER, WORLD, _build_config(), _seeded(7)), point)


func test_over_many_seeds_the_point_lies_in_the_world_and_in_the_distance_band() -> void:
	var config := _build_config()
	for seed_value in 200:
		var point := MagnetSpawnPoint.pick(CENTER, WORLD, config, _seeded(seed_value))
		var distance := point.distance_to(CENTER)

		assert_between(point.x, 150.0, 2850.0, "Seed %d" % seed_value)
		assert_between(point.y, 150.0, 1538.0, "Seed %d" % seed_value)
		assert_between(distance, 400.0, 1100.0, "Seed %d" % seed_value)
