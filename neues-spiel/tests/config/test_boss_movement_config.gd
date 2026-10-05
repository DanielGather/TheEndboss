extends GutTest

# Zu `BossMoverConfig` (bossMover.ts) und `warlock.gameplay.config.ts` (TheIdle) gibt es in der
# Referenz keinen Test. Regel 8: Die Werte der Referenz und jede Prüfung von `validate()`. Die
# Resource steht als Teil der `warlock_gameplay_config.tres` (eine eigene Datei gibt es nicht), ihre
# echten Werte liest der Test dort.
#
# Referenz `movement`: speed 200, accelSeconds 0.3, minTargetDistance 300, edgeMargin 40. Aus dem
# Code in die Config gezogen (Regel 8): MAX_TARGET_PICK_ATTEMPTS 20, TARGET_REACHED_THRESHOLD 4.

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: BossMovementConfig) -> String:
	return " ".join(config.validate())


func test_the_real_movement_has_the_values_of_the_reference() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return
	var movement := gameplay.movement

	assert_eq(movement.speed, 200.0)
	assert_eq(movement.accel_seconds, 0.3)
	assert_eq(movement.min_target_distance, 300.0)
	assert_eq(movement.edge_margin, 40.0)
	assert_eq(movement.max_target_attempts, 20)
	assert_eq(movement.target_reached_distance, 4.0)


func test_the_real_movement_is_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.movement.validate(), [] as Array[String])


func test_a_default_movement_is_valid() -> void:
	assert_eq(BossMovementConfig.new().validate(), [] as Array[String])


func test_a_speed_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_speed: float in [0.0, -200.0, NAN, INF]:
		var config := BossMovementConfig.new()
		config.speed = invalid_speed

		assert_string_contains(_problems_of(config), "speed", "%s" % invalid_speed)


func test_an_acceleration_time_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	# Die Zeit steht im Nenner der Beschleunigung: 0 wäre eine Division durch 0.
	for invalid_seconds: float in [0.0, -0.3, NAN, INF]:
		var config := BossMovementConfig.new()
		config.accel_seconds = invalid_seconds

		assert_string_contains(_problems_of(config), "accel_seconds", "%s" % invalid_seconds)


func test_a_minimum_target_distance_below_zero_or_not_finite_is_rejected_but_zero_is_valid(
) -> void:
	for invalid_distance: float in [-1.0, NAN, INF]:
		var config := BossMovementConfig.new()
		config.min_target_distance = invalid_distance

		assert_string_contains(_problems_of(config), "min_target_distance", "%s" % invalid_distance)

	var none := BossMovementConfig.new()
	none.min_target_distance = 0.0
	assert_eq(none.validate(), [] as Array[String])


func test_fewer_than_one_target_attempt_is_rejected() -> void:
	for invalid_attempts: int in [0, -1]:
		var config := BossMovementConfig.new()
		config.max_target_attempts = invalid_attempts

		assert_string_contains(_problems_of(config), "max_target_attempts", "%d" % invalid_attempts)

	var one := BossMovementConfig.new()
	one.max_target_attempts = 1
	assert_eq(one.validate(), [] as Array[String])


func test_a_reached_distance_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_distance: float in [-1.0, NAN, INF]:
		var config := BossMovementConfig.new()
		config.target_reached_distance = invalid_distance

		assert_string_contains(
			_problems_of(config), "target_reached_distance", "%s" % invalid_distance
		)

	var exact := BossMovementConfig.new()
	exact.target_reached_distance = 0.0
	assert_eq(exact.validate(), [] as Array[String])


func test_an_edge_margin_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_margin: float in [-1.0, NAN, INF]:
		var config := BossMovementConfig.new()
		config.edge_margin = invalid_margin

		assert_string_contains(_problems_of(config), "edge_margin", "%s" % invalid_margin)

	var none := BossMovementConfig.new()
	none.edge_margin = 0.0
	assert_eq(none.validate(), [] as Array[String])
