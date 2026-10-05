extends GutTest

# Zu `phase1.frostbolt` in warlock.gameplay.config.ts (TheIdle) gibt es in der Referenz keinen Test.
# Regel 8: Die Werte der Referenz und jede Prüfung von `validate()`. Die Resource steht als Teil der
# `warlock_gameplay_config.tres`.
#
# Referenz: damage 5, speed 550, minIntervalSeconds 1, maxIntervalSeconds 2.5, hitRadius 10. Aus dem
# Code in die Config gezogen (Regel 8): der Rand der Arena, ab dem das Geschoss weg ist (30).

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: WarlockBoltConfig) -> String:
	return " ".join(config.validate())


func test_the_real_bolt_has_the_values_of_the_reference() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return
	var bolt := gameplay.bolt

	assert_eq(bolt.damage, 5.0)
	assert_eq(bolt.speed, 550.0)
	assert_eq(bolt.min_interval_s, 1.0)
	assert_eq(bolt.max_interval_s, 2.5)
	assert_eq(bolt.hit_radius, 10.0)
	assert_eq(bolt.arena_exit_margin, 30.0)


func test_the_real_bolt_is_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.bolt.validate(), [] as Array[String])


func test_a_default_bolt_is_valid() -> void:
	assert_eq(WarlockBoltConfig.new().validate(), [] as Array[String])


func test_a_damage_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_damage: float in [-1.0, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.damage = invalid_damage

		assert_string_contains(_problems_of(config), "damage", "%s" % invalid_damage)

	var harmless := WarlockBoltConfig.new()
	harmless.damage = 0.0
	assert_eq(harmless.validate(), [] as Array[String])


func test_a_speed_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_speed: float in [0.0, -550.0, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.speed = invalid_speed

		assert_string_contains(_problems_of(config), "speed", "%s" % invalid_speed)


func test_an_exit_margin_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_margin: float in [-1.0, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.arena_exit_margin = invalid_margin

		assert_string_contains(_problems_of(config), "arena_exit_margin", "%s" % invalid_margin)

	var none := WarlockBoltConfig.new()
	none.arena_exit_margin = 0.0
	assert_eq(none.validate(), [] as Array[String])


func test_a_minimum_interval_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_seconds: float in [-1.0, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.min_interval_s = invalid_seconds

		assert_string_contains(_problems_of(config), "min_interval_s", "%s" % invalid_seconds)

	var immediate := WarlockBoltConfig.new()
	immediate.min_interval_s = 0.0
	assert_eq(immediate.validate(), [] as Array[String])


func test_a_maximum_interval_below_the_minimum_or_not_finite_is_rejected() -> void:
	for invalid_seconds: float in [0.9, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.max_interval_s = invalid_seconds

		assert_string_contains(_problems_of(config), "max_interval_s", "%s" % invalid_seconds)


func test_equal_intervals_are_valid() -> void:
	var fixed := WarlockBoltConfig.new()
	fixed.min_interval_s = 2.0
	fixed.max_interval_s = 2.0

	assert_eq(fixed.validate(), [] as Array[String])


func test_a_hit_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [0.0, -10.0, NAN, INF]:
		var config := WarlockBoltConfig.new()
		config.hit_radius = invalid_radius

		assert_string_contains(_problems_of(config), "hit_radius", "%s" % invalid_radius)
