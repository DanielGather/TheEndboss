extends GutTest

# Neu (PRD Elemente und Zustände 6.1 und 6.2, Etappe 3): Die Zustände stehen in der
# `StatusEffectConfig`, die der Dungeon-Inhalt trägt. Der Brand: 3 s, Takt 500 ms, 5 % des Treffers
# pro Sekunde, Lebensraub 0,1. Das Feuerball-Talent "Brand" macht ihn dreimal so stark (15 %).

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const MASTERY_PATH: String = "res://src/config/mastery/fireball_mastery.tres"


func _find_burn_talent() -> BurnEffect:
	var tree := load(MASTERY_PATH) as AbilityMasteryTreeDef
	for rank in tree.ranks:
		for node in rank.options:
			for effect in node.effects:
				if effect is BurnEffect:
					return effect as BurnEffect
	return null


func test_the_real_config_is_valid_and_has_the_start_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as StatusEffectConfig

	assert_not_null(config)
	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.burn_duration_ms, 3000.0)
	assert_eq(config.burn_tick_ms, 500.0)
	assert_eq(config.burn_base_damage_per_s_percent, 5.0)
	assert_eq(config.burn_lifesteal_coefficient, 0.1)
	assert_eq(config.chill_buildup_factor, 250.0)
	assert_eq(config.chill_max_slow_percent, 40.0)
	assert_eq(config.chill_decay_delay_ms, 1000.0)
	assert_eq(config.chill_decay_per_s, 25.0)
	assert_eq(config.freeze_duration_ms, 1500.0)
	assert_eq(config.freeze_elite_duration_factor, 0.5)
	assert_eq(config.freeze_immunity_ms, 4000.0)
	assert_eq(config.shock_duration_ms, 4000.0)
	assert_eq(config.shock_crit_damage_bonus_percent, 25.0)
	assert_eq(config.boss_buildup_factor, 1200.0)
	assert_eq(config.brittle_duration_ms, 5000.0)
	assert_eq(config.brittle_damage_taken_percent, 20.0)
	assert_eq(config.brittle_immunity_ms, 5000.0)
	assert_not_null(config.frost_bar, "die Frostleiste hat Maße und Farben")


func test_broken_values_of_the_frost_bar_are_rejected() -> void:
	var broken_values: Dictionary[String, float] = {
		"boss_buildup_factor": 0.0,
		"brittle_duration_ms": 0.0,
		"brittle_damage_taken_percent": 0.0,
		"brittle_immunity_ms": -1.0,
		"frost_bar_gap": -1.0,
	}
	for property_name in broken_values:
		var config := StatusEffectConfig.new()
		config.set(property_name, broken_values[property_name])
		assert_false(config.validate().is_empty(), property_name)
	var broken_bar := StatusEffectConfig.new()
	broken_bar.frost_bar = HealthBarConfig.new()
	broken_bar.frost_bar.width = 0.0
	assert_false(broken_bar.validate().is_empty(), "die Maße der Leiste werden mitgeprüft")


func test_broken_values_are_rejected() -> void:
	for property_name: String in [
		"burn_duration_ms", "burn_tick_ms", "burn_base_damage_per_s_percent"
	]:
		var config := StatusEffectConfig.new()
		config.set(property_name, 0.0)
		assert_false(config.validate().is_empty(), property_name)
	var too_strong := StatusEffectConfig.new()
	too_strong.burn_base_damage_per_s_percent = 101.0
	assert_false(too_strong.validate().is_empty())
	var too_much_lifesteal := StatusEffectConfig.new()
	too_much_lifesteal.burn_lifesteal_coefficient = 1.5
	assert_false(too_much_lifesteal.validate().is_empty())


func test_broken_values_of_cold_and_shock_are_rejected() -> void:
	var broken_values: Dictionary[String, float] = {
		"chill_buildup_factor": 0.0,
		"chill_decay_per_s": 0.0,
		"chill_decay_delay_ms": -1.0,
		"chill_max_slow_percent": 101.0,
		"freeze_duration_ms": 0.0,
		"freeze_elite_duration_factor": 1.5,
		"freeze_immunity_ms": -1.0,
		"shock_duration_ms": 0.0,
		"shock_crit_damage_bonus_percent": 0.0,
	}
	for property_name: String in broken_values:
		var config := StatusEffectConfig.new()
		assert_eq(config.validate(), [] as Array[String], "Vorgaben gültig")
		config.set(property_name, broken_values[property_name])
		assert_string_contains(" ".join(config.validate()), property_name)


func test_the_dungeon_content_carries_the_config_and_needs_it() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	var without := DungeonContentFixture.build_content()
	without.status_effects = null

	assert_eq(content.status_effects, load(CONFIG_PATH))
	assert_true(without.validate().has("status_effects fehlt."))


func test_the_burn_talent_makes_the_fireball_burn_three_times_as_strong() -> void:
	var config := load(CONFIG_PATH) as StatusEffectConfig
	var talent := _find_burn_talent()

	assert_not_null(talent, "der Baum hat das Talent Brand")
	var total := config.burn_base_damage_per_s_percent + talent.bonus_damage_per_s_percent
	assert_eq(total, 15.0, "wie das Talent vorher")
	assert_eq(total, 3.0 * config.burn_base_damage_per_s_percent, "Text: dreimal so stark")
