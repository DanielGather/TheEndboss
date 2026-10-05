extends GutTest

# Zu `phase2.waterWave` in warlock.gameplay.config.ts (TheIdle) gibt es in der Referenz keinen Test.
# Regel 8: Die Werte der Referenz und jede Prüfung von `validate()`. Die Resource steht als Teil der
# `warlock_gameplay_config.tres`.
#
# Referenz: damage 20, intervalSeconds 3, startRadius 0, reachPercent 100, speed 225,
# startLengthPx 60, endLengthPx 600, growthDurationSeconds 2.5, growthCurve "linear", thicknessPx 9,
# hitboxPaddingPx 0.

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: WarlockWaveConfig) -> String:
	return " ".join(config.validate())


func test_the_real_wave_has_the_values_of_the_reference() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return
	var wave := gameplay.wave

	assert_eq(wave.damage, 20.0)
	assert_eq(wave.interval_s, 3.0)
	assert_eq(wave.start_radius, 0.0)
	assert_eq(wave.reach_percent, 100.0)
	assert_eq(wave.speed, 225.0)
	assert_eq(wave.start_length_px, 60.0)
	assert_eq(wave.end_length_px, 600.0)
	assert_eq(wave.growth_duration_s, 2.5)
	assert_eq(wave.growth_curve, WarlockHitbox.GrowthCurve.LINEAR)
	assert_eq(wave.thickness_px, 9.0)
	assert_eq(wave.hitbox_padding_px, 0.0)


func test_the_real_wave_is_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.wave.validate(), [] as Array[String])


func test_a_default_wave_is_valid() -> void:
	assert_eq(WarlockWaveConfig.new().validate(), [] as Array[String])


func test_a_damage_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_damage: float in [-1.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.damage = invalid_damage

		assert_string_contains(_problems_of(config), "damage", "%s" % invalid_damage)

	var harmless := WarlockWaveConfig.new()
	harmless.damage = 0.0
	assert_eq(harmless.validate(), [] as Array[String])


func test_an_interval_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_seconds: float in [0.0, -3.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.interval_s = invalid_seconds

		assert_string_contains(_problems_of(config), "interval_s", "%s" % invalid_seconds)


func test_a_start_radius_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_radius: float in [-1.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.start_radius = invalid_radius

		assert_string_contains(_problems_of(config), "start_radius", "%s" % invalid_radius)


func test_a_reach_of_zero_below_zero_or_not_finite_is_rejected_but_a_short_reach_is_valid() -> void:
	for invalid_percent: float in [0.0, -50.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.reach_percent = invalid_percent

		assert_string_contains(_problems_of(config), "reach_percent", "%s" % invalid_percent)

	var short := WarlockWaveConfig.new()
	short.reach_percent = 40.0
	assert_eq(short.validate(), [] as Array[String])


func test_a_speed_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_speed: float in [0.0, -225.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.speed = invalid_speed

		assert_string_contains(_problems_of(config), "speed", "%s" % invalid_speed)


func test_a_start_length_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_length: float in [0.0, -60.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.start_length_px = invalid_length

		assert_string_contains(_problems_of(config), "start_length_px", "%s" % invalid_length)


func test_an_end_length_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_length: float in [0.0, -600.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.end_length_px = invalid_length

		assert_string_contains(_problems_of(config), "end_length_px", "%s" % invalid_length)


func test_a_growth_time_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_seconds: float in [-1.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.growth_duration_s = invalid_seconds

		assert_string_contains(_problems_of(config), "growth_duration_s", "%s" % invalid_seconds)

	var instant := WarlockWaveConfig.new()
	instant.growth_duration_s = 0.0
	assert_eq(instant.validate(), [] as Array[String])


func test_a_thickness_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_thickness: float in [0.0, -9.0, NAN, INF]:
		var config := WarlockWaveConfig.new()
		config.thickness_px = invalid_thickness

		assert_string_contains(_problems_of(config), "thickness_px", "%s" % invalid_thickness)


func test_a_padding_that_is_not_finite_is_rejected() -> void:
	for invalid_padding: float in [NAN, INF, -INF]:
		var config := WarlockWaveConfig.new()
		config.hitbox_padding_px = invalid_padding

		assert_string_contains(_problems_of(config), "hitbox_padding_px", "%s" % invalid_padding)


func test_a_padding_may_grow_or_shrink_the_hitbox() -> void:
	var larger := WarlockWaveConfig.new()
	larger.hitbox_padding_px = 12.0
	var smaller := WarlockWaveConfig.new()
	smaller.hitbox_padding_px = -4.0

	assert_eq(larger.validate(), [] as Array[String])
	assert_eq(smaller.validate(), [] as Array[String])


func test_a_negative_padding_that_makes_the_hitbox_thinner_than_nothing_is_rejected() -> void:
	# Dicke 9: Die halbe Dicke 4,5 minus 4,6 wäre negativ; minus 4,5 ist noch genau 0.
	var too_thin := WarlockWaveConfig.new()
	too_thin.hitbox_padding_px = -4.6
	var exactly_flat := WarlockWaveConfig.new()
	exactly_flat.hitbox_padding_px = -4.5

	assert_string_contains(_problems_of(too_thin), "dünner")
	assert_eq(exactly_flat.validate(), [] as Array[String])


func test_a_negative_padding_that_makes_the_hitbox_shorter_than_nothing_is_rejected() -> void:
	# Mit einer dicken Linie (Dicke 200) ginge das Padding bei der Dicke noch; die kürzeste Länge
	# (Start 60) halbiert 30 und ist die engere Grenze.
	var config := WarlockWaveConfig.new()
	config.thickness_px = 200.0
	config.hitbox_padding_px = -31.0

	assert_string_contains(_problems_of(config), "kürzer")


func test_a_padding_that_leaves_the_hitbox_exactly_zero_long_is_valid() -> void:
	# Kürzeste Länge 60: halbe Länge 30 minus 30 ist genau 0, noch nicht negativ.
	var config := WarlockWaveConfig.new()
	config.thickness_px = 200.0
	config.hitbox_padding_px = -30.0

	assert_eq(config.validate(), [] as Array[String])


func test_the_shorter_of_start_and_end_length_limits_the_padding() -> void:
	# Endlänge kürzer als Startlänge: 20 / 2 = 10 ist die engere Grenze.
	var config := WarlockWaveConfig.new()
	config.start_length_px = 60.0
	config.end_length_px = 20.0
	config.thickness_px = 200.0
	config.hitbox_padding_px = -11.0

	assert_string_contains(_problems_of(config), "kürzer")
