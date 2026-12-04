extends GutTest

# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): Die Werte der Barriere. Regel 8:
# alle .tres der Klasse laden und prüfen, dazu die Startwerte des PRDs.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/combat/barrier_config.tres"


func test_all_barrier_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BarrierConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq((config as BarrierConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_start_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as BarrierConfig

	assert_eq(config.recharge_delay_ms, 4000.0)
	assert_eq(config.recharge_per_s_percent, 25.0)


func test_the_player_combat_config_uses_the_barrier_config() -> void:
	var combat := load("res://src/config/player_combat_config.tres") as PlayerCombatConfig

	assert_not_null(combat.barrier)
	assert_eq(combat.barrier.resource_path, CONFIG_PATH)


func test_a_negative_or_endless_delay_is_rejected() -> void:
	for invalid_delay: float in [-1.0, NAN, INF]:
		var config := BarrierConfig.new()
		config.recharge_delay_ms = invalid_delay

		assert_string_contains(
			" ".join(config.validate()), "recharge_delay_ms", "%s" % invalid_delay
		)


func test_a_recharge_of_zero_or_less_is_rejected() -> void:
	for invalid_rate: float in [0.0, -5.0, NAN]:
		var config := BarrierConfig.new()
		config.recharge_per_s_percent = invalid_rate

		assert_string_contains(
			" ".join(config.validate()), "recharge_per_s_percent", "%s" % invalid_rate
		)


# Etappe 2 (PRD 4.3, Regel 14): eigene Akzentfarbe, gleich der des Rahmen-Typs „Schutz“ (der die
# Barriere gibt), deutlich anders als Frost; das Aussehen steht in der Config und prüft sich selbst.
func test_the_accent_color_is_the_one_of_the_frame_type_schutz() -> void:
	var config := load(CONFIG_PATH) as BarrierConfig
	var frame_types := load("res://src/config/frames/frame_types.tres") as FrameTypeConfig

	assert_eq(config.accent_color, frame_types.get_type("schutz").accent_color)


func test_the_accent_color_differs_clearly_from_frost_and_the_deathknight_ice_blue() -> void:
	var accent := (load(CONFIG_PATH) as BarrierConfig).accent_color
	var elements := load("res://src/config/combat/element_config.tres") as ElementConfig
	var frost := elements.get_element(Element.Kind.FROST).accent_color
	var deathknight := (
		(load("res://src/config/items/deathknight_rune_staff.tres") as Resource).get(
			&"accent_color"
		)
		as Color
	)

	for other: Color in [frost, deathknight]:
		var difference := Vector3(accent.r - other.r, accent.g - other.g, accent.b - other.b)
		assert_gt(difference.length(), 0.2, "%s" % other)


func test_the_real_config_has_a_valid_look() -> void:
	var config := load(CONFIG_PATH) as BarrierConfig

	assert_not_null(config.look)
	assert_eq(config.look.validate(), [] as Array[String])


func test_a_missing_look_is_rejected() -> void:
	var config := BarrierConfig.new()
	config.look = null

	assert_string_contains(" ".join(config.validate()), "look")


func test_invalid_look_values_are_rejected() -> void:
	var look := BarrierLook.new()
	look.shell_radius = 0.0
	look.shimmer_band_share = 1.5
	look.shell_min_alpha = 0.9
	look.shell_point_count = 3

	var problems := " ".join(look.validate())

	for field: String in [
		"shell_radius", "shimmer_band_share", "shell_min_alpha", "shell_point_count"
	]:
		assert_string_contains(problems, field)
