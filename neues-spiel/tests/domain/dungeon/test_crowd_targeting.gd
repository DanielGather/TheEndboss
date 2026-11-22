extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.1): Der Weltenbrecher zielt auf die dichteste Gegnergruppe.


func _enemy(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 20.0)


func test_it_picks_the_enemy_with_the_most_neighbours_in_the_group_radius() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("alone", Vector2(100, 0)),
		_enemy("pack_a", Vector2(500, 500)),
		_enemy("pack_b", Vector2(540, 500)),
		_enemy("pack_c", Vector2(520, 540)),
	]

	var point := CrowdTargeting.find_densest_point(enemies, Vector2.ZERO, 1000.0, 100.0)

	assert_true([Vector2(500, 500), Vector2(540, 500), Vector2(520, 540)].has(point))


func test_a_tie_goes_to_the_enemy_closer_to_the_center() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("far", Vector2(800, 0)), _enemy("near", Vector2(200, 0))
	]

	assert_eq(
		CrowdTargeting.find_densest_point(enemies, Vector2.ZERO, 1000.0, 50.0), Vector2(200, 0)
	)


func test_enemies_outside_the_search_radius_do_not_count_as_targets() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("outside", Vector2(2000, 0))]

	assert_eq(
		CrowdTargeting.find_densest_point(enemies, Vector2.ZERO, 1000.0, 100.0),
		CrowdTargeting.NO_POINT
	)
