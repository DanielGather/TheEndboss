extends FireballWeaponTestCase

# Neu (PRD Kettenblitz/Pulsschlag 7, Etappe 10): Abpraller und Zielsuche sind am Geschoss zu sehen.
# Prallt es ab, sprüht am Abprallpunkt ein Funke (`spark_duration_ms` 240 aus der Config); lenkt
# es, zieht es einen Schweif aus höchstens `trail_point_count` (18) Punkten im Abstand
# `trail_spacing_px` (9) hinter sich her. Ohne diese Runen gibt es keins von beiden.

const ProjectileScene = preload("res://src/features/boss_arena/fireball_projectile.tscn")


func _projectile_for(flight: FireballFlight) -> FireballProjectile:
	var projectile := ProjectileScene.instantiate() as FireballProjectile
	projectile.setup(flight, null, weapon.sprite_config, 22.5)
	return add_child_autofree(projectile) as FireballProjectile


func _marks_of(projectile: FireballProjectile) -> ProjectileCourseMarks:
	return projectile.get_node_or_null("CourseMarks") as ProjectileCourseMarks


func test_the_real_config_has_a_valid_course_look() -> void:
	var look := weapon.sprite_config.course_look

	assert_not_null(look)
	assert_eq(look.validate(), [] as Array[String])
	assert_eq(look.spark_duration_ms, 240.0)
	assert_eq(look.trail_point_count, 18)


func test_a_plain_projectile_shows_no_marks() -> void:
	var projectile := _projectile_for(FlightFixture.flight_at(Vector2.ZERO))

	assert_null(_marks_of(projectile))


func test_a_bounce_sprays_a_spark_at_the_bounce_point_for_its_duration() -> void:
	var flight := FlightFixture.flight_at(Vector2.ZERO)
	flight.bounces_remaining = 2
	var projectile := _projectile_for(flight)
	var marks := _marks_of(projectile)
	assert_not_null(marks)
	assert_false(marks.is_sparking(), "noch nicht abgeprallt")

	flight.position = Vector2(120.0, 40.0)
	flight.bounces_remaining = 1
	projectile.sync_to_flight()

	assert_true(marks.is_sparking())
	assert_eq(marks.get_spark_position(), projectile.global_position)
	marks._process(0.2)
	assert_true(marks.is_sparking(), "nach 200 ms noch zu sehen")
	marks._process(0.05)
	assert_false(marks.is_sparking(), "nach 250 ms vorbei")


func test_seeking_draws_a_trail_that_grows_with_the_flight_up_to_its_length() -> void:
	var flight := FlightFixture.flight_at(Vector2.ZERO)
	flight.seek_turn_deg_per_s = 60.0
	var projectile := _projectile_for(flight)
	var marks := _marks_of(projectile)
	assert_not_null(marks)
	assert_eq(marks.get_trail_point_count(), 1)

	for step in 30:
		flight.traveled_px += 10.0
		flight.position += Vector2(10.0, float(step))
		projectile.sync_to_flight()

	assert_eq(marks.get_trail_point_count(), 18, "höchstens trail_point_count")
	assert_false(marks.is_sparking(), "ohne Abpraller kein Funke")


func test_a_broken_course_look_is_reported() -> void:
	var look := ProjectileCourseLook.new()
	look.trail_point_count = 1
	look.spark_duration_ms = 0.0

	var problems := look.validate()

	assert_eq(problems.size(), 2)
