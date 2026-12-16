extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 11): die Spielwerte des
# Seelenhirten. Jede `.tres` lädt und ist gültig, die Werte sind die des PRD, kaputte Werte meldet
# `validate()`. Werte, die das PRD nicht nennt (Reichweite und Optik des Knochenspeers, Bewegung
# außer dem Tempo), sind die des Warlock. Seit dem 19.11.2026 ist er schwerer (Daniel: erst mit
# Endgear schaffbar): mehr Leben für Boss, Anker, Seele, Käfig und Schildträger, kürzere Ernte,
# schnellere Seelen, Käfig und Schildträger schon in Phase 1, häufigere Grabfelder.


func _config() -> SoulShepherdGameplayConfig:
	return SoulShepherdFixture.gameplay_config()


## Die echte Config (nur lesen): Die Kopie der Fixture behält für die Mechanik-Tests die Zahlen des
## PRD.
func _shipped() -> SoulShepherdGameplayConfig:
	return load(SoulShepherdFixture.GAMEPLAY_PATH) as SoulShepherdGameplayConfig


func _assert_rejected(config: SoulShepherdGameplayConfig, expected_text: String) -> void:
	assert_string_contains(" ".join(config.validate()), expected_text)


func test_every_gameplay_config_is_valid() -> void:
	var configs := ResourceScan.load_all_of_class("res://src/config", SoulShepherdGameplayConfig)

	assert_gt(configs.size(), 0)
	for config: SoulShepherdGameplayConfig in configs:
		assert_eq(config.validate(), [] as Array[String], config.resource_path)


func test_life_phases_hitbox_and_movement_are_those_of_the_prd() -> void:
	var config := _shipped()

	assert_eq(config.max_hp, 2000.0)
	assert_eq(config.harvest_one_hp_ratio, 0.7)
	assert_eq(config.harvest_two_hp_ratio, 0.4)
	assert_eq(config.hitbox_radius, 55.0)
	assert_eq(config.movement.speed, 140.0)


func test_the_scaling_follows_the_balancing_ladder() -> void:
	# PRD Balancing-Leiter (Entscheidung 14.11.2026): keine Anpassung an die Figur mehr, der Boss
	# wächst über seine Stufen; die Heilbremse bleibt wie im PRD Seelenhirte.
	var scaling := (
		(
			load("res://src/config/soul_shepherd/soul_shepherd_gameplay_config.tres")
			as SoulShepherdGameplayConfig
		)
		. scaling
	)

	assert_true(scaling.enabled)
	assert_eq(scaling.target_hp_scaling_share, 0.0)
	assert_eq(scaling.damage_scaling_share, 0.0)
	assert_eq(scaling.healing_multiplier, 0.5)
	assert_eq(scaling.soulburn_healing_multiplier, 0.5)
	assert_eq(scaling.soulburn_s, 8.0)


func test_the_grave_field_is_that_of_the_prd() -> void:
	var grave_field := _shipped().grave_field

	assert_true(grave_field.enabled)
	assert_eq(grave_field.radius, 110.0)
	assert_eq(grave_field.warning_s, 1.2)
	assert_eq(grave_field.active_s, 4.0)
	assert_eq(grave_field.damage, 18.0)
	assert_eq(grave_field.cooldown_s_by_phase, [6.0, 5.0, 4.0] as Array[float])
	assert_eq(grave_field.max_zones, 5)


func test_the_bone_spear_has_one_config_per_phase() -> void:
	# Phase 1: 3 Speere, 18°, alle 2,4 s; Phase 2: alle 2,2 s; Phase 3: 5 Speere, 16°, alle 2,0 s.
	var spears := _config().bone_spear
	var expected_counts: Array[int] = [3, 3, 5]
	var expected_spreads: Array[float] = [18.0, 18.0, 16.0]
	var expected_cooldowns: Array[float] = [2.4, 2.2, 2.0]

	assert_eq(spears.size(), 3)
	for index in 3:
		var spear := spears[index]
		assert_eq(spear.min_phase, index + 1)
		assert_eq(spear.max_phase, index + 1)
		assert_eq(spear.count, expected_counts[index])
		assert_eq(spear.spread_deg, expected_spreads[index])
		assert_almost_eq(spear.cooldown_s, expected_cooldowns[index], 0.0001)
		assert_eq(spear.damage, 14.0)
		assert_eq(spear.speed_px_per_sec, 380.0)
		assert_eq(spear.hitbox_radius_px, 14.0)
		assert_false(spear.use_fireball_sprite)


