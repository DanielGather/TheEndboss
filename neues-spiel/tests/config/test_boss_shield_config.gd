extends GutTest

# Neu, ohne Vorbild in TheIdle: die Schild-Mechanik eines Boss. Alles ist einstellbar: Stärke und
# Anfangswert, ob der Rest eines zerstörenden Treffers das Leben trifft, und wie das Schild
# wiederkommt (gar nicht, nach fester Zeit oder bei einem Anteil am Leben; beide Arten sind
# vorbereitet, gewählt wird per `regen_mode`).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte.

const CONFIG_DIRECTORY: String = "res://src/config"
const DEATHKNIGHT_CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _problems_of(config: BossShieldConfig) -> String:
	return " ".join(config.validate())


func test_all_boss_shield_config_files_are_valid() -> void:
	# Das Schild steckt als Sub-Resource in der Config des Boss; der Scan findet nur eigene Dateien,
	# deshalb zusätzlich die echte Config des Deathknight.
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossShieldConfig)
	for config in all_configs:
		assert_eq(
			(config as BossShieldConfig).validate(), [] as Array[String], config.resource_path
		)

	var deathknight := load(DEATHKNIGHT_CONFIG_PATH) as DeathknightConfig
	assert_eq(deathknight.shield.validate(), [] as Array[String])


func test_the_shield_of_the_deathknight_starts_with_90_and_returns_at_75_50_and_25_percent(
) -> void:
	# Die Phasen des Flächenzaubers: zu Beginn (Schild voll) und bei jeder Erneuerung des Schilds.
	# Stärke 90 seit PRD Boss-Bedingungen Etappe 4 (Entscheidung von Daniel, vorher 120).
	var shield := (load(DEATHKNIGHT_CONFIG_PATH) as DeathknightConfig).shield

	assert_eq(shield.max_shield, 90.0)
	assert_eq(shield.start_shield, 90.0)
	assert_true(shield.overflow_to_life)
	assert_eq(shield.regen_mode, BossShieldConfig.RegenMode.AT_HP_PERCENT)
	assert_eq(shield.regen_hp_percent_thresholds, [75.0, 50.0, 25.0] as Array[float])
	assert_eq(shield.regen_restore_fraction, 1.0)


func test_both_renewals_are_prepared_with_values_of_their_own() -> void:
	var config := BossShieldConfig.new()

	assert_eq(config.regen_delay_ms, 10000.0, "nach Zeit")
	assert_false(config.regen_hp_percent_thresholds.is_empty(), "beim Leben")
	assert_eq(config.regen_restore_fraction, 1.0)
	assert_eq(config.validate(), [] as Array[String])


func test_the_modes_are_none_after_time_and_at_hp_percent() -> void:
	assert_eq(BossShieldConfig.RegenMode.keys(), ["NONE", "AFTER_TIME", "AT_HP_PERCENT"] as Array)


func test_has_shield_means_a_maximum_above_zero() -> void:
	var config := BossShieldConfig.new()
	assert_true(config.has_shield())

	config.max_shield = 0.0
	config.start_shield = 0.0
	assert_false(config.has_shield())
	assert_eq(config.validate(), [] as Array[String], "kein Schild ist gültig")


func test_the_config_has_no_player_values() -> void:
	# Regel 9: Der Schaden der Spielfigur kommt aus ihren Charakterwerten.
	var config := BossShieldConfig.new()

	for property_name: String in ["attack_damage", "crit_chance", "damage"]:
		assert_false(
			property_name in config, "BossShieldConfig darf %s nicht kennen" % property_name
		)


func test_the_maximum_must_be_finite_and_not_negative() -> void:
	for invalid_value: float in [-1.0, INF, NAN]:
		var config := BossShieldConfig.new()
		config.max_shield = invalid_value
		assert_string_contains(_problems_of(config), "max_shield", str(invalid_value))


func test_the_start_value_lies_between_zero_and_the_maximum() -> void:
	for invalid_value: float in [-1.0, 50.1, NAN]:
		var config := BossShieldConfig.new()
		config.start_shield = invalid_value
		assert_string_contains(_problems_of(config), "start_shield", str(invalid_value))

	for valid_value: float in [0.0, 50.0]:
		var config := BossShieldConfig.new()
		config.start_shield = valid_value
		assert_eq(config.validate(), [] as Array[String], str(valid_value))


func test_the_restore_fraction_is_above_zero_and_at_most_one() -> void:
	for invalid_value: float in [0.0, -0.5, 1.01, NAN]:
		var config := BossShieldConfig.new()
		config.regen_restore_fraction = invalid_value
		assert_string_contains(_problems_of(config), "regen_restore_fraction", str(invalid_value))

	var half := BossShieldConfig.new()
	half.regen_restore_fraction = 0.5
	assert_eq(half.validate(), [] as Array[String])


func test_the_delay_is_finite_and_above_zero() -> void:
	for invalid_value: float in [0.0, -1.0, INF, NAN]:
		var config := BossShieldConfig.new()
		config.regen_delay_ms = invalid_value
		assert_string_contains(_problems_of(config), "regen_delay_ms", str(invalid_value))


func test_a_threshold_lies_above_zero_and_at_most_100_percent() -> void:
	for invalid_value: float in [0.0, -5.0, 100.5, NAN]:
		var config := BossShieldConfig.new()
		config.regen_hp_percent_thresholds = [invalid_value] as Array[float]
		assert_string_contains(
			_problems_of(config), "regen_hp_percent_thresholds", str(invalid_value)
		)

	var config := BossShieldConfig.new()
	config.regen_hp_percent_thresholds = [100.0, 75.0, 0.5] as Array[float]
	assert_eq(config.validate(), [] as Array[String])


func test_a_doubled_threshold_is_rejected() -> void:
	var config := BossShieldConfig.new()
	config.regen_hp_percent_thresholds = [50.0, 50.0] as Array[float]

	assert_string_contains(_problems_of(config), "steht doppelt")


func test_the_renewal_at_the_life_needs_a_threshold() -> void:
	var config := BossShieldConfig.new()
	config.regen_mode = BossShieldConfig.RegenMode.AT_HP_PERCENT
	config.regen_hp_percent_thresholds = [] as Array[float]

	assert_string_contains(_problems_of(config), "nicht leer")

	config.regen_mode = BossShieldConfig.RegenMode.NONE
	assert_eq(config.validate(), [] as Array[String], "ohne diese Art spielt die Liste keine Rolle")
