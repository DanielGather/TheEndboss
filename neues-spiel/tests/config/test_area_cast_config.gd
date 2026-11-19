extends GutTest

# Neu, ohne Vorbild in TheIdle: der Flächenzauber des Deathknight. Solange der Boss ein Schild hat,
# zaubert er; ist der Zauber fertig, trifft er die ganze Arena tödlich. Die Config nennt nur, ob er
# zaubert und wie lange es dauert; wann das Schild (neu) da ist, steht in der `BossShieldConfig`.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte.

const CONFIG_DIRECTORY: String = "res://src/config"
const DEATHKNIGHT_CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func test_all_area_cast_config_files_are_valid() -> void:
	# Die Config steckt als Sub-Resource in der des Boss; der Scan findet nur eigene Dateien.
	for config in ResourceScan.load_all_of_class(CONFIG_DIRECTORY, AreaCastConfig):
		assert_eq((config as AreaCastConfig).validate(), [] as Array[String], config.resource_path)

	var deathknight := load(DEATHKNIGHT_CONFIG_PATH) as DeathknightConfig
	assert_eq(deathknight.area_cast.validate(), [] as Array[String])


func test_the_real_cast_is_on_and_takes_25_seconds() -> void:
	# PRD Boss2 Etappe 6 (19.11.2026): 25 s statt 30 s.
	var cast_config := (load(DEATHKNIGHT_CONFIG_PATH) as DeathknightConfig).area_cast

	assert_true(cast_config.is_enabled)
	assert_eq(cast_config.cast_duration_ms, 25000.0)


func test_the_config_has_no_damage_value_because_the_cast_is_always_lethal() -> void:
	var config := AreaCastConfig.new()

	for property_name: String in ["damage", "attack_damage", "cooldown_reduction"]:
		assert_false(property_name in config, "AreaCastConfig darf %s nicht kennen" % property_name)


func test_the_duration_must_be_finite_and_above_zero() -> void:
	for invalid_value: float in [0.0, -1.0, INF, NAN]:
		var config := AreaCastConfig.new()
		config.cast_duration_ms = invalid_value
		assert_string_contains(" ".join(config.validate()), "cast_duration_ms", str(invalid_value))


func test_a_default_config_is_valid() -> void:
	assert_eq(AreaCastConfig.new().validate(), [] as Array[String])
