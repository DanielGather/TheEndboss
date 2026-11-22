extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 5.3): die Verschmelzung Ewige Glut aus Phönixasche und Glutherz.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _state_with_eternal_ember() -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(_abilities.upgrades, _abilities.get_ability_tags())
	state.apply(_abilities.get_upgrade("phoenix_ash"))
	for stage in 3:
		state.apply(_abilities.get_upgrade("ember_heart"))
	state.apply(_abilities.get_upgrade("eternal_ember"))
	return state


func test_the_fusion_keeps_the_effects_of_ash_and_heart() -> void:
	var state := _state_with_eternal_ember()

	var tally := AbilityEffectTally.from_effects(state.get_chosen_effects())

	assert_true(state.is_replaced("phoenix_ash"))
	assert_true(state.is_replaced("ember_heart"))
	assert_not_null(tally.phoenix_ash, "Phönixasche wirkt weiter")
	assert_not_null(tally.eternal_ember)
	assert_gt(tally.hp_regen_bonus, 0.0, "Glutherz wirkt weiter")


func test_a_used_ash_recharges_after_the_recharge_time() -> void:
	var state := _state_with_eternal_ember()
	var tally := AbilityEffectTally.from_effects(state.get_chosen_effects())
	state.consume_effect(tally.phoenix_ash)
	var recharge_ms := tally.eternal_ember.recharge_sec * 1000.0

	PhoenixRevive.advance_recharge(tally, state, recharge_ms - 1000.0)
	assert_true(state.is_effect_consumed(tally.phoenix_ash))
	assert_almost_eq(state.phoenix_recharge_remaining_ms, 1000.0, 0.01)
	PhoenixRevive.advance_recharge(tally, state, 1000.0)

	assert_false(state.is_effect_consumed(tally.phoenix_ash))
	assert_eq(state.phoenix_recharge_remaining_ms, -1.0)


func test_without_the_eternal_ember_the_ash_stays_used() -> void:
	var state := RunUpgradeState.new()
	state.configure(_abilities.upgrades, _abilities.get_ability_tags())
	state.apply(_abilities.get_upgrade("phoenix_ash"))
	var tally := AbilityEffectTally.from_effects(state.get_chosen_effects())
	state.consume_effect(tally.phoenix_ash)

	PhoenixRevive.advance_recharge(tally, state, 1000000.0)

	assert_true(state.is_effect_consumed(tally.phoenix_ash))


func test_the_option_is_a_fusion_that_keeps_its_requirements() -> void:
	var option := _abilities.get_upgrade("eternal_ember")

	assert_true(option.is_fusion())
	assert_true(option.keeps_required_effects)
	assert_eq(option.fusion_requires_ids, PackedStringArray(["phoenix_ash", "ember_heart"]))
	assert_eq((option.effect as EternalEmberEffect).recharge_sec, 120.0)


func test_only_a_fusion_may_keep_its_requirements() -> void:
	var option := UpgradeRollFixture.option("plain")
	option.effect.set("percent", 5.0)
	option.keeps_required_effects = true

	assert_eq(option.validate().size(), 1)
