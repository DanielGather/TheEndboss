extends GutTest

# Zur Feuerwand (PRD Warlock-Mechaniken, Abschnitt 3) gibt es keine Referenz in TheIdle. Regel 8:
# alle `.tres` der Klasse laden und `validate()` aufrufen, die Werte des PRD und jede Prüfung, dazu
# die Regel "Wand plus Durchmesser der Figur kleiner als die Sprungweite von Blink".

const CONFIG_DIRECTORY: String = "res://src/config"
const WALL_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_sweep_wall.tres"
const BLINK_CONFIG_PATH: String = "res://src/config/blink_config.tres"


func _problems_of(config: WarlockSweepWallConfig) -> String:
	return " ".join(config.validate())


func test_all_sweep_wall_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockSweepWallConfig)

	assert_gt(
		all_configs.size(), 0, "Keine WarlockSweepWallConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as WarlockSweepWallConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(WALL_CONFIG_PATH) as WarlockSweepWallConfig
	assert_not_null(config, "%s lässt sich nicht laden" % WALL_CONFIG_PATH)
	if config == null:
		return

	assert_true(config.enabled)
	assert_eq(config.telegraph_s, 1.2)
	assert_eq(config.speed_px_per_sec, 700.0)
	assert_eq(config.width_px, 60.0)
	assert_eq(config.cooldown_s, 14.0)
	assert_eq(config.min_phase, 2)
	assert_eq(config.damage, 40.0)
	assert_eq(config.color_core.to_html(false), "ff6a1a")
	assert_eq(config.color_edge.to_html(false), "ffd27a")
	assert_eq(config.color_back.to_html(false), "5a0b0b")
	assert_true(config.use_shader)
	assert_eq(config.particle_amount, 80)
	assert_true(config.trail_enabled)
	assert_eq(config.screen_shake_px, 3.0)


func test_the_real_wall_can_be_jumped_with_the_real_blink() -> void:
	# Mit einer Figur vom Radius 18 (großzügig; die echte ist kleiner).
	var config := load(WALL_CONFIG_PATH) as WarlockSweepWallConfig
	var blink := load(BLINK_CONFIG_PATH) as BlinkConfig
	assert_not_null(blink, "%s lässt sich nicht laden" % BLINK_CONFIG_PATH)
	if blink == null:
		return

	assert_eq(config.get_blink_problem(blink.distance, 18.0), "")


func test_the_wall_is_available_from_its_minimum_phase_and_always_in_the_enrage() -> void:
	var config := WarlockSweepWallConfig.new()

	assert_false(config.is_available_in(1, false))
	assert_true(config.is_available_in(2, false))
	assert_true(config.is_available_in(3, false))
	assert_true(config.is_available_in(1, true))


func test_a_disabled_wall_is_never_available() -> void:
	var config := WarlockSweepWallConfig.new()
	config.enabled = false

	assert_false(config.is_available_in(2, false))
	assert_false(config.is_available_in(3, true))


func test_a_wall_that_is_too_wide_for_the_blink_is_reported() -> void:
	# Breite 60 plus Durchmesser 36 = 96: bei Sprungweite 96 oder weniger nicht ausweichbar.
	var config := WarlockSweepWallConfig.new()

	assert_eq(config.get_blink_problem(250.0, 18.0), "")
	assert_eq(config.get_blink_problem(96.1, 18.0), "")
	assert_string_contains(config.get_blink_problem(96.0, 18.0), "nicht überspringen")
	assert_string_contains(config.get_blink_problem(50.0, 18.0), "Sprungweite")


func test_a_wider_wall_or_a_bigger_player_changes_the_blink_verdict() -> void:
	var wide := WarlockSweepWallConfig.new()
	wide.width_px = 220.0

	assert_ne(wide.get_blink_problem(250.0, 18.0), "")
	assert_eq(WarlockSweepWallConfig.new().get_blink_problem(250.0, 18.0), "")
	assert_ne(WarlockSweepWallConfig.new().get_blink_problem(250.0, 95.0), "")


func test_a_default_wall_is_valid() -> void:
	assert_eq(WarlockSweepWallConfig.new().validate(), [] as Array[String])


func test_a_minimum_phase_below_one_is_rejected() -> void:
	var config := WarlockSweepWallConfig.new()
	config.min_phase = 0

	assert_string_contains(_problems_of(config), "min_phase")


func test_values_that_must_be_positive_reject_zero_negative_and_not_finite() -> void:
	for value_name: String in [
		"speed_px_per_sec",
		"width_px",
		"cooldown_s",
		"trail_length_px",
		"edge_width_px",
		"telegraph_strip_width_px",
		"telegraph_chevron_size_px",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := WarlockSweepWallConfig.new()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)


func test_values_that_may_be_zero_reject_negative_and_not_finite() -> void:
	for value_name: String in [
		"telegraph_s",
		"damage",
		"noise_scroll_speed",
		"edge_flicker_hz",
		"telegraph_pulse_hz",
		"screen_shake_px",
		"screen_shake_ms",
	]:
		for invalid_value: float in [-1.0, NAN, INF]:
			var config := WarlockSweepWallConfig.new()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)

		var zero := WarlockSweepWallConfig.new()
		zero.set(value_name, 0.0)
		assert_eq(zero.validate(), [] as Array[String], value_name)


func test_negative_counts_are_rejected_but_zero_is_valid() -> void:
	var chevrons := WarlockSweepWallConfig.new()
	chevrons.telegraph_chevron_count = -1
	var particles := WarlockSweepWallConfig.new()
	particles.particle_amount = -1
	var none := WarlockSweepWallConfig.new()
	none.telegraph_chevron_count = 0
	none.particle_amount = 0

	assert_string_contains(_problems_of(chevrons), "telegraph_chevron_count")
	assert_string_contains(_problems_of(particles), "particle_amount")
	assert_eq(none.validate(), [] as Array[String])
