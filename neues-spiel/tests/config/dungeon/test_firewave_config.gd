extends GutTest

# Portiert aus firewave.config.ts (FIREWAVE_CONFIG, TheIdle, features/dungeon/config/), ohne
# TS-Test (die Referenz hat keinen). Die freischaltbare Fähigkeit "Feuerwelle": Puls rund um die
# Figur. Jeder Aspekt hat seinen Abschnitt (Regel 8). Der Grundschaden ist ein Vielfaches des
# Basiswerts von `attack_damage` (`base_damage_factor`, Referenz: `STAT_RANGES.attackDamage.
# default`, Regel 9); Config-Test nach Regel 8 plus die Werte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/firewave_config.tres"


func _problems_of(config: FirewaveConfig) -> String:
	return " ".join(config.validate())


func test_all_firewave_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FirewaveConfig)

	assert_gt(all_configs.size(), 0, "Keine FirewaveConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as FirewaveConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# FIREWAVE_CONFIG: baseDamage = Basiswert (Faktor 1), baseCooldownMs 4000, radiusPx 220,
	# color 0xff6a00, ringThicknessPx 6, fadeDurationMs 500.
	var config := load(CONFIG_PATH) as FirewaveConfig
	assert_not_null(config, "%s lässt sich nicht als FirewaveConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.base_damage_factor, 1.0)
	assert_eq(config.base_cooldown_ms, 4000.0)
	assert_eq(config.radius_px, 220.0)
	assert_eq(config.color, Color8(0xff, 0x6a, 0x00))
	assert_eq(config.ring_thickness_px, 6.0)
	assert_eq(config.fade_duration_ms, 500)
	# Im Code von FirewaveController.ts: alpha 0.8, Wachstum 0.15.
	assert_almost_eq(config.ring_alpha, 0.8, 0.0001)
	assert_almost_eq(config.ring_growth, 0.15, 0.0001)


func test_the_config_has_no_fixed_damage_value() -> void:
	# Regel 9: Der Schaden kommt aus `attack_damage`; ein fester Wert wäre ein zweiter.
	var config := FirewaveConfig.new()

	for property_name: String in ["damage", "base_damage", "attack_damage"]:
		assert_false(property_name in config, "FirewaveConfig darf %s nicht kennen" % property_name)


func test_a_default_config_is_valid() -> void:
	assert_eq(FirewaveConfig.new().validate(), [] as Array[String])


func test_a_factor_cooldown_or_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for property_name: String in ["base_damage_factor", "base_cooldown_ms", "radius_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := FirewaveConfig.new()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_a_ring_thickness_of_zero_or_below_or_not_finite_is_rejected() -> void:
	for invalid_value: float in [0.0, -1.0, NAN, INF]:
		var config := FirewaveConfig.new()
		config.ring_thickness_px = invalid_value

		assert_string_contains(_problems_of(config), "ring_thickness_px", "%s" % invalid_value)


func test_a_negative_fade_duration_is_rejected_but_zero_is_valid() -> void:
	var config := FirewaveConfig.new()
	config.fade_duration_ms = 0
	assert_eq(config.validate(), [] as Array[String])

	config.fade_duration_ms = -1
	assert_string_contains(_problems_of(config), "fade_duration_ms")


func test_a_ring_alpha_outside_zero_to_one_or_a_negative_growth_is_rejected() -> void:
	for invalid_alpha: float in [-0.1, 1.1, NAN]:
		var config := FirewaveConfig.new()
		config.ring_alpha = invalid_alpha
		assert_string_contains(_problems_of(config), "ring_alpha", "%s" % invalid_alpha)
	for invalid_growth: float in [-0.1, NAN, INF]:
		var config := FirewaveConfig.new()
		config.ring_growth = invalid_growth
		assert_string_contains(_problems_of(config), "ring_growth", "%s" % invalid_growth)
	var still := FirewaveConfig.new()
	still.ring_growth = 0.0
	assert_eq(still.validate(), [] as Array[String])
