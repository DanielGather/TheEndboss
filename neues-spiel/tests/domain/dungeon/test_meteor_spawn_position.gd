extends GutTest

# Portiert aus meteorSpawnPosition.test.ts (TheIdle, features/dungeon/model/), 6 Tests. Die
# Referenz gibt `random: () => number` mit festen Zahlen vor ("sequentialRandom"); ein
# `RandomNumberGenerator` lässt sich nicht auf bestimmte Werte setzen (ein Wurf von genau 0 oder 1
# wäre nie zu erreichen). Deshalb ist der Kern `place_from_rolls` rein: Er bekommt die Würfe als
# Liste ((Winkel-Wurf, Abstand-Wurf) je Versuch), und `find_valid` würfelt sie mit dem Generator.
# Die sechs Tests laufen gegen den Kern, die Zusätze gegen `find_valid` mit festem Seed.

const WORLD_2000: Vector2 = Vector2(2000.0, 2000.0)


## Eine Liste gleicher Versuche (die Referenz wiederholt ihre Folge zyklisch).
func _repeat(roll_pair: Vector2, times: int) -> Array[Vector2]:
	var rolls: Array[Vector2] = []
	for attempt in times:
		rolls.append(roll_pair)
	return rolls


func _meteor(position: Vector2, radius: float) -> CircleHitbox:
	return CircleHitbox.create(position, radius)


func test_returns_the_players_position_when_the_sampled_distance_is_0_and_nothing_else_is_around(
) -> void:
	var rolls: Array[Vector2] = [Vector2(0.0, 0.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(500.0, 400.0), 300.0, 90.0, WORLD_2000, [], 0.25
	)

	assert_eq(position, Vector2(500.0, 400.0))


func test_never_places_a_meteor_so_its_circle_would_cross_the_world_edge_even_with_a_huge_radius(
) -> void:
	# Winkel 2 Pi, Abstand maximal: weit außerhalb der Karte; jeder Versuch fällt durch.
	var rolls := _repeat(Vector2(1.0, 1.0), MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS)

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(0.0, 0.0), 100000.0, 90.0, Vector2(1000.0, 800.0), [], 0.25
	)

	assert_gte(position.x, 90.0)
	assert_lte(position.x, 1000.0 - 90.0)
	assert_gte(position.y, 90.0)
	assert_lte(position.y, 800.0 - 90.0)


func test_rejects_a_candidate_that_overlaps_an_existing_meteor_by_more_than_allowed() -> void:
	var existing: Array[CircleHitbox] = [_meteor(Vector2(100.0, 100.0), 50.0)]
	# 1. Versuch: Winkel 0, Abstand 0 = genau auf dem bestehenden Meteor (abgelehnt).
	# 2. Versuch: Winkel 0, Abstand 1 * 300 = weit genug weg (angenommen).
	var rolls: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.0, 1.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(100.0, 100.0), 300.0, 50.0, WORLD_2000, existing, 0.0
	)

	assert_eq(position, Vector2(400.0, 100.0))


