extends GutTest

# Die Config des Damage-Meters (PRD Damage-Meter A8, Etappe 2; Regel 8): Alle `.tres` laden und
# sind gültig, die Werte der echten Datei stehen fest, jede Zeile und jeder Teil aus Anhang A hat
# einen Namen, jede Zeile ohne eigene Akzentfarbe eine Farbe, jede Heilquelle einen Namen; kaputte
# Werte und fehlende Platzhalter meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/damage_meter/damage_meter_config.tres"


func _config() -> DamageMeterConfig:
	return load(CONFIG_PATH) as DamageMeterConfig


func _problems_of(config: DamageMeterConfig) -> String:
	return " ".join(config.validate())


func test_all_damage_meter_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DamageMeterConfig)

	assert_gt(all_configs.size(), 0, "Keine DamageMeterConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as DamageMeterConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := _config()

	assert_eq(config.refresh_interval_ms, 500.0)
	assert_eq(config.dps_min_active_ms, 10000.0)
	assert_eq(config.max_rows, 8)
	assert_eq(config.reorder_hysteresis_percent, 10.0)
	assert_true(config.default_visible, "E11: beim ersten Start sichtbar")
	assert_eq(config.default_anchor, Vector2(1.0, 0.0), "E11: oben rechts")
	assert_eq(config.timeline_bucket_ms, 5000.0)
	assert_eq(config.timeline_max_buckets, 240)
	assert_eq(config.chart_max_lines, 5)
	assert_eq(config.chart_smoothing_window_ms, 20000.0, "Nachbesserung 2")
	assert_eq(config.open_report_text, "Schaden anzeigen", "E9")


func test_the_chart_palette_has_eight_distinct_colors_that_stand_out_on_the_window() -> void:
	# Nachbesserung 2: Linien heben sich mit mindestens 3 : 1 (Grafik) vom Grund des Fensters ab
	# (ModalPanel) und unterscheiden sich voneinander.
	var config := _config()
	var theme := load("res://src/ui/theme.tres") as Theme
	var window_color := (theme.get_stylebox(&"panel", &"ModalPanel") as StyleBoxFlat).bg_color

	assert_eq(config.chart_line_colors.size(), 8)
	for index in config.chart_line_colors.size():
		var color := config.chart_line_colors[index]
		assert_gte(_contrast(color, window_color), 3.0, str(color))
		for other_index in range(index + 1, config.chart_line_colors.size()):
			var other := config.chart_line_colors[other_index]
			assert_gt(
				absf(color.h - other.h) + absf(color.v - other.v) + absf(color.s - other.s),
				0.15,
				"%s / %s" % [color, other]
			)


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)


func test_every_owner_and_part_has_a_name() -> void:
	var config := _config()

	for owner_id in DamageMeterSource.ALL_OWNERS:
		assert_false(config.owner_names.get(owner_id, "").is_empty(), str(owner_id))
	for part_id in DamageMeterSource.ALL_PARTS:
		assert_false(config.part_names.get(part_id, "").is_empty(), str(part_id))


func test_every_owner_without_own_accent_has_a_color() -> void:
	var config := _config()

	for owner_id in DamageMeterSource.ALL_OWNERS:
		if DamageMeterConfig.OWNERS_WITH_OWN_ACCENT.has(owner_id):
			continue
		assert_true(config.owner_colors.has(owner_id), str(owner_id))


func test_owners_with_own_accent_are_known_owners() -> void:
	for owner_id in DamageMeterConfig.OWNERS_WITH_OWN_ACCENT:
		assert_true(DamageMeterSource.ALL_OWNERS.has(owner_id), str(owner_id))


func test_every_heal_and_absorb_source_has_a_name() -> void:
	var config := _config()
	var heal_sources: Array[StringName] = [
		PlayerVitals.SOURCE_REGEN,
		PlayerVitals.SOURCE_LIFESTEAL,
		PlayerVitals.SOURCE_UPGRADE,
		PlayerVitals.SOURCE_REWARD,
		PlayerVitals.SOURCE_BLOOD_SPRING,
	]

	for source_id in heal_sources:
		assert_false(config.heal_source_names.get(source_id, "").is_empty(), str(source_id))
	assert_false(config.absorb_source_names.get(DamageMeterTally.ABSORB_BARRIER, "").is_empty())


func test_a_missing_name_or_color_is_reported() -> void:
	var config := DamageMeterConfig.new()
	config.owner_names.erase(DamageMeterSource.OWNER_FIREWAVE)
	config.part_names[DamageMeterSource.PART_BURN] = " "
	config.owner_colors.erase(DamageMeterSource.OWNER_ASH_CROWN)

	var problems := _problems_of(config)

	assert_string_contains(problems, "owner_names braucht einen Namen für firewave")
	assert_string_contains(problems, "part_names braucht einen Namen für burn")
	assert_string_contains(problems, "owner_colors braucht eine Farbe für ash_crown")


func test_broken_numbers_are_reported() -> void:
	var config := DamageMeterConfig.new()
	config.refresh_interval_ms = 0.0
	config.max_rows = 0
	config.default_anchor = Vector2(1.5, 0.0)
	config.timeline_max_buckets = 1
	config.chart_line_dash_px = PackedFloat32Array()
	config.chart_line_colors = PackedColorArray()
	config.chart_smoothing_window_ms = -1.0

	var problems := _problems_of(config)

	assert_string_contains(problems, "refresh_interval_ms")
	assert_string_contains(problems, "max_rows")
	assert_string_contains(problems, "default_anchor.x")
	assert_string_contains(problems, "timeline_max_buckets")
	assert_string_contains(problems, "chart_line_dash_px")
	assert_string_contains(problems, "chart_line_colors")
	assert_string_contains(problems, "chart_smoothing_window_ms")


func test_a_template_without_its_placeholder_is_reported() -> void:
	var config := DamageMeterConfig.new()
	config.kills_format = "Kills"

	assert_string_contains(_problems_of(config), 'kills_format braucht den Platzhalter "{count}"')


func test_a_new_config_is_valid() -> void:
	assert_eq(DamageMeterConfig.new().validate(), [] as Array[String])
