extends GutTest

# Zu `WARLOCK_GAMEPLAY_CONFIG` (warlock.gameplay.config.ts, TheIdle) gibt es in der Referenz keinen
# Test. Regel 8: alle `.tres` der Klasse laden und `validate()` aufrufen, die Werte der Referenz und
# jede Prüfung. Die Teile (`movement`, `phases`, `bolt`, `wave`, `pillars`) haben eigene Tests.
#
# Referenz: maxHp 100, telegraph.durationSeconds 0.5, missHeal.healPercentOfMaxHp 2,
# die Schwellen der Phasen stehen in `WarlockPhasesConfig` (test_warlock_phases_config.gd).

const CONFIG_DIRECTORY: String = "res://src/config"
const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"
const ORB_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_arcane_orb.tres"
const WALL_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_sweep_wall.tres"
const BEAMS_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_rotating_beams.tres"


func _problems_of(config: WarlockGameplayConfig) -> String:
	return " ".join(config.validate())


## Eine gültige Config mit Teilen, die dieser Test gefahrlos verändern darf (nicht die geladene
## Datei: Godot cached sie).
func _build_valid_config() -> WarlockGameplayConfig:
	var config := WarlockGameplayConfig.new()
	config.movement = BossMovementConfig.new()
	config.phases = WarlockPhasesConfig.new()
	config.arcane_orb = (
		(load(ORB_CONFIG_PATH) as WarlockArcaneOrbConfig).duplicate() as WarlockArcaneOrbConfig
	)
	config.sweep_wall = (
		(load(WALL_CONFIG_PATH) as WarlockSweepWallConfig).duplicate() as WarlockSweepWallConfig
	)
	config.rotating_beams = (
		(load(BEAMS_CONFIG_PATH) as WarlockRotatingBeamsConfig).duplicate()
		as WarlockRotatingBeamsConfig
	)
	config.bolt = WarlockBoltConfig.new()
	config.wave = WarlockWaveConfig.new()
	config.pillars = WarlockPillarsConfig.new()
	return config


func test_all_warlock_gameplay_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockGameplayConfig)

	assert_gt(
		all_configs.size(), 0, "Keine WarlockGameplayConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as WarlockGameplayConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	var config := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(config, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.max_hp, 100.0)
	assert_eq(config.telegraph_duration_s, 0.5)
	assert_eq(config.miss_heal_percent_of_max_hp, 2.0)


func test_the_real_config_has_all_five_mechanics() -> void:
	var config := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_not_null(config.movement)
	assert_not_null(config.phases)
	assert_not_null(config.arcane_orb)
	assert_not_null(config.sweep_wall)
	assert_not_null(config.rotating_beams)
	assert_not_null(config.bolt)
	assert_not_null(config.wave)
	assert_not_null(config.pillars)


func test_the_thresholds_are_built_for_the_three_phases() -> void:
	var thresholds := _build_valid_config().get_phase_thresholds()

	assert_eq(thresholds.size(), 3)
	assert_eq(thresholds[0].phase, BossPhase.Phase.ONE)
	assert_eq(thresholds[0].hp_threshold, 1.0)
	assert_eq(thresholds[1].phase, BossPhase.Phase.TWO)
	assert_eq(thresholds[1].hp_threshold, 0.6)
	assert_eq(thresholds[2].phase, BossPhase.Phase.THREE)
	assert_eq(thresholds[2].hp_threshold, 0.25)


func test_the_thresholds_follow_the_config() -> void:
	var config := _build_valid_config()
	config.phases.phase2_hp_ratio = 0.8
	config.phases.enrage_hp_ratio = 0.4

	var thresholds := config.get_phase_thresholds()

	assert_eq(thresholds[1].hp_threshold, 0.8)
	assert_eq(thresholds[2].hp_threshold, 0.4)


func test_a_valid_config_is_valid() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_a_max_hp_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_hp: float in [0.0, -100.0, NAN, INF]:
		var config := _build_valid_config()
		config.max_hp = invalid_hp

		assert_string_contains(_problems_of(config), "max_hp", "%s" % invalid_hp)


func test_a_telegraph_time_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_seconds: float in [-0.5, NAN, INF]:
		var config := _build_valid_config()
		config.telegraph_duration_s = invalid_seconds

		assert_string_contains(_problems_of(config), "telegraph_duration_s", "%s" % invalid_seconds)

	var none := _build_valid_config()
	none.telegraph_duration_s = 0.0
	assert_eq(none.validate(), [] as Array[String])


func test_a_miss_heal_outside_zero_to_one_hundred_percent_is_rejected() -> void:
	for invalid_percent: float in [-1.0, 100.5, NAN, INF]:
		var config := _build_valid_config()
		config.miss_heal_percent_of_max_hp = invalid_percent

		assert_string_contains(
			_problems_of(config), "miss_heal_percent_of_max_hp", "%s" % invalid_percent
		)

	for valid_percent: float in [0.0, 100.0]:
		var edge := _build_valid_config()
		edge.miss_heal_percent_of_max_hp = valid_percent
		assert_eq(edge.validate(), [] as Array[String], "%s" % valid_percent)


func test_a_missing_part_is_reported_by_name() -> void:
	for part_name: String in [
		"movement",
		"phases",
		"arcane_orb",
		"sweep_wall",
		"rotating_beams",
		"bolt",
		"wave",
		"pillars"
	]:
		var config := _build_valid_config()
		config.set(part_name, null)

		assert_string_contains(_problems_of(config), "%s fehlt" % part_name, part_name)


func test_a_problem_of_a_part_is_reported_with_the_name_of_the_part() -> void:
	var config := _build_valid_config()
	config.movement.speed = -1.0
	config.phases.enrage_cooldown_multiplier = 0.0
	config.arcane_orb.damage = -1.0
	config.sweep_wall.damage = -1.0
	config.rotating_beams.damage_per_hit = -1.0
	config.bolt.damage = -1.0
	config.wave.interval_s = 0.0
	config.pillars.zone_count = 0

	var problems := _problems_of(config)

	assert_string_contains(problems, "movement: speed")
	assert_string_contains(problems, "phases: enrage_cooldown_multiplier")
	assert_string_contains(problems, "arcane_orb: damage")
	assert_string_contains(problems, "sweep_wall: damage")
	assert_string_contains(problems, "rotating_beams: damage_per_hit")
	assert_string_contains(problems, "bolt: damage")
	assert_string_contains(problems, "wave: interval_s")
	assert_string_contains(problems, "pillars: zone_count")
