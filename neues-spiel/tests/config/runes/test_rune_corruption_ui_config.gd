extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.7, Etappe 9, Regel 8): Die echte
# `rune_corruption_ui_config.tres` lädt und ist gültig; das Schauspiel dauert rund 2 s; ungültige
# Werte und fehlende Platzhalter melden sich.

const CONFIG_PATH: String = "res://src/config/runes/corruption/rune_corruption_ui_config.tres"


func test_the_real_config_loads_and_is_valid() -> void:
	var config := load(CONFIG_PATH) as RuneCorruptionUiConfig

	assert_not_null(config)
	assert_eq(config.validate(), [] as Array[String])


func test_the_show_lasts_about_two_seconds() -> void:
	var config := load(CONFIG_PATH) as RuneCorruptionUiConfig

	assert_almost_eq(config.get_show_duration_s(), 0.6 + 0.55 + 0.35 + 0.6, 0.0001)
	assert_between(config.get_show_duration_s(), 1.8, 2.4, "PRD 6.7: rund 2 s")


func test_bad_numbers_are_reported() -> void:
	var config := RuneCorruptionUiConfig.new()
	config.crack_s = 0.0
	config.pulse_scale = 0.9
	config.shard_count = 2
	config.frame_width_share = 0.5
	config.glimmer_low = 1.5
	config.fizzle_spark_count = 0

	var problems := config.validate()

	assert_eq(problems.size(), 6, str(problems))


func test_a_missing_placeholder_is_reported() -> void:
	var config := RuneCorruptionUiConfig.new()
	config.corrupt_confirm_format = "{rune} verderben?"

	assert_eq(
		config.validate(),
		['corrupt_confirm_format braucht den Platzhalter "{shatter}".'] as Array[String]
	)


func test_the_window_accent_is_readable_on_dark_ground() -> void:
	# Regel 14 und ui-ux-pro-max: Text in der Akzentfarbe nur mit mindestens 4,5 : 1. Der Grund des
	# Fensters ist fast schwarz; die Akzentfarbe ist deutlich heller als die Schwarzglut.
	var config := load(CONFIG_PATH) as RuneCorruptionUiConfig
	var ground := Color(0.06, 0.08, 0.07)

	assert_gt(_contrast(config.accent_color, ground), 4.5)


func _luminance(color: Color) -> float:
	var channels: Array[float] = []
	for channel: float in [color.r, color.g, color.b]:
		channels.append(
			channel / 12.92 if channel <= 0.03928 else pow((channel + 0.055) / 1.055, 2.4)
		)
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


func _contrast(first: Color, second: Color) -> float:
	var lighter := maxf(_luminance(first), _luminance(second))
	var darker := minf(_luminance(first), _luminance(second))
	return (lighter + 0.05) / (darker + 0.05)
