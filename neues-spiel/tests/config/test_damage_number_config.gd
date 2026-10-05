extends GutTest

# Portiert aus effects.config.ts (EFFECTS_CONFIG.damageNumbers und .bossFight.damageNumbers,
# TheIdle, features/effects/config/), ohne TS-Test für die Config: der Stil der Schadenszahlen des
# Spielers im Boss-Kampf, in der einfachen Form der Phase 7b (Farbe, Größe, Dauer, Ausblenden,
# Aufstieg, Startpunkt, Rand). Pop, Wackeln, Zufallsversatz und Pool gehören zur Politur (Phase 9)
# und sind nicht übernommen (siehe docs/migration/NOTES.md).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const DAMAGE_NUMBER_CONFIG_PATH: String = "res://src/config/damage_number_config.tres"


func _problems_of(config: DamageNumberConfig) -> String:
	return " ".join(config.validate())


func test_all_damage_number_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DamageNumberConfig)

	assert_gt(all_configs.size(), 0, "Keine DamageNumberConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as DamageNumberConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_normal_boss_values_of_the_reference() -> void:
	# bossFight.damageNumbers.normal { color "#FFFFFF", sizePx 28, fadeStartFraction 0.3 }, Dauer
	# 750 ms (damageNumbers.durationMs, von der Art geerbt).
	var config := load(DAMAGE_NUMBER_CONFIG_PATH) as DamageNumberConfig
	assert_not_null(
		config, "%s lässt sich nicht als DamageNumberConfig laden" % DAMAGE_NUMBER_CONFIG_PATH
	)
	if config == null:
		return

	var style := config.get_style(DamageNumberKind.Kind.BOSS_NORMAL)
	assert_eq(style.color, Color8(0xff, 0xff, 0xff))
	assert_eq(style.font_size_px, 28)
	assert_eq(style.duration_ms, 750.0)
	assert_eq(style.fade_start_fraction, 0.3)


func test_the_real_config_has_the_crit_boss_values_of_the_reference() -> void:
	# bossFight.damageNumbers.crit { color "#FFE600", sizePx 56, durationMs 1000,
	# fadeStartFraction 0.55 }.
	var config := load(DAMAGE_NUMBER_CONFIG_PATH) as DamageNumberConfig
	if config == null:
		return

	var style := config.get_style(DamageNumberKind.Kind.BOSS_CRIT)
	assert_eq(style.color, Color8(0xff, 0xe6, 0x00))
	assert_eq(style.font_size_px, 56)
	assert_eq(style.duration_ms, 1000.0)
	assert_eq(style.fade_start_fraction, 0.55)


func test_the_real_config_has_the_shared_values_of_the_reference() -> void:
	# damageNumbers.riseDistancePx 44, bossFight spawnOffsetYPx 30, outline { color 0x000000,
	# widthPx 6 }.
	var config := load(DAMAGE_NUMBER_CONFIG_PATH) as DamageNumberConfig
	if config == null:
		return

	assert_eq(config.rise_distance_px, 44.0)
	assert_eq(config.spawn_offset_y_px, 30.0)
	assert_eq(config.outline_color, Color8(0x00, 0x00, 0x00))
	assert_eq(config.outline_size_px, 6)


func test_a_crit_is_bigger_and_stays_longer_than_a_normal_hit() -> void:
	# Die Regel der Referenz: "ein Krit länger und größer als ein normaler Treffer".
	var config := load(DAMAGE_NUMBER_CONFIG_PATH) as DamageNumberConfig
	if config == null:
		return

	var normal := config.get_style(DamageNumberKind.Kind.BOSS_NORMAL)
	var crit := config.get_style(DamageNumberKind.Kind.BOSS_CRIT)
	assert_gt(crit.font_size_px, normal.font_size_px)
	assert_gt(crit.duration_ms, normal.duration_ms)
	assert_gt(crit.fade_start_fraction, normal.fade_start_fraction)


func test_each_kind_gets_its_own_style() -> void:
	var config := DamageNumberConfig.new()
	config.normal_color = Color.BLUE
	config.crit_color = Color.RED

	assert_eq(config.get_style(DamageNumberKind.Kind.BOSS_NORMAL).color, Color.BLUE)
	assert_eq(config.get_style(DamageNumberKind.Kind.BOSS_CRIT).color, Color.RED)


func test_a_default_config_is_valid() -> void:
	assert_eq(DamageNumberConfig.new().validate(), [] as Array[String])


func test_a_font_size_below_one_is_rejected() -> void:
	var normal := DamageNumberConfig.new()
	normal.normal_font_size_px = 0
	var crit := DamageNumberConfig.new()
	crit.crit_font_size_px = 0

	assert_string_contains(_problems_of(normal), "normal_font_size_px")
	assert_string_contains(_problems_of(crit), "crit_font_size_px")


func test_a_duration_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_duration: float in [0.0, -1.0, NAN, INF]:
		var normal := DamageNumberConfig.new()
		normal.normal_duration_ms = invalid_duration
		var crit := DamageNumberConfig.new()
		crit.crit_duration_ms = invalid_duration

		assert_string_contains(_problems_of(normal), "normal_duration_ms", "%s" % invalid_duration)
		assert_string_contains(_problems_of(crit), "crit_duration_ms", "%s" % invalid_duration)


func test_a_fade_start_outside_zero_to_below_one_is_rejected() -> void:
	# 0 = blendet sofort aus (gültig); 1 = blendet nie aus, der Quotient wäre 0 durch 0.
	for invalid_fraction: float in [-0.1, 1.0, 1.5, NAN]:
		var normal := DamageNumberConfig.new()
		normal.normal_fade_start_fraction = invalid_fraction
		var crit := DamageNumberConfig.new()
		crit.crit_fade_start_fraction = invalid_fraction

		var normal_problems := _problems_of(normal)
		assert_string_contains(
			normal_problems, "normal_fade_start_fraction", "%s" % invalid_fraction
		)
		assert_string_contains(
			_problems_of(crit), "crit_fade_start_fraction", "%s" % invalid_fraction
		)

	var immediate := DamageNumberConfig.new()
	immediate.normal_fade_start_fraction = 0.0
	assert_eq(immediate.validate(), [] as Array[String])


func test_a_rise_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_rise: float in [-1.0, NAN, INF]:
		var config := DamageNumberConfig.new()
		config.rise_distance_px = invalid_rise

		assert_string_contains(_problems_of(config), "rise_distance_px", "%s" % invalid_rise)

	var still := DamageNumberConfig.new()
	still.rise_distance_px = 0.0
	assert_eq(still.validate(), [] as Array[String])


func test_a_spawn_offset_that_is_not_finite_is_rejected() -> void:
	var config := DamageNumberConfig.new()
	config.spawn_offset_y_px = NAN

	assert_string_contains(_problems_of(config), "spawn_offset_y_px")


func test_an_outline_size_below_zero_is_rejected_but_zero_is_valid() -> void:
	var config := DamageNumberConfig.new()
	config.outline_size_px = -1
	assert_string_contains(_problems_of(config), "outline_size_px")

	var no_outline := DamageNumberConfig.new()
	no_outline.outline_size_px = 0
	assert_eq(no_outline.validate(), [] as Array[String])
