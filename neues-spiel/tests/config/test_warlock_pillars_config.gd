extends GutTest

# Zu `phase3.blizzard` in warlock.gameplay.config.ts (TheIdle) gibt es in der Referenz keinen Test.
# Regel 8: Die Werte der Referenz und jede Prüfung von `validate()`. Die Resource steht als Teil der
# `warlock_gameplay_config.tres`.
#
# Referenz: damage 8, zoneCount 10, spawnIntervalSeconds 0.25, zoneRadius 50,
# warningDurationSeconds 1, activeDurationSeconds 2.5. Aus dem Code in die Config gezogen (Regel 8):
# der Zusatzrand beim Platzieren (`zoneRadius + 10`).

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: WarlockPillarsConfig) -> String:
	return " ".join(config.validate())


func test_the_real_pillars_have_the_values_of_the_reference() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return
	var pillars := gameplay.pillars

	assert_eq(pillars.damage, 8.0)
	assert_eq(pillars.zone_count, 10)
	assert_eq(pillars.spawn_interval_s, 0.25)
	assert_eq(pillars.warning_duration_s, 1.0)
	assert_eq(pillars.active_duration_s, 2.5)
	assert_eq(pillars.zone_radius, 50.0)
	assert_eq(pillars.spawn_margin_px, 10.0)


func test_the_real_pillars_are_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.pillars.validate(), [] as Array[String])


func test_a_default_pillars_config_is_valid() -> void:
	assert_eq(WarlockPillarsConfig.new().validate(), [] as Array[String])


func test_the_placement_margin_is_the_radius_plus_the_extra_margin() -> void:
	# Referenz: `zoneRadius + 10` = 60.
	var config := WarlockPillarsConfig.new()
	config.zone_radius = 50.0
	config.spawn_margin_px = 10.0
	assert_eq(config.get_placement_margin(), 60.0)

	config.zone_radius = 30.0
	config.spawn_margin_px = 25.0
	assert_eq(config.get_placement_margin(), 55.0)


func test_a_damage_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_damage: float in [-1.0, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.damage = invalid_damage

		assert_string_contains(_problems_of(config), "damage", "%s" % invalid_damage)

	var harmless := WarlockPillarsConfig.new()
	harmless.damage = 0.0
	assert_eq(harmless.validate(), [] as Array[String])


func test_fewer_than_one_pillar_is_rejected() -> void:
	for invalid_count: int in [0, -3]:
		var config := WarlockPillarsConfig.new()
		config.zone_count = invalid_count

		assert_string_contains(_problems_of(config), "zone_count", "%d" % invalid_count)

	var single := WarlockPillarsConfig.new()
	single.zone_count = 1
	assert_eq(single.validate(), [] as Array[String])


func test_a_spawn_interval_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_seconds: float in [0.0, -0.25, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.spawn_interval_s = invalid_seconds

		assert_string_contains(_problems_of(config), "spawn_interval_s", "%s" % invalid_seconds)


func test_a_warning_time_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_seconds: float in [0.0, -1.0, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.warning_duration_s = invalid_seconds

		assert_string_contains(_problems_of(config), "warning_duration_s", "%s" % invalid_seconds)


func test_an_active_time_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_seconds: float in [0.0, -2.5, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.active_duration_s = invalid_seconds

		assert_string_contains(_problems_of(config), "active_duration_s", "%s" % invalid_seconds)


func test_a_zone_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [0.0, -50.0, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.zone_radius = invalid_radius

		assert_string_contains(_problems_of(config), "zone_radius", "%s" % invalid_radius)


func test_a_spawn_margin_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_margin: float in [-1.0, NAN, INF]:
		var config := WarlockPillarsConfig.new()
		config.spawn_margin_px = invalid_margin

		assert_string_contains(_problems_of(config), "spawn_margin_px", "%s" % invalid_margin)

	var none := WarlockPillarsConfig.new()
	none.spawn_margin_px = 0.0
	assert_eq(none.validate(), [] as Array[String])