func test_the_sacrifice_soul_is_that_of_the_prd() -> void:
	var config := _shipped()
	var soul := config.sacrifice_soul

	assert_true(config.stops_while_soul_alive)
	assert_true(soul.enabled)
	assert_eq(soul.hp, 20.0)
	assert_eq(soul.speed, 100.0)
	assert_eq(soul.hitbox_radius, 26.0)
	assert_eq(soul.portal_s, 1.5)
	assert_eq(soul.min_spawn_distance, 800.0)
	assert_eq(soul.merge_distance, 60.0)
	assert_eq(soul.heal_percent_of_max_hp, 8.0)
	assert_eq(soul.first_spawn_s, 12.0)
	assert_eq(soul.cooldown_s_by_phase, [30.0, 26.0, 24.0] as Array[float])


func test_the_soul_hunger_is_that_of_the_prd() -> void:
	var hunger := _config().soul_hunger

	assert_true(hunger.enabled)
	assert_eq(hunger.max_stacks, 5)
	assert_eq(hunger.cooldown_multiplier_per_stack, 0.92)
	assert_eq(hunger.spear_speed_bonus_per_stack, 0.08)
	assert_almost_eq(hunger.get_cooldown_multiplier(2), 0.92 * 0.92, 0.0001)
	assert_almost_eq(hunger.get_spear_speed_multiplier(5), 1.4, 0.0001, "additiv: + 8 % je Stapel")


func test_the_soul_harvest_is_that_of_the_prd() -> void:
	var config := _shipped()
	var harvest := config.soul_harvest

	assert_true(harvest.enabled)
	assert_eq(harvest.anchor_count, [3, 4] as Array[int])
	assert_eq(harvest.cast_s, [15.0, 20.0] as Array[float])
	assert_eq(harvest.anchor_ring_radius, 420.0)
	assert_eq(harvest.anchor_hp, 32.0)
	assert_eq(harvest.anchor_hitbox_radius, 34.0)
	assert_eq(harvest.anchor_regen_delay_s, 2.0)
	assert_eq(harvest.exhausted_s, 6.0)
	assert_eq(harvest.exhausted_damage_taken_multiplier, 1.5)
	assert_eq(harvest.teleport_out_s, 0.4)
	assert_eq(harvest.teleport_marker_s, 0.6)
	assert_eq(harvest.teleport_in_s, 0.3)
	assert_eq(harvest.anchor_bolt.damage, 12.0)
	assert_eq(harvest.anchor_bolt.speed_px_per_sec, 320.0)
	assert_eq(harvest.anchor_bolt.cooldown_s, 3.5)
	assert_eq(harvest.anchor_bolt.count, 1)
	assert_eq(config.grave_field.cooldown_s_in_harvest, 4.0)


func test_bad_harvest_values_are_rejected() -> void:
	var config := _config()
	config.soul_harvest.anchor_count = [3] as Array[int]
	config.soul_harvest.cast_s = [24.0, 0.0] as Array[float]
	config.soul_harvest.anchor_hp = 0.0
	config.soul_harvest.exhausted_damage_taken_multiplier = 0.5
	config.soul_harvest.anchor_bolt = null
	config.grave_field.cooldown_s_in_harvest = 0.0

	_assert_rejected(config, "soul_harvest: anchor_count")
	_assert_rejected(config, "soul_harvest: cast_s")
	_assert_rejected(config, "soul_harvest: anchor_hp")
	_assert_rejected(config, "soul_harvest: exhausted_damage_taken_multiplier")
	_assert_rejected(config, "soul_harvest: anchor_bolt fehlt")
	_assert_rejected(config, "grave_field: cooldown_s_in_harvest")


