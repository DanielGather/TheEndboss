extends FireballWeaponTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Ein Geschoss der Frostlanze zeigt statt
# des Feuerballs einen Eiskristall mit Nebelschleppe (`FrostLanceShape`); der zweite Feuerball des
# Zwillingsfeuers bleibt ein Feuerball. Die Domain markiert die Geschosse
# (`FireballFlight.is_lance`):
# im Dungeon die `DungeonFireballShots` mit `frost_lance`, im Boss-Kampf der `BossFireballBoost`
# der Lanze. Mit Sog kreist ein Wirbel um das Geschoss; steckende Zeitzünder zeigen ihre Ladung.

const ProjectileScene = preload("res://src/features/boss_arena/fireball_projectile.tscn")
const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"


func _projectile_for(flight: FireballFlight) -> FireballProjectile:
	var projectile := ProjectileScene.instantiate() as FireballProjectile
	projectile.setup(flight, null, weapon.sprite_config, 22.5)
	return add_child_autofree(projectile) as FireballProjectile


func test_a_lance_flight_shows_the_ice_crystal_with_a_trail_of_mist() -> void:
	var flight := FlightFixture.flight_at(Vector2.ZERO)
	flight.is_lance = true
	var projectile := _projectile_for(flight)
	var lance := projectile.get_node_or_null("FrostLance") as FrostLanceShape

	assert_true(projectile.is_lance_shown())
	assert_not_null(lance)
	assert_eq(lance.get_crystal_polygon().size(), 6)
	for step in 20:
		flight.traveled_px += 12.0
		flight.position += Vector2(12.0, 0.0)
		projectile.sync_to_flight()
	var look := (load(LANCE_PATH) as FrostLanceConfig).look
	assert_eq(lance.get_mist_point_count(), look.mist_point_count)


func test_a_plain_or_twin_flight_stays_a_fireball() -> void:
	var twin := FlightFixture.flight_at(Vector2.ZERO)
	twin.is_lance = true
	twin.is_twin = true

	assert_false(_projectile_for(FlightFixture.flight_at(Vector2.ZERO)).is_lance_shown())
	assert_false(_projectile_for(twin).is_lance_shown())


func test_a_lance_keeps_the_marks_of_its_course_runes() -> void:
	var flight := FlightFixture.flight_at(Vector2.ZERO)
	flight.is_lance = true
	var course := ProjectileCourse.new()
	course.pull_radius_px = 100.0
	flight.rune_course = course
	var projectile := _projectile_for(flight)
	var marks := projectile.get_node_or_null("CourseMarks") as ProjectileCourseMarks

	assert_true(projectile.is_lance_shown())
	assert_not_null(marks)
	assert_true(marks.has_vortex())


func test_the_lance_boost_marks_its_flights() -> void:
	var boost := BossFireballBoost.new()
	FrostLanceArenaSpell.apply_lance(boost, load(LANCE_PATH) as FrostLanceConfig)
	var flight := FlightFixture.flight_at(Vector2.ZERO)

	boost.apply_to_flight(flight)

	assert_true(flight.is_lance)


func test_a_pulling_flight_shows_a_vortex() -> void:
	var flight := FlightFixture.flight_at(Vector2.ZERO)
	var course := ProjectileCourse.new()
	course.pull_radius_px = 100.0
	flight.rune_course = course
	var marks := _projectile_for(flight).get_node_or_null("CourseMarks") as ProjectileCourseMarks

	assert_not_null(marks)
	assert_true(marks.has_vortex())


func test_stuck_delayed_charges_are_shown_until_they_blow() -> void:
	var marks := DelayedChargeMarks.create(weapon.sprite_config.course_look)
	add_child_autofree(marks)
	var charges := DelayedBlastCharges.new()
	var flight := FlightFixture.flight_at(Vector2(50, 0))
	var course := ProjectileCourse.new()
	course.delayed_blast_percent = 140.0
	course.delayed_blast_ms = 1000.0
	flight.rune_course = course
	charges.add(flight, "7", Vector2.ZERO, 10.0)

	marks.show_charges(charges.get_charges())
	assert_eq(marks.get_shown_count(), 1)
	charges.advance(1000.0, {} as Dictionary[String, Vector2])
	marks.show_charges(charges.get_charges())

	assert_eq(marks.get_shown_count(), 0)
