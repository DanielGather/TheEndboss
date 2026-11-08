extends GutTest

# Zum Strahlenkreuz (PRD Warlock-Mechaniken, Abschnitt 10) gibt es keine Referenz in TheIdle: alle
# Tests sind neu, die Erwartung von Hand gerechnet. Winkel, Drehung und Rechtecke der Strahlen. Die
# Zeitachse steht in test_rotating_beams_ability.gd: Der Zauber beginnt im 10. Schritt (Abklingzeit
# 1 s, Schritte zu 100 ms), die Strahlen drehen sich ab Schritt 33 (ein Schritt = 100 ms Drehzeit).
# Standardwerte: 4 Strahlen, Tempo 40 Grad pro Sekunde, wachsend auf 55 in 6 s.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const CENTER: Vector2 = Vector2(900.0, 506.5)
const STEP_MS: float = 100.0

var _config: WarlockRotatingBeamsConfig
var _rng: RandomNumberGenerator
var _far_player: CircleHitbox = CircleHitbox.create(Vector2(100.0, 100.0), 18.0)


func before_each() -> void:
	_config = WarlockRotatingBeamsConfig.new()
	_config.cooldown_s = 1.0
	_config.randomize_start_angle = false
	_config.random_direction = false
	# Feste Zeitachse der Tests: 6 s Drehung, ohne Richtungswechsel (eigene Tests unten).
	_config.active_sec = 6.0
	_config.change_direction = false
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


func _after(step_count: int) -> RotatingBeamsAbility:
	var ability := RotatingBeamsAbility.create(_config)
	for step in step_count:
		ability.advance(STEP_MS, CENTER, _far_player, ARENA, 1.0, 1.0, true, true, _rng)
	return ability


func _degrees(angle_rad: float) -> float:
	return fposmod(rad_to_deg(angle_rad), 360.0)


func test_four_beams_stand_at_the_start_angle_and_every_ninety_degrees() -> void:
	var angles := _after(10).get_beam_angles()

	assert_eq(angles.size(), 4)
	assert_almost_eq(_degrees(angles[0]), 0.0, 0.001)
	assert_almost_eq(_degrees(angles[1]), 90.0, 0.001)
	assert_almost_eq(_degrees(angles[2]), 180.0, 0.001)
	assert_almost_eq(_degrees(angles[3]), 270.0, 0.001)


func test_the_beam_count_comes_from_the_config() -> void:
	_config.beam_count = 3

	var angles := _after(10).get_beam_angles()

	assert_eq(angles.size(), 3)
	assert_almost_eq(_degrees(angles[1]), 120.0, 0.001)
	assert_almost_eq(_degrees(angles[2]), 240.0, 0.001)


func test_a_random_start_angle_comes_from_the_generator_and_shifts_all_beams() -> void:
	_config.randomize_start_angle = true
	var twin := RandomNumberGenerator.new()
	twin.seed = 1
	var expected_start_deg := twin.randf() * 360.0

	var ability := _after(10)
	var angles := ability.get_beam_angles()

	assert_almost_eq(rad_to_deg(ability.get_start_angle()), expected_start_deg, 0.001)
	assert_almost_eq(_degrees(angles[0]), fposmod(expected_start_deg, 360.0), 0.001)
	assert_almost_eq(_degrees(angles[1]), fposmod(expected_start_deg + 90.0, 360.0), 0.001)


func test_without_a_random_start_angle_the_generator_is_not_asked_for_it() -> void:
	var twin := RandomNumberGenerator.new()
	twin.seed = 1

	var ability := _after(10)

	assert_eq(ability.get_start_angle(), 0.0)
	assert_eq(_rng.randf(), twin.randf(), "kein Wurf verbraucht")


func test_a_random_direction_comes_from_the_generator() -> void:
	_config.random_direction = true
	var lefts := 0
	var rights := 0
	for seed_value in range(1, 31):
		_rng.seed = seed_value
		var twin := RandomNumberGenerator.new()
		twin.seed = seed_value
		var expected := 1.0 if twin.randf() < 0.5 else -1.0

		assert_eq(_after(10).get_rotation_direction(), expected, "Seed %d" % seed_value)
		lefts += 1 if expected < 0.0 else 0
		rights += 1 if expected > 0.0 else 0

	assert_gt(lefts, 0)
	assert_gt(rights, 0)


func test_the_direction_is_clockwise_when_it_is_not_random() -> void:
	assert_eq(_after(10).get_rotation_direction(), 1.0)


func test_the_beams_stand_still_during_the_warning() -> void:
	var angles := _after(30).get_beam_angles()

	assert_almost_eq(_degrees(angles[0]), 0.0, 0.001)


func test_the_beams_turn_with_a_growing_speed() -> void:
	# t Sekunden nach dem Beginn des Drehens: 40 t + 0,5 (15 / 6) t², bei t = 2: 80 + 5 = 85 Grad, bei
	# t = 6: 240 + 45 = 285 Grad. Schritt 33 beginnt das Drehen, Schritt 53 ist 2 s später.
	assert_almost_eq(_degrees(_after(33).get_beam_angles()[0]), 0.0, 0.001)
	assert_almost_eq(_degrees(_after(53).get_beam_angles()[0]), 85.0, 0.001)
	assert_almost_eq(
		_degrees(_after(92).get_beam_angles()[0]), 40.0 * 5.9 + 1.25 * 5.9 * 5.9, 0.001
	)


