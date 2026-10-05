extends GutTest

# Zu tickHazardZones und isPointInZone (bossPhase.utils.ts, TheIdle) gibt es in der Referenz keinen
# Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Eine Zone: erst `WARNING` (Warnzeit),
# dann `ACTIVE` (volle Aktivzeit, ohne den Überschuss des Schritts), dann weg.

const WARNING_MS: float = 1000.0
const ACTIVE_MS: float = 2500.0


func _warning_zone(zone_id: int = 1) -> HazardZone:
	return HazardZone.create_warning(zone_id, Vector2(100.0, 200.0), 50.0, WARNING_MS, ACTIVE_MS)


func _active_zone(remaining_ms: float, has_hit_player: bool = false) -> HazardZone:
	return HazardZone.create(
		7,
		Vector2(300.0, 400.0),
		50.0,
		HazardZone.State.ACTIVE,
		remaining_ms,
		ACTIVE_MS,
		has_hit_player
	)


func _tick_one(zone: HazardZone, delta_ms: float) -> Array[HazardZone]:
	var zones: Array[HazardZone] = [zone]
	return HazardZone.tick_all(zones, delta_ms)


# --- Anlegen ---


func test_a_new_zone_starts_in_warning_with_the_full_warning_time() -> void:
	var zone := _warning_zone()

	assert_eq(zone.state, HazardZone.State.WARNING)
	assert_eq(zone.remaining_ms, WARNING_MS)
	assert_eq(zone.active_duration_ms, ACTIVE_MS)
	assert_false(zone.has_hit_player)


func test_a_zone_keeps_its_id_position_and_radius() -> void:
	var zone := _warning_zone(42)

	assert_eq(zone.id, 42)
	assert_eq(zone.position, Vector2(100.0, 200.0))
	assert_eq(zone.radius, 50.0)


# --- Warnung ---


func test_a_warning_counts_down_and_stays_a_warning() -> void:
	var ticked := _tick_one(_warning_zone(), 400.0)

	assert_eq(ticked.size(), 1)
	assert_eq(ticked[0].state, HazardZone.State.WARNING)
	assert_eq(ticked[0].remaining_ms, 600.0)


func test_a_warning_that_runs_out_exactly_becomes_active_for_the_full_active_time() -> void:
	var ticked := _tick_one(_warning_zone(), 1000.0)

	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[0].remaining_ms, ACTIVE_MS)


func test_the_overshoot_of_a_step_is_not_taken_from_the_active_time() -> void:
	# 1500 ms gegen 1000 ms Warnung: Die Zone wird aktiv mit den vollen 2500 ms (nicht 2000).
	var ticked := _tick_one(_warning_zone(), 1500.0)

	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[0].remaining_ms, ACTIVE_MS)


func test_a_huge_step_makes_the_zone_active_not_gone() -> void:
	var ticked := _tick_one(_warning_zone(), 100000.0)

	assert_eq(ticked.size(), 1)
	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)


# --- Aktiv ---


func test_an_active_zone_counts_down() -> void:
	var ticked := _tick_one(_active_zone(2500.0), 1000.0)

	assert_eq(ticked[0].state, HazardZone.State.ACTIVE)
	assert_eq(ticked[0].remaining_ms, 1500.0)


func test_an_active_zone_that_runs_out_exactly_is_gone() -> void:
	assert_eq(_tick_one(_active_zone(1000.0), 1000.0).size(), 0)


func test_an_active_zone_past_its_time_is_gone() -> void:
	assert_eq(_tick_one(_active_zone(1000.0), 1001.0).size(), 0)


func test_an_active_zone_just_before_its_end_is_still_there() -> void:
	assert_eq(_tick_one(_active_zone(1000.0), 999.0).size(), 1)


# --- Mehrere Zonen, Treffer ---


func test_a_tick_keeps_the_order_and_drops_only_the_ended_zones() -> void:
	var zones: Array[HazardZone] = [
		HazardZone.create_warning(1, Vector2.ZERO, 50.0, 1000.0, ACTIVE_MS),
		HazardZone.create(2, Vector2.ZERO, 50.0, HazardZone.State.ACTIVE, 300.0, ACTIVE_MS, false),
		HazardZone.create_warning(3, Vector2.ZERO, 50.0, 5000.0, ACTIVE_MS),
	]

	var ticked := HazardZone.tick_all(zones, 500.0)

	assert_eq(ticked.size(), 2)
	assert_eq(ticked[0].id, 1)
	assert_eq(ticked[1].id, 3)
	assert_eq(ticked[1].remaining_ms, 4500.0)


func test_a_tick_leaves_the_given_zones_unchanged() -> void:
	var zone := _warning_zone()
	var zones: Array[HazardZone] = [zone]

	HazardZone.tick_all(zones, 400.0)

	assert_eq(zones.size(), 1)
	assert_same(zones[0], zone)
	assert_eq(zone.remaining_ms, WARNING_MS)
	assert_eq(zone.state, HazardZone.State.WARNING)


func test_a_tick_of_no_zones_gives_no_zones() -> void:
	var zones: Array[HazardZone] = []

	assert_eq(HazardZone.tick_all(zones, 100.0).size(), 0)


func test_the_hit_flag_survives_the_change_to_active_and_further_ticks() -> void:
	var hit_warning := _warning_zone().with_player_hit()

	var active := _tick_one(hit_warning, 1000.0)
	var later := HazardZone.tick_all(active, 100.0)

	assert_true(active[0].has_hit_player)
	assert_true(later[0].has_hit_player)


func test_a_hit_marks_a_new_zone_and_leaves_the_old_one() -> void:
	var zone := _active_zone(2000.0)

	var hit_zone := zone.with_player_hit()

	assert_true(hit_zone.has_hit_player)
	assert_false(zone.has_hit_player)
	assert_eq(hit_zone.id, zone.id)
	assert_eq(hit_zone.position, zone.position)
	assert_eq(hit_zone.remaining_ms, zone.remaining_ms)
	assert_eq(hit_zone.state, zone.state)


# --- isPointInZone ---


func test_a_point_inside_the_radius_is_in_the_zone() -> void:
	# (130, 130) liegt 42,43 vom Mittelpunkt (100, 100) entfernt.
	var zone := HazardZone.create_warning(1, Vector2(100.0, 100.0), 50.0, WARNING_MS, ACTIVE_MS)

	assert_true(zone.contains_point(Vector2(130.0, 130.0)))


func test_a_point_exactly_on_the_radius_is_in_the_zone() -> void:
	var zone := HazardZone.create_warning(1, Vector2(100.0, 100.0), 50.0, WARNING_MS, ACTIVE_MS)

	assert_true(zone.contains_point(Vector2(150.0, 100.0)))


func test_a_point_outside_the_radius_is_not_in_the_zone() -> void:
	# (140, 140) liegt 56,57 entfernt.
	var zone := HazardZone.create_warning(1, Vector2(100.0, 100.0), 50.0, WARNING_MS, ACTIVE_MS)

	assert_false(zone.contains_point(Vector2(140.0, 140.0)))
	assert_false(zone.contains_point(Vector2(150.5, 100.0)))
