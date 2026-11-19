extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight, Abschnitte 2 und 3): Phasen, Bewegung und
# Fähigkeiten des Deathknight in seiner Config. Leben, Schild, Zauber und Leisten:
# test_deathknight_config.gd.

const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _valid_config() -> DeathknightConfig:
	var config := DeathknightConfig.new()
	config.health_bar = HealthBarConfig.new()
	config.shield_bar = HealthBarConfig.new()
	config.cast_bar = HealthBarConfig.new()
	config.shield = BossShieldConfig.new()
	config.area_cast = AreaCastConfig.new()
	config.movement = BossMovementConfig.new()
	config.charge = DeathknightChargeConfig.new()
	config.death_grip = DeathGripConfig.new()
	config.frost_nova = FrostNovaConfig.new()
	config.look = load("res://src/config/deathknight_look.tres") as DeathknightLook
	return config


func _problems_of(config: DeathknightConfig) -> String:
	return " ".join(config.validate())


func test_the_real_config_chases_in_three_phases() -> void:
	# Tempo 150, Phase 2 ab 75 %, Phase 3 ab 50 % Leben.
	var config := load(CONFIG_PATH) as DeathknightConfig

	assert_eq(config.movement.speed, 150.0)
	assert_eq(config.phase_two_hp_ratio, 0.75)
	assert_eq(config.phase_three_hp_ratio, 0.5)


func test_the_phase_ratios_must_fall_below_one() -> void:
	var config := _valid_config()
	config.phase_three_hp_ratio = 0.8
	assert_string_contains(_problems_of(config), "phase_three_hp_ratio")

	config = _valid_config()
	config.phase_two_hp_ratio = 1.0
	assert_string_contains(_problems_of(config), "phase_two_hp_ratio muss kleiner als 1")


func test_a_missing_or_bad_movement_is_reported() -> void:
	var config := _valid_config()
	config.movement = null
	assert_string_contains(_problems_of(config), "movement fehlt.")

	config = _valid_config()
	config.movement.speed = -1.0
	assert_string_contains(_problems_of(config), "movement: ")


func test_the_real_charge_is_that_of_the_prd() -> void:
	# PRD Boss2 3.2 (Startwerte).
	var charge := (load(CONFIG_PATH) as DeathknightConfig).charge

	assert_true(charge.enabled)
	assert_eq(charge.min_phase, 1)
	assert_eq(charge.first_charge_s, 4.0)
	assert_eq(charge.cooldown_s, 9.0)
	assert_eq(charge.windup_s, 1.0)
	assert_eq(charge.speed, 1100.0)
	assert_eq(charge.max_distance, 900.0)
	assert_eq(charge.recovery_s, 0.8)
	assert_eq(charge.damage, 35.0)
	assert_true(charge.is_available_in(BossPhase.Phase.ONE))


func test_bad_charge_values_are_rejected() -> void:
	var charge := DeathknightChargeConfig.new()
	assert_eq(charge.validate(), [] as Array[String])

	charge.min_phase = 4
	charge.windup_s = 0.0
	charge.damage = -1.0
	var problems := " ".join(charge.validate())

	assert_string_contains(problems, "min_phase")
	assert_string_contains(problems, "windup_s muss endlich und größer als 0")
	assert_string_contains(problems, "damage muss endlich und mindestens 0")


func test_a_missing_or_bad_charge_is_reported() -> void:
	var config := _valid_config()
	config.charge = null
	assert_string_contains(_problems_of(config), "charge fehlt.")

	config = _valid_config()
	config.charge.speed = 0.0
	assert_string_contains(_problems_of(config), "charge: speed")


func test_the_real_death_grip_is_that_of_the_prd() -> void:
	# PRD Boss2 3.3, neu nach Daniels Probelauf (Startwerte): garantierte Kette, die zieht.
	var grip := (load(CONFIG_PATH) as DeathknightConfig).death_grip

	assert_true(grip.enabled)
	assert_eq(grip.min_phase, 2)
	assert_eq(grip.first_cast_s, 3.0)
	assert_eq(grip.cooldown_s, 14.0)
	assert_eq(grip.aim_s, 0.8)
	assert_eq(grip.pull_speed, 110.0)
	assert_eq(grip.min_pull_s, 3.0)
	assert_eq(grip.hold_slack, 6.0)
	assert_eq(grip.chain_hp, 20.0, "eingestellt in Etappe 12")
	assert_eq(grip.chain_hitbox_radius, 26.0)
	assert_false(grip.is_available_in(BossPhase.Phase.ONE))
	assert_true(grip.is_available_in(BossPhase.Phase.TWO))


