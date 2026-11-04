extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 9): Die Werte des Feuersturms. Der Schaden ist ein Anteil des
# Schadens der Vorgänger auf Stufe 5 (Mantel für den Wirbel, Welle für den Puls), also mit deren
# Stufen-Boni; Upgrades des Feuersturms (Schaden, Fläche, Abklingzeit) wirken zusätzlich.

const TOLERANCE: float = 0.0001

var _abilities: DungeonAbilitiesConfig
var _config: FirestormConfig
var _character: AbilityCharacterStats


func before_each() -> void:
	_abilities = (load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent).abilities
	_config = _abilities.firestorm
	_character = AbilityStatsFixture.build_baseline_stats()


func _stage_effects(option_id: String) -> Array[AbilityUpgradeEffect]:
	var option := _abilities.get_upgrade(option_id)
	return option.get_effects_up_to_stack(option.max_picks_per_run)


func _compute(effects: Array[AbilityUpgradeEffect] = []) -> FirestormStats:
	return FirestormStats.compute(
		_config,
		_abilities,
		_character,
		_stage_effects("flame_cloak"),
		_stage_effects("fire_wave"),
		effects
	)


func test_the_swirl_damage_is_a_share_of_the_cloak_damage_on_stage_five() -> void:
	var cloak := FlameCloakStats.compute(
		_abilities.flame_cloak, _character, _stage_effects("flame_cloak")
	)

	var stats := _compute()

	assert_almost_eq(stats.damage_per_tick, cloak.damage_per_tick * 3.0, TOLERANCE)
	assert_gt(
		cloak.damage_per_tick,
		_abilities.flame_cloak.base_damage_per_tick_factor * 100.0,
		"mit +30 % der Stufe 3"
	)


func test_the_pulse_damage_is_a_share_of_the_firewave_damage_on_stage_five() -> void:
	var wave := FirewaveStats.compute(_abilities.firewave, _character, _stage_effects("fire_wave"))

	var stats := _compute()

	assert_almost_eq(stats.pulse_damage, wave.damage_per_pulse * 3.0, TOLERANCE)


func test_the_values_of_the_prd_are_in_the_config() -> void:
	var stats := _compute()

	assert_eq(stats.radius_px, 140.0)
	assert_almost_eq(stats.tick_interval_ms, 400.0, TOLERANCE)
	assert_almost_eq(stats.pulse_interval_ms, 4000.0, TOLERANCE)
	assert_eq(stats.vulnerability_percent, 15.0)
	assert_eq(stats.pulse_scale, 2.5)
	assert_almost_eq(stats.pulse_out_ms, 300.0, TOLERANCE)
	assert_almost_eq(stats.pulse_back_ms, 500.0, TOLERANCE)
	assert_eq(stats.pull_px, 30.0)


func test_upgrades_for_the_firestorm_raise_damage_and_area_and_shorten_the_times() -> void:
	var damage := DamageBonusEffect.new()
	damage.percent = 30.0
	var area := AreaBonusEffect.new()
	area.percent = 20.0
	var speed := CooldownReductionEffect.new()
	speed.percent = 10.0
	var plain := _compute()

	var boosted := _compute([damage, area, speed] as Array[AbilityUpgradeEffect])

	assert_almost_eq(boosted.damage_per_tick, plain.damage_per_tick * 1.3, TOLERANCE)
	assert_almost_eq(boosted.pulse_damage, plain.pulse_damage * 1.3, TOLERANCE)
	assert_almost_eq(boosted.radius_px, 140.0 * 1.2, TOLERANCE)
	assert_almost_eq(boosted.tick_interval_ms, 360.0, TOLERANCE)
	assert_almost_eq(boosted.pulse_interval_ms, 3600.0, TOLERANCE)


func test_the_swirl_is_at_least_as_big_as_the_grown_radius_of_its_predecessors() -> void:
	var no_effects: Array[AbilityUpgradeEffect] = []
	var area := AreaBonusEffect.new()
	area.percent = 20.0

	var grown := FirestormStats.compute(
		_config,
		_abilities,
		_character,
		_stage_effects("flame_cloak"),
		_stage_effects("fire_wave"),
		no_effects,
		null,
		500.0
	)
	var small := FirestormStats.compute(
		_config,
		_abilities,
		_character,
		_stage_effects("flame_cloak"),
		_stage_effects("fire_wave"),
		[area] as Array[AbilityUpgradeEffect],
		null,
		100.0
	)

	assert_eq(grown.radius_px, 500.0, "der größere Radius der Vorgänger gilt")
	assert_almost_eq(small.radius_px, 140.0 * 1.2, TOLERANCE, "ein kleinerer ändert nichts")


func test_the_real_firestorm_config_is_valid_and_has_the_prd_tags() -> void:
	assert_eq(_config.validate(), [] as Array[String])
	assert_eq(_config.traits.tags, AbilityTag.Tag.AURA | AbilityTag.Tag.AREA | AbilityTag.Tag.FIRE)
	assert_eq(_config.traits.lifesteal_coefficient, 0.1)
	assert_eq(_config.pulse_lifesteal_coefficient, 0.3)
	assert_eq(_config.visuals.validate(), [] as Array[String])


func test_invalid_values_are_rejected() -> void:
	var config := FirestormConfig.new()
	config.radius_px = 0.0
	config.pulse_scale = 0.5
	config.cloak_option_id = ""
	config.visuals.ember_lifetime_sec = 0.0

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "radius_px")
	assert_string_contains(problems, "pulse_scale")
	assert_string_contains(problems, "cloak_option_id")
	assert_string_contains(problems, "ember_lifetime_sec")
