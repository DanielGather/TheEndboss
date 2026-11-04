extends GutTest

# Portiert aus flamecloak.config.ts (FLAME_CLOAK_CONFIG, TheIdle, features/dungeon/config/), ohne
# TS-Test (die Referenz hat keinen). Die freischaltbare Fähigkeit "Flammenmantel": eine
# Dauer-Aura. Der Schaden je Tick ist ein Vielfaches des Basiswerts von `attack_damage`
# (`base_damage_per_tick_factor`, Referenz: `STAT_RANGES.attackDamage.default * 0.35`, Regel 9).
# Config-Test nach Regel 8 plus die Werte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/flame_cloak_config.tres"


func _problems_of(config: FlameCloakConfig) -> String:
	return " ".join(config.validate())


func test_all_flame_cloak_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FlameCloakConfig)

	assert_gt(all_configs.size(), 0, "Keine FlameCloakConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as FlameCloakConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# FLAME_CLOAK_CONFIG: baseDamagePerTick = Basiswert mal 0,35, baseTickIntervalMs 500,
	# radiusPx 200, zIndex -1; Farbe und Deckkraft bewusst anders als die Referenz (0x33cc44, 0.45).
	var config := load(CONFIG_PATH) as FlameCloakConfig
	assert_not_null(config, "%s lässt sich nicht als FlameCloakConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.base_damage_per_tick_factor, 0.35)
	assert_eq(config.base_tick_interval_ms, 500.0)
	assert_eq(config.radius_px, 200.0)
	assert_eq(config.color, Color("ff7a2a"), "bewusst Feuerfarbe statt 0x33cc44")
	assert_eq(config.alpha, 0.08)
	assert_eq(config.z_index, -1)


func test_the_config_has_no_fixed_damage_value() -> void:
	var config := FlameCloakConfig.new()

	for property_name: String in ["damage", "base_damage", "base_damage_per_tick", "attack_damage"]:
		assert_false(
			property_name in config, "FlameCloakConfig darf %s nicht kennen" % property_name
		)


func test_a_default_config_is_valid() -> void:
	assert_eq(FlameCloakConfig.new().validate(), [] as Array[String])


func test_a_factor_interval_or_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for property_name: String in [
		"base_damage_per_tick_factor", "base_tick_interval_ms", "radius_px"
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := FlameCloakConfig.new()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_an_alpha_outside_zero_exclusive_to_one_is_rejected() -> void:
	for invalid_alpha: float in [0.0, -0.1, 1.1, NAN]:
		var config := FlameCloakConfig.new()
		config.alpha = invalid_alpha

		assert_string_contains(_problems_of(config), "alpha", "%s" % invalid_alpha)

	var opaque := FlameCloakConfig.new()
	opaque.alpha = 1.0
	assert_eq(opaque.validate(), [] as Array[String])


func test_the_visuals_are_written_into_the_tres_so_the_export_keeps_them() -> void:
	# Ein Objekt, das nur der Vorgabewert des Skripts ist, lässt der Export weg: Im Build war
	# `visuals` dann null und der Mantel nur ein Kreis. Deshalb muss die .tres es ausdrücklich nennen.
	var text := FileAccess.get_file_as_string("res://src/config/dungeon/flame_cloak_config.tres")

	assert_string_contains(text, "visuals = SubResource(")