func test_bad_death_grip_values_are_rejected() -> void:
	var grip := DeathGripConfig.new()
	assert_eq(grip.validate(), [] as Array[String])

	grip.min_phase = 0
	grip.chain_hp = 0.0
	grip.hold_slack = -1.0
	var problems := " ".join(grip.validate())

	assert_string_contains(problems, "min_phase")
	assert_string_contains(problems, "chain_hp muss endlich und größer als 0")
	assert_string_contains(problems, "hold_slack muss endlich und mindestens 0")


func test_a_missing_death_grip_is_reported() -> void:
	var config := _valid_config()
	config.death_grip = null

	assert_string_contains(_problems_of(config), "death_grip fehlt.")


func test_the_real_frost_nova_is_that_of_the_prd() -> void:
	# PRD Boss2 3.4 (Startwerte).
	var nova := (load(CONFIG_PATH) as DeathknightConfig).frost_nova

	assert_true(nova.enabled)
	assert_eq(nova.min_phase, 3)
	assert_eq(nova.first_cast_s, 2.0)
	assert_eq(nova.cooldown_s, 11.0)
	assert_eq(nova.warning_s, 5.0)
	assert_eq(nova.frozen_share, 0.92, "eingestellt in Etappe 13")
	assert_eq(nova.damage_percent_of_max_hp, 35.0)
	assert_eq(nova.hold_s, 4.0)
	assert_eq(nova.bolt_count, 6)
	assert_eq(nova.bolt_first_s, 0.3)
	assert_eq(nova.bolt_interval_s, 0.6)
	assert_eq(nova.bolt_speed, 800.0)
	assert_eq(nova.bolt_radius, 14.0)
	assert_eq(nova.bolt_min_spawn_distance, 400.0)
	assert_eq(nova.bolt_damage_percent_of_max_hp, 10.0)
	assert_false(nova.is_available_in(BossPhase.Phase.TWO))
	assert_true(nova.is_available_in(BossPhase.Phase.THREE))


func test_bad_frost_nova_values_are_rejected() -> void:
	var nova := FrostNovaConfig.new()
	assert_eq(nova.validate(), [] as Array[String])

	nova.min_phase = 5
	nova.frozen_share = 1.0
	nova.damage_percent_of_max_hp = 120.0
	nova.hold_s = 0.0
	nova.bolt_count = -1
	nova.bolt_speed = 0.0
	nova.bolt_damage_percent_of_max_hp = 120.0
	var problems := " ".join(nova.validate())

	assert_string_contains(problems, "min_phase")
	assert_string_contains(problems, "frozen_share muss größer als 0 und kleiner als 1")
	assert_string_contains(problems, "damage_percent_of_max_hp muss zwischen 0")
	assert_string_contains(problems, "hold_s")
	assert_string_contains(problems, "bolt_count muss mindestens 0")
	assert_string_contains(problems, "bolt_speed")
	assert_string_contains(problems, "bolt_damage_percent_of_max_hp muss zwischen 0")


func test_a_missing_frost_nova_is_reported() -> void:
	var config := _valid_config()
	config.frost_nova = null

	assert_string_contains(_problems_of(config), "frost_nova fehlt.")


func test_the_real_charge_rages_below_30_percent() -> void:
	# Daniel 19.11.2026: Serien von 2 bis 4 Stürmen, jeder schneller.
	var charge := (load(CONFIG_PATH) as DeathknightConfig).charge

	assert_eq(charge.enrage_hp_ratio, 0.3)
	assert_eq(charge.enrage_min_count, 2)
	assert_eq(charge.enrage_max_count, 4)
	assert_eq(charge.enrage_speed_step, 0.2)
	assert_eq(charge.enrage_windup_s, 0.5)
	assert_eq(charge.enrage_recovery_s, 0.25)


func test_a_series_shorter_than_one_or_upside_down_is_rejected() -> void:
	var charge := DeathknightChargeConfig.new()
	charge.enrage_min_count = 3
	charge.enrage_max_count = 2

	assert_string_contains(" ".join(charge.validate()), "enrage_min_count")