func test_bad_soul_and_hunger_values_are_rejected() -> void:
	var config := _config()
	config.sacrifice_soul.hp = 0.0
	config.sacrifice_soul.cooldown_s_by_phase = [30.0] as Array[float]
	config.sacrifice_soul.merge_distance = -1.0
	config.soul_hunger.max_stacks = -1
	config.soul_hunger.cooldown_multiplier_per_stack = 1.5

	_assert_rejected(config, "sacrifice_soul: hp")
	_assert_rejected(config, "sacrifice_soul: cooldown_s_by_phase")
	_assert_rejected(config, "sacrifice_soul: merge_distance")
	_assert_rejected(config, "soul_hunger: max_stacks")
	_assert_rejected(config, "soul_hunger: cooldown_multiplier_per_stack")


func test_the_phase_thresholds_follow_the_harvest_ratios() -> void:
	var thresholds := _config().get_phase_thresholds()

	assert_eq(thresholds.size(), 3)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.71, thresholds), BossPhase.Phase.ONE)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.7, thresholds), BossPhase.Phase.TWO)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.4, thresholds), BossPhase.Phase.THREE)


func test_a_scaling_share_outside_zero_to_one_is_rejected() -> void:
	var too_big := _config()
	too_big.scaling.target_hp_scaling_share = 1.1
	var negative := _config()
	negative.scaling.damage_scaling_share = -0.1

	_assert_rejected(too_big, "target_hp_scaling_share")
	_assert_rejected(negative, "damage_scaling_share")


func test_a_healing_multiplier_outside_zero_to_one_is_rejected() -> void:
	var too_big := _config()
	too_big.scaling.healing_multiplier = 1.5
	var negative := _config()
	negative.scaling.soulburn_healing_multiplier = -0.5

	_assert_rejected(too_big, "healing_multiplier")
	_assert_rejected(negative, "soulburn_healing_multiplier")


func test_a_negative_soulburn_duration_is_rejected() -> void:
	var config := _config()
	config.scaling.soulburn_s = -1.0

	_assert_rejected(config, "soulburn_s")


func test_the_harvest_ratios_must_fall() -> void:
	var config := _config()
	config.harvest_two_hp_ratio = 0.8

	_assert_rejected(config, "harvest_two_hp_ratio")


func test_life_and_hitbox_must_be_positive() -> void:
	var config := _config()
	config.max_hp = 0.0
	config.hitbox_radius = 0.0

	_assert_rejected(config, "max_hp")
	_assert_rejected(config, "hitbox_radius")


func test_the_bone_spear_needs_three_valid_configs() -> void:
	var too_few := _config()
	too_few.bone_spear = [too_few.bone_spear[0]] as Array[WarlockArcaneOrbConfig]
	var broken := _config()
	broken.bone_spear[1].count = 0

	_assert_rejected(too_few, "bone_spear")
	_assert_rejected(broken, "bone_spear[1]: count")


func test_a_grave_field_with_bad_values_is_rejected() -> void:
	var config := _config()
	config.grave_field.radius = 0.0
	config.grave_field.cooldown_s_by_phase = [7.0, 6.0] as Array[float]
	config.grave_field.max_zones = 0

	_assert_rejected(config, "grave_field: radius")
	_assert_rejected(config, "grave_field: cooldown_s_by_phase")
	_assert_rejected(config, "grave_field: max_zones")


func test_missing_parts_are_reported() -> void:
	var config := _config()
	config.movement = null
	config.scaling = null
	config.grave_field = null
	config.sacrifice_soul = null
	config.soul_hunger = null

	_assert_rejected(config, "movement fehlt")
	_assert_rejected(config, "scaling fehlt")
	_assert_rejected(config, "grave_field fehlt")
	_assert_rejected(config, "sacrifice_soul fehlt")
	_assert_rejected(config, "soul_hunger fehlt")
