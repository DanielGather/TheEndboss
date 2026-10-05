extends GutTest

# Portiert aus blink.config.ts (BLINK_CONFIG, TheIdle, game/attacks/blink/), ohne TS-Test (die
# Referenz hat keinen): Alle Blink-Werte einzeln konfigurierbar (PRD_Blink Abschnitt 5). Die
# tatsächliche Abklingzeit kommt aus `cooldown_reduction` (Charakterwert, Regel 9);
# `base_cooldown_s` ist nur die ungekürzte Basis. Nicht übernommen (siehe
# docs/migration/NOTES.md): `keys` (["Space"]), die Taste ist die Action `blink` der InputMap
# (Regel 3).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const BLINK_CONFIG_PATH: String = "res://src/config/blink_config.tres"


func _problems_of(config: BlinkConfig) -> String:
	return " ".join(config.validate())


func test_all_blink_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BlinkConfig)

	assert_gt(all_configs.size(), 0, "Keine BlinkConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as BlinkConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# BLINK_CONFIG: cooldown 5, distance 250, invulnerabilityDurationSeconds 0.2.
	var config := load(BLINK_CONFIG_PATH) as BlinkConfig
	assert_not_null(config, "%s lässt sich nicht als BlinkConfig laden" % BLINK_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.base_cooldown_s, 5.0)
	assert_eq(config.distance, 250.0)
	assert_eq(config.invulnerability_duration_s, 0.2)


func test_the_config_has_no_value_for_the_cooldown_reduction_or_a_key() -> void:
	# Regel 9: Die Verringerung ist ein Charakterwert; Regel 3: Die Taste steht in der InputMap.
	var config := BlinkConfig.new()

	for property_name: String in ["cooldown_reduction", "keys", "key", "input_action"]:
		assert_false(property_name in config, "BlinkConfig darf %s nicht kennen" % property_name)


func test_a_default_config_is_valid() -> void:
	assert_eq(BlinkConfig.new().validate(), [] as Array[String])


func test_a_base_cooldown_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_cooldown: float in [-1.0, NAN, INF]:
		var config := BlinkConfig.new()
		config.base_cooldown_s = invalid_cooldown

		assert_string_contains(_problems_of(config), "base_cooldown_s", "%s" % invalid_cooldown)

	var no_cooldown := BlinkConfig.new()
	no_cooldown.base_cooldown_s = 0.0
	assert_eq(no_cooldown.validate(), [] as Array[String])


func test_a_distance_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_distance: float in [0.0, -250.0, NAN, INF]:
		var config := BlinkConfig.new()
		config.distance = invalid_distance

		assert_string_contains(_problems_of(config), "distance", "%s" % invalid_distance)


func test_an_invulnerability_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_seconds: float in [-0.1, NAN, INF]:
		var config := BlinkConfig.new()
		config.invulnerability_duration_s = invalid_seconds

		assert_string_contains(
			_problems_of(config), "invulnerability_duration_s", "%s" % invalid_seconds
		)

	var none := BlinkConfig.new()
	none.invulnerability_duration_s = 0.0
	assert_eq(none.validate(), [] as Array[String])