func test_with_equal_speeds_the_turn_is_constant() -> void:
	_config.rotation_deg_per_sec_max = 40.0

	assert_almost_eq(_degrees(_after(53).get_beam_angles()[0]), 80.0, 0.001)
	assert_almost_eq(_degrees(_after(73).get_beam_angles()[0]), 160.0, 0.001)


func test_a_counterclockwise_turn_goes_the_other_way() -> void:
	_config.random_direction = true
	_rng.seed = 1
	var twin := RandomNumberGenerator.new()
	twin.seed = 1
	var direction := 1.0 if twin.randf() < 0.5 else -1.0

	var turned_deg := rad_to_deg(_after(53).get_beam_angles()[0])

	assert_almost_eq(turned_deg, 85.0 * direction, 0.001)


func test_the_beams_stay_where_they_ended_while_they_fade() -> void:
	# Nach 6 s: 285 Grad.
	assert_almost_eq(_degrees(_after(94).get_beam_angles()[0]), 285.0, 0.001)


func test_a_beam_is_a_rectangle_from_the_safe_radius_to_beyond_the_arena() -> void:
	# Halbe Diagonale: Wurzel aus 1800² + 1013² = 2065,47, halbiert 1032,74, plus Puffer 100 =
	# 1132,74. Vom Schutzradius 40 an bleiben 1092,74, also halbe Länge 546,37 und Mitte bei 40 +
	# 546,37 = 586,37 vom Boss.
	var boxes := _after(10).get_beam_boxes(CENTER, ARENA)

	assert_eq(boxes.size(), 4)
	assert_almost_eq(boxes[0].half_length_px, 546.37, 0.05)
	assert_almost_eq(boxes[0].half_thickness_px, 14.0, 0.001)
	assert_almost_eq(boxes[0].center.x, CENTER.x + 586.37, 0.05)
	assert_almost_eq(boxes[0].center.y, CENTER.y, 0.001)
	assert_almost_eq(boxes[1].center.x, CENTER.x, 0.05)
	assert_almost_eq(boxes[1].center.y, CENTER.y + 586.37, 0.05)
	assert_almost_eq(boxes[2].center.x, CENTER.x - 586.37, 0.05)


func test_the_long_axis_of_each_box_follows_its_beam() -> void:
	# Ein Punkt 300 vom Boss entfernt auf dem Strahl liegt im Rechteck, 300 daneben nicht.
	for beam_index in 4:
		var box := _after(10).get_beam_boxes(CENTER, ARENA)[beam_index]
		var direction := Vector2.from_angle(deg_to_rad(90.0 * beam_index))
		var on_beam := CircleHitbox.create(CENTER + direction * 300.0, 1.0)
		var beside_beam := CircleHitbox.create(
			CENTER + direction * 300.0 + direction.orthogonal() * 40.0, 1.0
		)

		assert_true(ObbCollision.circle_intersects_obb(on_beam, box), "Strahl %d" % beam_index)
		assert_false(ObbCollision.circle_intersects_obb(beside_beam, box), "Strahl %d" % beam_index)


# --- Richtungswechsel ---


func test_the_direction_change_time_is_rolled_between_the_limits() -> void:
	_config.change_direction = true
	_config.direction_change_min_sec = 4.0
	_config.direction_change_max_sec = 10.0
	var seen: Array[float] = []
	for seed_value in range(1, 21):
		_rng.seed = seed_value
		var change_s := _after(10).get_direction_change_s()
		assert_between(change_s, 4.0, 10.0, "Seed %d" % seed_value)
		seen.append(change_s)

	assert_gt(seen.max() - seen.min(), 2.0, "die Zeitpunkte sind verschieden")


func test_without_a_direction_change_there_is_none_and_no_roll_is_used() -> void:
	var twin := RandomNumberGenerator.new()
	twin.seed = 1

	var ability := _after(10)

	assert_eq(ability.get_direction_change_s(), INF)
	assert_eq(_rng.randf(), twin.randf())


func test_the_beams_turn_back_after_the_direction_change() -> void:
	# Wechsel nach 2 s: 40 * 2 + 1,25 * 4 = 85 Grad; bei t = 4 wären es 180, es sind 2 * 85 - 180 =
	# -10 Grad. Das Drehen beginnt im Schritt 33, Schritt 73 ist 4 s später.
	_config.change_direction = true
	_config.direction_change_min_sec = 2.0
	_config.direction_change_max_sec = 2.0

	assert_almost_eq(_degrees(_after(53).get_beam_angles()[0]), 85.0, 0.001)
	assert_almost_eq(_degrees(_after(73).get_beam_angles()[0]), 350.0, 0.001)


func test_the_rotation_speed_factor_of_the_enrage_scales_the_turn() -> void:
	# Nach 2 s ohne Faktor 85 Grad (siehe oben), mit Faktor 2 genau doppelt so viel.
	var ability := RotatingBeamsAbility.create(_config)
	for step in 53:
		ability.advance(STEP_MS, CENTER, _far_player, ARENA, 1.0, 1.0, true, true, _rng, 2.0)

	assert_almost_eq(_degrees(ability.get_beam_angles()[0]), 170.0, 0.001)
