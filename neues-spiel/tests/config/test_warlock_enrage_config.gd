extends GutTest

# Zu `enrage` in warlock.gameplay.config.ts (TheIdle) gibt es in der Referenz keinen Test. Regel 8:
# Die Werte der Referenz (abilitySpeedMultiplier 2, movementSpeedMultiplier 2.5) und jede Prüfung
# von `validate()`. Die Resource steht als Teil der `warlock_gameplay_config.tres`.

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: WarlockEnrageConfig) -> String:
	return " ".join(config.validate())


func test_the_real_enrage_has_the_values_of_the_reference() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return

	assert_eq(gameplay.enrage.ability_speed_multiplier, 2.0)
	assert_eq(gameplay.enrage.movement_speed_multiplier, 2.5)


func test_the_real_enrage_is_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.enrage.validate(), [] as Array[String])


func test_a_default_enrage_is_valid() -> void:
	assert_eq(WarlockEnrageConfig.new().validate(), [] as Array[String])


func test_a_factor_of_one_means_no_change_and_is_valid() -> void:
	var config := WarlockEnrageConfig.new()
	config.ability_speed_multiplier = 1.0
	config.movement_speed_multiplier = 1.0

	assert_eq(config.validate(), [] as Array[String])


func test_an_ability_factor_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	# Die Abstände werden durch den Faktor geteilt: 0 wäre eine Division durch 0.
	for invalid_factor: float in [0.0, -2.0, NAN, INF]:
		var config := WarlockEnrageConfig.new()
		config.ability_speed_multiplier = invalid_factor

		assert_string_contains(
			_problems_of(config), "ability_speed_multiplier", "%s" % invalid_factor
		)


func test_a_movement_factor_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_factor: float in [0.0, -2.5, NAN, INF]:
		var config := WarlockEnrageConfig.new()
		config.movement_speed_multiplier = invalid_factor

		assert_string_contains(
			_problems_of(config), "movement_speed_multiplier", "%s" % invalid_factor
		)
