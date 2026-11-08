extends GutTest

# Zum Strahlenkreuz (PRD Warlock-Mechaniken, Abschnitt 4) gibt es keine Referenz in TheIdle. Regel
# 8: alle `.tres` der Klasse laden und `validate()` aufrufen, die Werte des PRD und jede Prüfung.

const CONFIG_DIRECTORY: String = "res://src/config"
const BEAMS_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_rotating_beams.tres"


func _problems_of(config: WarlockRotatingBeamsConfig) -> String:
	return " ".join(config.validate())


func test_all_rotating_beams_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockRotatingBeamsConfig)

	assert_gt(
		all_configs.size(), 0, "Keine WarlockRotatingBeamsConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as WarlockRotatingBeamsConfig).validate(),
			[] as Array[String],
			config.resource_path
		)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(BEAMS_CONFIG_PATH) as WarlockRotatingBeamsConfig
	assert_not_null(config, "%s lässt sich nicht laden" % BEAMS_CONFIG_PATH)
	if config == null:
		return

	assert_true(config.enabled)
	assert_eq(config.teleport_out_sec, 0.4)
	assert_eq(config.teleport_marker_sec, 0.6)
	assert_eq(config.telegraph_sec, 1.0)
	assert_eq(config.active_sec, 10.0)
	assert_true(config.change_direction)
	assert_eq(config.direction_change_min_sec, 4.0)
	assert_eq(config.direction_change_max_sec, 10.0)
	assert_eq(config.fade_out_sec, 0.3)
	assert_eq(config.cooldown_s, 10.0)
	assert_eq(config.enrage_damage_taken_multiplier, 0.3)
	assert_eq(config.min_phase, 2)
	assert_eq(config.beam_count, 4)
	assert_eq(config.beam_width_px, 28.0)
	assert_eq(config.inner_safe_radius_px, 40.0)
	assert_true(config.randomize_start_angle)
	assert_eq(config.rotation_deg_per_sec, 40.0)
	assert_eq(config.rotation_deg_per_sec_max, 55.0)
	assert_true(config.random_direction)
	assert_eq(config.damage_per_hit, 25.0)
	assert_eq(config.hit_cooldown_sec, 0.5)
	assert_eq(config.boss_damage_taken_multiplier, 1.0)
	assert_eq(config.color_core.to_html(false), "ffd0c0")
	assert_eq(config.color_outer.to_html(false), "b3121a")
	assert_eq(config.glow_width_factor, 2.2)
	assert_eq(config.glow_alpha, 0.35)
	assert_eq(config.particles_per_beam, 30)


func test_the_beams_are_available_from_their_minimum_phase_and_always_in_the_enrage() -> void:
	var config := WarlockRotatingBeamsConfig.new()

	assert_false(config.is_available_in(1, false))
	assert_true(config.is_available_in(2, false))
	assert_true(config.is_available_in(1, true))


func test_disabled_beams_are_never_available() -> void:
	var config := WarlockRotatingBeamsConfig.new()
	config.enabled = false

	assert_false(config.is_available_in(2, false))
	assert_false(config.is_available_in(3, true))


func test_a_default_config_is_valid() -> void:
	assert_eq(WarlockRotatingBeamsConfig.new().validate(), [] as Array[String])


func test_a_minimum_phase_below_one_and_a_beam_count_below_one_are_rejected() -> void:
	var phase := WarlockRotatingBeamsConfig.new()
	phase.min_phase = 0
	var beams := WarlockRotatingBeamsConfig.new()
	beams.beam_count = 0

	assert_string_contains(_problems_of(phase), "min_phase")
	assert_string_contains(_problems_of(beams), "beam_count")


func test_negative_particle_amounts_are_rejected_but_zero_is_valid() -> void:
	var beams := WarlockRotatingBeamsConfig.new()
	beams.particles_per_beam = -1
	var teleport := WarlockRotatingBeamsConfig.new()
	teleport.teleport_particle_amount = -1
	var none := WarlockRotatingBeamsConfig.new()
	none.particles_per_beam = 0
	none.teleport_particle_amount = 0

	assert_string_contains(_problems_of(beams), "particles_per_beam")
	assert_string_contains(_problems_of(teleport), "teleport_particle_amount")
	assert_eq(none.validate(), [] as Array[String])


func test_values_that_must_be_positive_reject_zero_negative_and_not_finite() -> void:
	for value_name: String in [
		"active_sec",
		"cooldown_s",
		"beam_width_px",
		"boss_damage_taken_multiplier",
		"enrage_rotation_multiplier",
		"marker_radius_px",
		"muzzle_radius_px",
		"glow_width_factor",
		"telegraph_width_px",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := WarlockRotatingBeamsConfig.new()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)


func test_values_that_may_be_zero_reject_negative_and_not_finite() -> void:
	for value_name: String in [
		"teleport_out_sec",
		"teleport_marker_sec",
		"teleport_in_sec",
		"telegraph_sec",
		"fade_out_sec",
		"inner_safe_radius_px",
		"beam_length_buffer_px",
		"rotation_deg_per_sec",
		"rotation_deg_per_sec_max",
		"damage_per_hit",
		"hit_cooldown_sec",
		"glow_alpha",
		"pulse_hz",
	]:
		for invalid_value: float in [-1.0, NAN, INF]:
			var config := WarlockRotatingBeamsConfig.new()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)

		var zero := WarlockRotatingBeamsConfig.new()
		zero.set(value_name, 0.0)
		assert_eq(zero.validate(), [] as Array[String], value_name)


func test_the_telegraph_alpha_must_lie_between_zero_and_one() -> void:
	for invalid_alpha: float in [-0.1, 1.1, NAN]:
		var config := WarlockRotatingBeamsConfig.new()
		config.telegraph_alpha = invalid_alpha

		assert_string_contains(_problems_of(config), "telegraph_alpha", "%s" % invalid_alpha)


func test_the_direction_change_window_must_not_end_before_it_starts() -> void:
	var config := WarlockRotatingBeamsConfig.new()
	config.direction_change_min_sec = 5.0
	config.direction_change_max_sec = 4.0
	var negative := WarlockRotatingBeamsConfig.new()
	negative.direction_change_min_sec = -1.0
	var same := WarlockRotatingBeamsConfig.new()
	same.direction_change_min_sec = 3.0
	same.direction_change_max_sec = 3.0

	assert_string_contains(_problems_of(config), "direction_change_max_sec")
	assert_string_contains(_problems_of(negative), "direction_change_min_sec")
	assert_eq(same.validate(), [] as Array[String])