func test_accepts_a_candidate_exactly_at_the_allowed_overlap_boundary() -> void:
	# Nötiger Abstand = (50 + 50) * (1 - 0,25) = 75; ein Kandidat genau 75 entfernt wird akzeptiert.
	var existing: Array[CircleHitbox] = [_meteor(Vector2(500.0, 500.0), 50.0)]
	var rolls: Array[Vector2] = [Vector2(0.0, 75.0 / 300.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(500.0, 500.0), 300.0, 50.0, WORLD_2000, existing, 0.25
	)

	assert_almost_eq(position.x, 575.0, 0.00001)
	assert_almost_eq(position.y, 500.0, 0.00001)


func test_keeps_placements_at_least_the_required_distance_apart_within_the_same_spawn_batch(
) -> void:
	var placed_so_far: Array[CircleHitbox] = [_meteor(Vector2(200.0, 200.0), 100.0)]
	# Kandidat 1 (Abstand 50) ist zu nah, Kandidat 2 (Abstand 250) wird angenommen.
	var rolls: Array[Vector2] = [Vector2(0.0, 50.0 / 400.0), Vector2(0.0, 250.0 / 400.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(200.0, 200.0), 400.0, 100.0, Vector2(3000.0, 3000.0), placed_so_far, 0.0
	)

	assert_gte(position.distance_to(Vector2(200.0, 200.0)), 200.0)


func test_falls_back_to_a_valid_on_screen_position_when_every_candidate_overlaps_too_much() -> void:
	# Ein einziger riesiger bestehender Meteor deckt jede erreichbare Position ab.
	var existing: Array[CircleHitbox] = [_meteor(Vector2(500.0, 500.0), 5000.0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var position := MeteorSpawnPosition.find_valid(
		Vector2(500.0, 500.0), 50.0, 90.0, Vector2(1000.0, 1000.0), existing, 0.0, rng
	)

	assert_gte(position.x, 90.0)
	assert_lte(position.x, 1000.0 - 90.0)
	assert_gte(position.y, 90.0)
	assert_lte(position.y, 1000.0 - 90.0)


# --- Zusätze (nicht in der Referenz) ---


func test_a_candidate_outside_the_world_is_skipped_and_the_next_valid_one_is_used() -> void:
	# Spieler am linken Rand: Versuch 1 zeigt nach links (x = 50 < 90, abgelehnt), Versuch 2 nach
	# rechts (x = 150).
	var rolls: Array[Vector2] = [Vector2(0.5, 1.0), Vector2(0.0, 1.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(100.0, 500.0), 50.0, 90.0, WORLD_2000, [], 0.25
	)

	assert_almost_eq(position.x, 150.0, 0.00001)
	assert_almost_eq(position.y, 500.0, 0.00001)


func test_the_fallback_is_the_first_on_screen_candidate_not_a_later_one() -> void:
	var existing: Array[CircleHitbox] = [_meteor(Vector2(500.0, 500.0), 5000.0)]
	# Beide Kandidaten liegen im Bild und sind zu nah; der erste (Abstand 10 nach rechts) zählt.
	var rolls: Array[Vector2] = [Vector2(0.0, 0.1), Vector2(0.5, 0.2)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(500.0, 500.0), 100.0, 90.0, WORLD_2000, existing, 0.0
	)

	assert_almost_eq(position.x, 510.0, 0.00001)
	assert_almost_eq(position.y, 500.0, 0.00001)


func test_the_fallback_without_any_on_screen_candidate_is_the_player_clamped_to_the_world() -> void:
	var rolls := _repeat(Vector2(1.0, 1.0), MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS)

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(-50.0, 5000.0), 100000.0, 90.0, Vector2(1000.0, 800.0), [], 0.25
	)

	assert_eq(position, Vector2(90.0, 710.0))


func test_only_the_first_attempts_up_to_the_budget_count() -> void:
	var existing: Array[CircleHitbox] = [_meteor(Vector2(500.0, 500.0), 100.0)]
	# Die ersten 20 Versuche (Abstand 50) liegen zu nah am bestehenden Meteor (nötig: 110).
	var rolls := _repeat(Vector2(0.0, 0.05), MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS)
	# Der 21. Versuch (Abstand 1000) wäre gültig; er darf nicht mehr gelten.
	rolls.append(Vector2(0.0, 1.0))

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(500.0, 500.0), 1000.0, 10.0, Vector2(3000.0, 3000.0), existing, 0.0
	)

	# Rückfall: der erste Kandidat im Bild (Abstand 50 nach rechts).
	assert_almost_eq(position.x, 550.0, 0.00001)
	assert_almost_eq(position.y, 500.0, 0.00001)


func test_find_valid_stays_in_the_world_and_clear_of_existing_meteors_for_many_seeds() -> void:
	var existing: Array[CircleHitbox] = [_meteor(Vector2(700.0, 700.0), 120.0)]
	var rng := RandomNumberGenerator.new()

	for seed_value in range(1, 40):
		rng.seed = seed_value
		var position := MeteorSpawnPosition.find_valid(
			Vector2(700.0, 700.0), 400.0, 120.0, WORLD_2000, existing, 0.25, rng
		)

		assert_true(position.x >= 120.0 and position.x <= 1880.0, "x, Seed %d" % seed_value)
		assert_true(position.y >= 120.0 and position.y <= 1880.0, "y, Seed %d" % seed_value)
		assert_gte(
			position.distance_to(Vector2(700.0, 700.0)), 240.0 * 0.75, "Seed %d" % seed_value
		)


func test_find_valid_always_rolls_the_whole_budget_so_the_next_draw_does_not_depend_on_the_outcome(
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var twin := RandomNumberGenerator.new()
	twin.seed = 99

	MeteorSpawnPosition.find_valid(Vector2(900.0, 900.0), 300.0, 90.0, WORLD_2000, [], 0.25, rng)
	for roll_index in MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS * 2:
		twin.randf()

	assert_eq(rng.randf(), twin.randf())


func test_the_budget_is_20_attempts() -> void:
	assert_eq(MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS, 20)


func test_a_candidate_exactly_on_the_edge_of_the_allowed_area_is_inside() -> void:
	# Welt 1000 x 1000, Radius 90: erlaubt ist x und y von 90 bis 910 einschließlich. Der zweite
	# Versuch (10 Einheiten zur Mitte hin) wäre auch gültig und darf den ersten nicht ersetzen.
	var world := Vector2(1000.0, 1000.0)
	var edge_points: Array[Vector2] = [
		Vector2(90.0, 500.0), Vector2(910.0, 500.0), Vector2(500.0, 90.0), Vector2(500.0, 910.0)
	]
	var inward_angle_rolls: Array[float] = [0.0, 0.5, 0.25, 0.75]

	for point_index in edge_points.size():
		var rolls: Array[Vector2] = [
			Vector2(0.0, 0.0), Vector2(inward_angle_rolls[point_index], 0.1)
		]

		var position := MeteorSpawnPosition.place_from_rolls(
			rolls, edge_points[point_index], 100.0, 90.0, world, [], 0.25
		)

		assert_almost_eq(position.x, edge_points[point_index].x, 0.00001)
		assert_almost_eq(position.y, edge_points[point_index].y, 0.00001)


func test_a_world_smaller_than_the_meteor_still_gives_a_position() -> void:
	# Welt 100 x 100, Radius 90: Der erlaubte Bereich schrumpft auf den Punkt (90, 90); eine Figur
	# weit außerhalb wird dorthin begrenzt (nicht auf 10, den "Rand" der Welt abzüglich des Radius).
	var rolls: Array[Vector2] = [Vector2(0.0, 0.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(200.0, 200.0), 100.0, 90.0, Vector2(100.0, 100.0), [], 0.25
	)

	assert_eq(position, Vector2(90.0, 90.0))


func test_a_candidate_exactly_at_the_required_distance_wins_over_a_later_one() -> void:
	# Sonst käme der zweite Versuch (nach links, Abstand 300) zum Zug.
	var existing: Array[CircleHitbox] = [_meteor(Vector2(500.0, 500.0), 50.0)]
	var rolls: Array[Vector2] = [Vector2(0.0, 75.0 / 300.0), Vector2(0.5, 1.0)]

	var position := MeteorSpawnPosition.place_from_rolls(
		rolls, Vector2(500.0, 500.0), 300.0, 50.0, WORLD_2000, existing, 0.25
	)

	assert_almost_eq(position.x, 575.0, 0.00001)


func test_find_valid_rolls_the_angle_first_and_the_distance_second_for_each_attempt() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var twin := RandomNumberGenerator.new()
	twin.seed = 5
	var expected_rolls: Array[Vector2] = []
	for attempt in MeteorSpawnPosition.MAX_PLACEMENT_ATTEMPTS:
		var angle_roll := twin.randf()
		var distance_roll := twin.randf()
		expected_rolls.append(Vector2(angle_roll, distance_roll))
	var existing: Array[CircleHitbox] = [_meteor(Vector2(900.0, 900.0), 5000.0)]

	var found := MeteorSpawnPosition.find_valid(
		Vector2(900.0, 900.0), 300.0, 90.0, WORLD_2000, existing, 0.0, rng
	)
	var expected := MeteorSpawnPosition.place_from_rolls(
		expected_rolls, Vector2(900.0, 900.0), 300.0, 90.0, WORLD_2000, existing, 0.0
	)

	# Mit dem riesigen Meteor gilt der Rückfall: der erste Kandidat, also vom ersten Wurf-Paar.
	assert_eq(found, expected)
