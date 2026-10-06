extends GutTest

# Portiert aus targeting.test.ts (TheIdle, features/dungeon/model/), 10 Tests. `findNearestTarget`
# gibt dort die ID oder `null` zurück; hier ist es der Kandidat selbst oder `null` ("kein Ziel").
# Zusätze am Ende.


func _target(target_id: String, x: float, y: float, radius: float = 0.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, Vector2(x, y), radius)


func _nearest_id(candidates: Array[TargetCandidate], range_px: float) -> String:
	var nearest := Targeting.find_nearest_target(Vector2.ZERO, candidates, range_px)
	return "" if nearest == null else nearest.id


func test_returns_null_when_there_are_no_candidates() -> void:
	var no_candidates: Array[TargetCandidate] = []

	assert_null(Targeting.find_nearest_target(Vector2.ZERO, no_candidates, 500.0))


func test_returns_null_when_every_candidate_is_out_of_range() -> void:
	var candidates: Array[TargetCandidate] = [_target("a", 1000.0, 0.0)]

	assert_null(Targeting.find_nearest_target(Vector2.ZERO, candidates, 500.0))


func test_picks_the_closest_candidate_not_the_first_in_the_list() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("far", 400.0, 0.0), _target("near", 100.0, 0.0), _target("middle", 250.0, 0.0)
	]

	assert_eq(_nearest_id(candidates, 500.0), "near")


func test_treats_range_as_inclusive_at_the_boundary() -> void:
	var candidates: Array[TargetCandidate] = [_target("edge", 500.0, 0.0)]

	assert_eq(_nearest_id(candidates, 500.0), "edge")


func test_ignores_a_candidate_just_outside_range_even_if_it_would_otherwise_be_nearest() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("outOfRange", 501.0, 0.0), _target("inRange", 500.0, 0.0)
	]

	assert_eq(_nearest_id(candidates, 500.0), "inRange")


func test_measures_euclidean_distance_not_axis_aligned_distance() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("diagonal", 300.0, 300.0),  # Abstand ca. 424
		_target("straight", 450.0, 0.0),  # Abstand 450
	]

	assert_eq(_nearest_id(candidates, 500.0), "diagonal")


func test_radius_search_returns_an_empty_list_when_there_are_no_candidates() -> void:
	var no_candidates: Array[TargetCandidate] = []

	assert_eq(
		Targeting.find_enemies_in_radius(Vector2.ZERO, no_candidates, 100.0), [] as Array[String]
	)


func test_radius_search_returns_every_candidate_within_radius_not_just_the_nearest() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("a", 50.0, 0.0, 10.0), _target("b", 90.0, 0.0, 10.0), _target("c", 300.0, 0.0, 10.0)
	]

	var found := Targeting.find_enemies_in_radius(Vector2.ZERO, candidates, 100.0)

	assert_eq(found, ["a", "b"] as Array[String])


func test_radius_search_counts_the_candidates_own_radius_inclusive_at_the_boundary() -> void:
	var candidates: Array[TargetCandidate] = [_target("edge", 110.0, 0.0, 10.0)]

	assert_eq(
		Targeting.find_enemies_in_radius(Vector2.ZERO, candidates, 100.0), ["edge"] as Array[String]
	)


func test_radius_search_excludes_a_candidate_just_outside_the_combined_radius() -> void:
	var candidates: Array[TargetCandidate] = [_target("outOfRange", 111.0, 0.0, 10.0)]

	assert_eq(
		Targeting.find_enemies_in_radius(Vector2.ZERO, candidates, 100.0), [] as Array[String]
	)


# --- Zusätze (nicht in der Referenz) ---


func test_a_tie_goes_to_the_first_candidate_in_the_list() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("first", 100.0, 0.0), _target("second", 0.0, 100.0)
	]

	assert_eq(_nearest_id(candidates, 500.0), "first")


func test_the_nearest_search_measures_from_the_origin_and_ignores_the_candidates_radius() -> void:
	var candidates: Array[TargetCandidate] = [_target("big", 520.0, 0.0, 100.0)]

	assert_null(Targeting.find_nearest_target(Vector2.ZERO, candidates, 500.0))
	var from_closer := Targeting.find_nearest_target(Vector2(100.0, 0.0), candidates, 500.0)
	assert_eq(from_closer.id, "big")


func test_the_radius_search_measures_from_the_given_center() -> void:
	var candidates: Array[TargetCandidate] = [_target("a", 1000.0, 1000.0, 5.0)]

	var found := Targeting.find_enemies_in_radius(Vector2(1000.0, 1010.0), candidates, 5.0)

	assert_eq(found, ["a"] as Array[String])


func test_the_radius_search_keeps_the_order_of_the_candidates() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("z", 50.0, 0.0), _target("a", 10.0, 0.0), _target("m", 30.0, 0.0)
	]

	var found := Targeting.find_enemies_in_radius(Vector2.ZERO, candidates, 100.0)

	assert_eq(found, ["z", "a", "m"] as Array[String])


func test_the_radius_search_uses_the_euclidean_distance_in_both_axes() -> void:
	var candidates: Array[TargetCandidate] = [
		_target("above", 0.0, 300.0, 10.0), _target("diagonal", 70.0, 70.0, 10.0)
	]

	var found := Targeting.find_enemies_in_radius(Vector2.ZERO, candidates, 100.0)

	assert_eq(found, ["diagonal"] as Array[String])
