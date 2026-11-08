extends GutTest

# Zur Arkankugel (PRD Warlock-Mechaniken, Abschnitt 2) gibt es keine Referenz in TheIdle. Regel 8:
# alle `.tres` der Klasse laden und `validate()` aufrufen, die Werte des PRD und jede Prüfung.

const CONFIG_DIRECTORY: String = "res://src/config"
const ORB_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_arcane_orb.tres"


func _problems_of(config: WarlockArcaneOrbConfig) -> String:
	return " ".join(config.validate())


## Eine gültige Config (das Bild kommt aus der echten Feuerball-Config, die dieser Test nicht
## ändert).
func _build_valid_config() -> WarlockArcaneOrbConfig:
	var config := WarlockArcaneOrbConfig.new()
	config.sprite = (load(ORB_CONFIG_PATH) as WarlockArcaneOrbConfig).sprite
	return config


func test_all_arcane_orb_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockArcaneOrbConfig)

	assert_gt(
		all_configs.size(), 0, "Keine WarlockArcaneOrbConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as WarlockArcaneOrbConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(ORB_CONFIG_PATH) as WarlockArcaneOrbConfig
	assert_not_null(config, "%s lässt sich nicht laden" % ORB_CONFIG_PATH)
	if config == null:
		return

	assert_true(config.enabled)
	assert_eq(config.min_phase, 1)
	assert_eq(config.max_phase, 0)
	assert_eq(config.cooldown_s, 2.0)
	assert_eq(config.speed_px_per_sec, 380.0)
	assert_eq(config.max_range_px, 1600.0)
	assert_eq(config.lead_factor, 0.0)
	assert_eq(config.count, 1)
	assert_eq(config.spread_deg, 15.0)
	assert_eq(config.damage, 15.0)
	assert_eq(config.hitbox_radius_px, 14.0)
	assert_eq(config.scale, 2.0)
	assert_eq(config.color_core.to_html(false), "bfe3ff")
	assert_eq(config.color_mid.to_html(false), "5b7bff")
	assert_eq(config.color_outer.to_html(false), "8a2be2")
	assert_eq(config.glow_alpha, 0.4)
	assert_eq(config.trail_amount, 24)
	assert_true(config.use_fireball_sprite)


func test_the_orb_is_available_from_phase_one_without_an_upper_limit() -> void:
	var config := _build_valid_config()

	assert_true(config.is_available_in(1, false))
	assert_true(config.is_available_in(2, false))
	assert_true(config.is_available_in(3, false))


func test_the_phase_limits_decide_the_availability() -> void:
	var config := _build_valid_config()
	config.min_phase = 2
	config.max_phase = 2

	assert_false(config.is_available_in(1, false))
	assert_true(config.is_available_in(2, false))
	assert_false(config.is_available_in(3, false))


func test_in_the_enrage_the_orb_is_available_in_every_phase() -> void:
	var config := _build_valid_config()
	config.min_phase = 2
	config.max_phase = 2

	assert_true(config.is_available_in(3, true))
	assert_true(config.is_available_in(1, true))


func test_a_disabled_orb_is_never_available_not_even_in_the_enrage() -> void:
	var config := _build_valid_config()
	config.enabled = false

	assert_false(config.is_available_in(1, false))
	assert_false(config.is_available_in(3, true))


func test_a_valid_config_is_valid() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_a_missing_sprite_is_reported() -> void:
	var config := _build_valid_config()
	config.sprite = null

	assert_string_contains(_problems_of(config), "sprite fehlt")


func test_phase_limits_that_contradict_each_other_are_rejected() -> void:
	var below_one := _build_valid_config()
	below_one.min_phase = 0
	var upper_below_lower := _build_valid_config()
	upper_below_lower.min_phase = 3
	upper_below_lower.max_phase = 2
	var negative_upper := _build_valid_config()
	negative_upper.max_phase = -1

	assert_string_contains(_problems_of(below_one), "min_phase")
	assert_string_contains(_problems_of(upper_below_lower), "max_phase")
	assert_string_contains(_problems_of(negative_upper), "max_phase")


func test_values_that_must_be_positive_reject_zero_negative_and_not_finite() -> void:
	for value_name: String in [
		"cooldown_s",
		"speed_px_per_sec",
		"max_range_px",
		"hitbox_radius_px",
		"scale",
		"glow_radius_factor",
		"trail_size_factor",
		"trail_lifetime_s",
		"impact_ring_radius_factor",
		"muzzle_flash_radius_px",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := _build_valid_config()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)


func test_values_that_may_be_zero_reject_negative_and_not_finite() -> void:
	for value_name: String in [
		"damage",
		"arena_exit_margin_px",
		"lead_factor",
		"spread_deg",
		"glow_alpha",
		"glow_pulse_hz",
		"glow_pulse_amount",
		"impact_ms",
		"muzzle_flash_ms",
	]:
		for invalid_value: float in [-1.0, NAN, INF]:
			var config := _build_valid_config()
			config.set(value_name, invalid_value)

			assert_string_contains(
				_problems_of(config), value_name, "%s %s" % [value_name, invalid_value]
			)

		var zero := _build_valid_config()
		zero.set(value_name, 0.0)
		assert_eq(zero.validate(), [] as Array[String], value_name)


func test_a_count_below_one_is_rejected() -> void:
	var config := _build_valid_config()
	config.count = 0

	assert_string_contains(_problems_of(config), "count")


func test_negative_particle_amounts_are_rejected_but_zero_is_valid() -> void:
	var trail := _build_valid_config()
	trail.trail_amount = -1
	var impact := _build_valid_config()
	impact.impact_particle_amount = -1
	var none := _build_valid_config()
	none.trail_amount = 0
	none.impact_particle_amount = 0

	assert_string_contains(_problems_of(trail), "trail_amount")
	assert_string_contains(_problems_of(impact), "impact_particle_amount")
	assert_eq(none.validate(), [] as Array[String])
