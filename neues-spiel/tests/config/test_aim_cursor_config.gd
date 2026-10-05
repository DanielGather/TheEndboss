extends GutTest

# Portiert aus aimCursor.visuals.ts (TheIdle, features/combat-boss-minigame/game/), ohne TS-Test
# (die Referenz hat keinen): Fadenkreuz und Ziellinie der Arena. In der Referenz standen die
# Zahlen als Konstanten im Code (`CROSSHAIR_OUTER` 14, `CROSSHAIR_GAP` 4, `READY_COLOR` 0xffffff,
# `COOLDOWN_COLOR` 0x777777, Linienbreiten 2 und 1,5, Ziellinie weiß mit Alpha 0,25); hier sind es
# Config-Werte (Regel 8).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const AIM_CURSOR_CONFIG_PATH: String = "res://src/config/aim_cursor_config.tres"


func _problems_of(config: AimCursorConfig) -> String:
	return " ".join(config.validate())


func test_all_aim_cursor_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, AimCursorConfig)

	assert_gt(all_configs.size(), 0, "Keine AimCursorConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as AimCursorConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	var config := load(AIM_CURSOR_CONFIG_PATH) as AimCursorConfig
	assert_not_null(
		config, "%s lässt sich nicht als AimCursorConfig laden" % AIM_CURSOR_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.crosshair_outer, 14.0)
	assert_eq(config.crosshair_gap, 4.0)
	assert_eq(config.crosshair_width, 2.0)
	assert_eq(config.ready_color, Color8(0xff, 0xff, 0xff))
	assert_eq(config.cooldown_color, Color8(0x77, 0x77, 0x77))
	assert_eq(config.aim_line_width, 1.5)
	assert_eq(config.aim_line_color, Color(1.0, 1.0, 1.0, 0.25))


func test_a_default_config_is_valid() -> void:
	assert_eq(AimCursorConfig.new().validate(), [] as Array[String])


func test_an_outer_arm_not_longer_than_the_gap_is_rejected() -> void:
	# Die Arme laufen von `gap` bis `outer`; sonst bliebe nichts zu zeichnen.
	var config := AimCursorConfig.new()
	config.crosshair_gap = 14.0
	config.crosshair_outer = 14.0

	assert_string_contains(_problems_of(config), "crosshair_outer")


func test_a_gap_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_gap: float in [-1.0, NAN, INF]:
		var config := AimCursorConfig.new()
		config.crosshair_gap = invalid_gap

		assert_string_contains(_problems_of(config), "crosshair_gap", "%s" % invalid_gap)

	var no_gap := AimCursorConfig.new()
	no_gap.crosshair_gap = 0.0
	assert_eq(no_gap.validate(), [] as Array[String])


func test_a_non_finite_outer_arm_is_rejected() -> void:
	for invalid_outer: float in [NAN, INF]:
		var config := AimCursorConfig.new()
		config.crosshair_outer = invalid_outer

		assert_string_contains(_problems_of(config), "crosshair_outer", "%s" % invalid_outer)


func test_a_width_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_width: float in [0.0, -1.0, NAN]:
		var crosshair := AimCursorConfig.new()
		crosshair.crosshair_width = invalid_width
		var line := AimCursorConfig.new()
		line.aim_line_width = invalid_width

		assert_string_contains(_problems_of(crosshair), "crosshair_width", "%s" % invalid_width)
		assert_string_contains(_problems_of(line), "aim_line_width", "%s" % invalid_width)
