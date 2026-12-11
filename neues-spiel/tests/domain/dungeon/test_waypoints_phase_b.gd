extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.2, 10.3 und 10.5, Etappe B5): die Wegmarken
# Beschwörer (Pfad der Begleiter und Fallen), Winterherz (Pfad des Frosts) und Permafrost
# (Schlüsselstein). Erwartungen aus den Werten der `waypoint_config.tres` nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/waypoint_config.tres"
const STATUS_PATH: String = "res://src/config/combat/status_effect_config.tres"

var _config: WaypointConfig
var _statuses: StatusEffectConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as WaypointConfig
	_statuses = load(STATUS_PATH) as StatusEffectConfig


func _option(option_id: String) -> WaypointOption:
	for option in _config.get_all_options():
		if option.id == option_id:
			return option
	return null


func _tally(option_id: String) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(
		[_option(option_id).effect] as Array[AbilityUpgradeEffect]
	)


func _frost_status(rules: CardElementRules) -> StatusParams:
	var status := StatusParams.for_element(_statuses, Element.Kind.FROST, 0.0)
	var effects := CardElementEffects.create(null)
	effects.configure(rules)
	effects.boost_status(status)
	return status


func test_the_three_options_are_in_the_config_with_their_kind() -> void:
	assert_eq(_option("path_summoner").waypoint_kind, WaypointOption.Kind.PATH)
	assert_eq(_option("path_summoner").path_tags, 512 | 1024)
	assert_eq(_option("path_winter_heart").waypoint_kind, WaypointOption.Kind.PATH)
	assert_eq(_option("path_winter_heart").path_tags, 32)
	assert_eq(_option("keystone_permafrost").waypoint_kind, WaypointOption.Kind.KEYSTONE)


func test_the_summoner_counts_kills_of_companions_and_traps_together() -> void:
	var unlock := _option("path_summoner").unlock
	var stats := MilestoneStats.new()
	var kills: Dictionary[String, int] = {"ember_spirits": 300, "rune_mine": 150}

	assert_eq(unlock.get_spell_ids(), PackedStringArray(["ember_spirits", "rune_mine"]))
	assert_false(unlock.is_met(stats, kills))
	kills["rune_mine"] = 200
	assert_true(unlock.is_met(stats, kills), "300 + 200 = 500")


func test_the_summoner_gives_two_companions_and_two_traps() -> void:
	var effects := (_option("path_summoner").effect as CombinedUpgradeEffect).effects
	var amounts: Array[float] = []
	for effect in effects:
		amounts.append((effect as CardMechanicEffect).amount)

	assert_eq(amounts, [2.0, 2.0] as Array[float])


func test_the_winter_heart_doubles_the_cold_and_frozen_enemies_burst() -> void:
	var rules := _tally("path_winter_heart").card_element_rules
	var plain := StatusParams.for_element(_statuses, Element.Kind.FROST, 0.0)

	assert_almost_eq(rules.chill_power_percent, 100.0, 0.0001)
	assert_almost_eq(
		_frost_status(rules).chill_buildup_factor, plain.chill_buildup_factor * 2.0, 0.0001
	)
	assert_eq(rules.shatter_death_targets, 5)
	assert_almost_eq(rules.shatter_death_radius_px, 90.0, 0.0001)


func test_the_winter_heart_unlocks_with_frozen_kills_and_opens_permafrost() -> void:
	var stats := MilestoneStats.new()
	stats.frozen_kills = 499
	var no_kills: Dictionary[String, int] = {}

	assert_false(_option("path_winter_heart").is_unlocked(stats, no_kills))
	stats.frozen_kills = 500
	assert_true(_option("path_winter_heart").is_unlocked(stats, no_kills))
	assert_false(_option("keystone_permafrost").is_unlocked(stats, no_kills))
	stats.waypoint_picks["path_winter_heart"] = 1
	assert_true(_option("keystone_permafrost").is_unlocked(stats, no_kills))


func test_permafrost_keeps_a_normal_enemy_frozen_until_it_is_shattered() -> void:
	var status := _frost_status(_tally("keystone_permafrost").card_element_rules)
	var chill := EnemyChill.new()

	chill.freeze_now(status, false)
	for _second in 600:
		chill.advance(1000.0)

	assert_true(chill.is_frozen(), "auch nach 10 Minuten")
	assert_true(chill.get_frozen_elapsed_ms() > 0.0, "der Eisblock ist gewachsen")
	chill.shatter()
	assert_false(chill.is_frozen())
	assert_false(chill.is_permanent)


func test_permafrost_leaves_elites_their_normal_freeze() -> void:
	var status := _frost_status(_tally("keystone_permafrost").card_element_rules)
	var chill := EnemyChill.new()

	chill.freeze_now(status, true)
	chill.advance(_statuses.freeze_duration_ms * _statuses.freeze_elite_duration_factor + 1.0)

	assert_false(chill.is_frozen())


func test_without_permafrost_the_freeze_ends_as_before() -> void:
	var status := StatusParams.for_element(_statuses, Element.Kind.FROST, 0.0)
	var chill := EnemyChill.new()

	chill.freeze_now(status, false)
	chill.advance(_statuses.freeze_duration_ms + 1.0)

	assert_false(chill.is_frozen())
