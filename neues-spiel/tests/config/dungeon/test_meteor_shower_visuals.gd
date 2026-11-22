extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 6): das Aussehen des Meteorschauers prüft sich selbst (Regel 8).


func test_a_default_look_is_valid() -> void:
	assert_eq(MeteorShowerVisuals.new().validate(), [] as Array[String])


func test_sizes_and_times_must_be_positive() -> void:
	for property_name: String in [
		"core_radius_ratio", "flash_duration_s", "scorch_duration_s", "size_reference_radius_px"
	]:
		var visuals := MeteorShowerVisuals.new()
		visuals.set(property_name, 0.0)

		var problems := visuals.validate()

		assert_eq(problems.size(), 1, property_name)
		assert_string_contains(problems[0], property_name)


func test_fractions_and_counts_are_checked() -> void:
	var visuals := MeteorShowerVisuals.new()
	visuals.warning_fill_alpha = 1.5
	visuals.trail_amount = 0
	visuals.spark_count = -1
	visuals.max_particle_effects = 0

	assert_eq(visuals.validate().size(), 4)


func test_the_meteor_config_reports_a_broken_look() -> void:
	var config := MeteorShowerConfig.new()
	config.visuals.shockwave_end_ratio = -1.0

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "visuals: shockwave_end_ratio")
