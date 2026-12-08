extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 7 und 8.1, Etappe A3): Seltenheit, höchstens Wahlen,
# Kartenpool und Voraussetzungen der Mechanik- und Element-Karten wie im PRD.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const P: int = AbilityTag.Tag.PROJECTILE
const C: int = AbilityTag.Tag.CHAIN
const U: int = AbilityTag.Tag.AURA
const A: int = AbilityTag.Tag.AREA
const F: int = AbilityTag.Tag.FIRE
const L: int = AbilityTag.Tag.LIGHTNING
const N: UpgradeRarity.Rarity = UpgradeRarity.Rarity.COMMON
const R: UpgradeRarity.Rarity = UpgradeRarity.Rarity.RARE
const E: UpgradeRarity.Rarity = UpgradeRarity.Rarity.EPIC

## id: [Seltenheit, höchstens Wahlen, Tag, Kartenpool]
const CARDS: Dictionary[String, Array] = {
	"extra_shot": [R, 2, P, AbilityUpgradeOption.CardPool.MECHANIC],
	"pierce_shot": [N, 3, P, AbilityUpgradeOption.CardPool.MECHANIC],
	"bounce_shot": [R, 1, P, AbilityUpgradeOption.CardPool.MECHANIC],
	"keen_sense": [R, 1, P, AbilityUpgradeOption.CardPool.MECHANIC],
	"impact_splinters": [E, 1, P, AbilityUpgradeOption.CardPool.MECHANIC],
	"relay": [N, 3, C, AbilityUpgradeOption.CardPool.MECHANIC],
	"far_jump": [N, 3, C, AbilityUpgradeOption.CardPool.MECHANIC],
	"forking": [E, 1, C, AbilityUpgradeOption.CardPool.MECHANIC],
	"chain_force": [R, 1, C, AbilityUpgradeOption.CardPool.MECHANIC],
	"feedback": [R, 1, C, AbilityUpgradeOption.CardPool.MECHANIC],
	"second_layer": [E, 1, U, AbilityUpgradeOption.CardPool.MECHANIC],
	"retaliation": [R, 1, U, AbilityUpgradeOption.CardPool.MECHANIC],
	"thick_air": [N, 2, U, AbilityUpgradeOption.CardPool.MECHANIC],
	"quake_echo": [R, 1, A, AbilityUpgradeOption.CardPool.MECHANIC],
	"whirl_pull": [R, 1, A, AbilityUpgradeOption.CardPool.MECHANIC],
	"long_burn": [N, 3, F, AbilityUpgradeOption.CardPool.ELEMENT],
	"flying_fire": [R, 1, F, AbilityUpgradeOption.CardPool.ELEMENT],
	"ash_explosion": [E, 1, F, AbilityUpgradeOption.CardPool.ELEMENT],
	"high_current": [N, 3, L, AbilityUpgradeOption.CardPool.ELEMENT],
	"short_circuit": [E, 1, L, AbilityUpgradeOption.CardPool.ELEMENT],
	"current_flow": [R, 1, L, AbilityUpgradeOption.CardPool.ELEMENT],
}

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func test_every_card_has_rarity_picks_tag_and_pool_of_the_prd() -> void:
	for option_id in CARDS:
		var option := _abilities.get_upgrade(option_id)
		var expected: Array = CARDS[option_id]
		assert_not_null(option, option_id)
		assert_eq(option.rarity, expected[0], option_id)
		assert_eq(option.max_picks_per_run, expected[1], option_id)
		assert_eq(option.required_tags, expected[2], option_id)
		assert_eq(option.card_pool, expected[3], option_id)
		assert_eq(option.validate(), [] as Array[String], option_id)


func test_the_count_cards_need_their_stat() -> void:
	assert_eq(
		_abilities.get_upgrade("extra_shot").required_stat_keys, AbilityStatKey.Key.PROJECTILE_COUNT
	)
	assert_eq(_abilities.get_upgrade("pierce_shot").required_stat_keys, AbilityStatKey.Key.PIERCE)
	assert_eq(_abilities.get_upgrade("relay").required_stat_keys, AbilityStatKey.Key.CHAIN_JUMPS)
	assert_eq(_abilities.get_upgrade("far_jump").required_stat_keys, AbilityStatKey.Key.CHAIN_RANGE)


func test_the_values_match_the_prd() -> void:
	var echo := _abilities.get_upgrade("quake_echo").effect as CardMechanicEffect
	assert_eq([echo.share_percent, echo.delay_ms], [30.0, 500.0])
	var ash := _abilities.get_upgrade("ash_explosion").effect as CardElementEffect
	assert_eq([ash.amount, ash.count, ash.radius_px], [150.0, 10, 70.0])
	var flow := _abilities.get_upgrade("current_flow").effect as CardElementEffect
	assert_eq([flow.amount, flow.count, flow.radius_px], [50.0, 1, 80.0])
	var growth := _abilities.get_upgrade("chain_force").effect as JumpGrowthEffect
	assert_eq([growth.growth_percent, growth.first_hit_price_percent], [6.0, 0.0])


func test_the_element_cards_name_their_element() -> void:
	for option_id: String in ["long_burn", "flying_fire", "ash_explosion"]:
		var effect := _abilities.get_upgrade(option_id).effect as CardElementEffect
		assert_eq(effect.get_element(), Element.Kind.FIRE, option_id)
	for option_id: String in ["high_current", "short_circuit", "current_flow"]:
		var effect := _abilities.get_upgrade(option_id).effect as CardElementEffect
		assert_eq(effect.get_element(), Element.Kind.LIGHTNING, option_id)
